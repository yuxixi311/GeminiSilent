using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.RestSite;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Events.Custom;
using MegaCrit.Sts2.Core.Nodes.RestSite;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-2：选人界面背景/转场 + 营火休息点 + 商店角色 Spine 零骨架改动替换（"affects_gameplay": false）。
/// 1. 选人背景：CharacterModel.CharacterSelectBg -> res://gemini_silent_icons/scenes/char_select_bg_hakimi.tscn；
/// 2. 选人转场（IL 安全防护）：实测 NTransition.FadeOut 对 CharacterSelectTransitionPath 调用 AssetCache.GetMaterial()
///    加载 ShaderMaterial（含 uniform sampler2D transitionTex），绝不可直接返回 .png 字符串！
///    优先检查 custom .tres ShaderMaterial；同时在 NTransition.FadeOut/FadeIn Prefix 中安全替换原版
///    silent_transition_mat.tres 的 transitionTex 为 res://gemini_silent_icons/scenes/silent_transition.png（支持开关还原）；
/// 3. 营火休息点：保留原生 Spine、交互控件和网络流程，仅切换席位上的专属视觉根；
/// 4. 商店地毯（[W2-A3]）：Hook NMerchantRoom._Ready（NMerchantCharacter 无 Player 字段），反射读取 _players 与
///    PlayerVisuals 配对校验静默与 LocalPlayerOnly，替换 Spine 骨架、对齐 0.28 缩放并播放 relaxed_loop！
/// </summary>
public static class SceneCharacterPatch
{
    public const string CharSelectBgScenePath = "res://gemini_silent_icons/scenes/char_select_bg_hakimi.tscn";
    public const string CharSelectTransitionMatPath = "res://gemini_silent_icons/scenes/silent_transition_mat.tres";
    public const string CharSelectTransitionTexPath = "res://gemini_silent_icons/scenes/silent_transition.png";
    public const string RestSiteVisualScriptPath = "res://gemini_silent_icons/scripts/hakimi_rest_site_sprite.gd";
    public const string RestSiteTexturePath = "res://gemini_silent_icons/scenes/rest_site_hakimi.png";
    private const string RestSiteVisualNodeName = "HakimiRestSiteVisual";

    public const string MerchantVisualScriptPath = "res://gemini_silent_icons/scripts/hakimi_merchant_sprite.gd";
    public const string MerchantTexturePath = "res://gemini_silent_icons/scenes/merchant_hakimi.png";
    private const string MerchantVisualNodeName = "HakimiMerchantVisual";

    private static readonly StringName TransitionTexParam = new("transitionTex");
    private static readonly StringName OriginalTransitionTexMeta = new("_gemini_silent_orig_trans_tex");

    // Merchant vanilla scale = 0.47 on ~480px rig (~226px) -> Hakimi 840px * 0.28 = 235px on shop carpet.
    private static readonly Vector2 MerchantSpineScale = new(0.28f, 0.28f);

    private static readonly FieldInfo? MerchantRoomPlayersField =
        AccessTools.Field(typeof(NMerchantRoom), "_players");

    private static readonly FieldInfo? FakeMerchantPlayersField =
        AccessTools.Field(typeof(NFakeMerchant), "_players");

    private static readonly FieldInfo? FakeMerchantCharacterContainerField =
        AccessTools.Field(typeof(NFakeMerchant), "_characterContainer");

    private static readonly MethodInfo? RestSiteGetChildSpineNodesMethod =
        AccessTools.Method(typeof(NRestSiteCharacter), "GetChildSpineNodes");

    internal static bool IsSceneReplacementEnabled()
    {
        return GeminiSilentConfig.EnableMod && GeminiSilentConfig.EnableSkeleton;
    }

    internal static void SyncTransitionMaterialTexture(string? transitionPath)
    {
        if (string.IsNullOrEmpty(transitionPath)) return;
        if (!transitionPath.Contains("silent_transition_mat.tres", StringComparison.OrdinalIgnoreCase)) return;

        try
        {
            if (!ResourceLoader.Exists(transitionPath)) return;
            var mat = ResourceLoader.Load<ShaderMaterial>(transitionPath);
            if (mat == null || !GodotObject.IsInstanceValid(mat)) return;

            if (!mat.HasMeta(OriginalTransitionTexMeta))
            {
                var orig = mat.GetShaderParameter(TransitionTexParam);
                if (orig.VariantType != Variant.Type.Nil)
                {
                    mat.SetMeta(OriginalTransitionTexMeta, orig);
                }
            }

            if (IsSceneReplacementEnabled() && ResourceLoader.Exists(CharSelectTransitionTexPath))
            {
                var customTex = CharacterUiPatch.TryLoadTexture2D(CharSelectTransitionTexPath);
                if (customTex != null && GodotObject.IsInstanceValid(customTex))
                {
                    mat.SetShaderParameter(TransitionTexParam, customTex);
                    return;
                }
            }

            if (mat.HasMeta(OriginalTransitionTexMeta))
            {
                mat.SetShaderParameter(TransitionTexParam, mat.GetMeta(OriginalTransitionTexMeta));
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Transition texture swap skipped: {ex.Message}");
        }
    }

    private const string MirrorMeta = "_gemini_rest_mirrored";
    private const string SpineVisibleMeta = "_gemini_rest_previous_visibility";
    private static readonly PropertyInfo? OptionOwner = typeof(RestSiteOption).GetProperty("Owner",
        BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic);
    private static readonly FieldInfo? RoomExiting = typeof(NRestSiteRoom).GetField("_roomExiting",
        BindingFlags.Instance | BindingFlags.NonPublic);

    private static bool Live(Node? node) => node != null && GodotObject.IsInstanceValid(node)
        && !node.IsQueuedForDeletion() && node.IsInsideTree();

    internal static void RefreshRestSiteVisuals()
    {
        var room = NRestSiteRoom.Instance;
        if (!Live(room)) return;
        foreach (var seat in room!.Characters)
            if (Live(seat)) ApplyRestSiteHakimi(seat);
    }

    internal static void ApplyRestSiteHakimi(NRestSiteCharacter restChar)
    {
        if (!Live(restChar)) return;
        var player = restChar.Player;
        var visual = restChar.GetNodeOrNull<Node2D>(RestSiteVisualNodeName);
        var enabled = player != null && RestSiteReactionPolicy.Eligible(GeminiSilentConfig.EnableMod,
            GeminiSilentConfig.EnableIcons, player.Character is Silent, LocalContext.IsMe(player),
            GeminiSilentConfig.ReplaceTeammateSilent);
        if (!enabled)
        {
            if (Live(visual))
            {
                if (visual!.HasMethod("clear_reaction")) visual.Call("clear_reaction");
                // Removal is limited to our own root; native input, hitboxes and UI stay in place.
                restChar.RemoveChild(visual);
                visual.QueueFree();
            }
            // Even if the visual was already removed, restore only nodes we previously hid.
            foreach (var spine in CollectSpineSprites(restChar))
                if (spine is CanvasItem ci && ci.HasMeta(SpineVisibleMeta))
                {
                    ci.Visible = ci.GetMeta(SpineVisibleMeta).AsBool();
                    ci.RemoveMeta(SpineVisibleMeta);
                }
            return;
        }
        if (Live(visual))
        {
            if (!GeminiSilentConfig.EnableTextOverride && visual!.HasMethod("hide_reaction_bubble"))
                visual.Call("hide_reaction_bubble");
            return;
        }
        // Never modify the native rig if the dedicated visual cannot be loaded.
        if (!ResourceLoader.Exists(RestSiteVisualScriptPath) || !ResourceLoader.Exists(RestSiteTexturePath)) return;
        var script = ResourceLoader.Load<Script>(RestSiteVisualScriptPath);
        if (script == null || !GodotObject.IsInstanceValid(script) || !script.CanInstantiate()) return;
        var spineNodes = CollectSpineSprites(restChar);
        visual = new Node2D { Name = RestSiteVisualNodeName };
        visual.SetScript(script);
        if (restChar.HasMeta(MirrorMeta) && restChar.GetMeta(MirrorMeta).AsBool())
            visual.Scale = new Vector2(RestSiteReactionPolicy.FlipX(1), 1);
        restChar.AddChild(visual);
        restChar.MoveChild(visual, 0);
        if (visual.HasMethod("sync_mirror_state")) visual.Call("sync_mirror_state");
        foreach (var spine in spineNodes)
            if (spine is CanvasItem ci && GodotObject.IsInstanceValid(ci))
            {
                if (!ci.HasMeta(SpineVisibleMeta)) ci.SetMeta(SpineVisibleMeta, ci.Visible);
                ci.Visible = false;
            }
    }

    internal static void React(NRestSiteRoom room, RestSiteOption option, bool remote, bool success, ulong? notifyingPlayer)
    {
        try
        {
            if (!success || !Live(room) || option is null || RoomExiting?.GetValue(room) is true) return;
            if (OptionOwner?.GetValue(option) is not Player owner) return;
            if (!RestSiteReactionPolicy.TryRoute(option.OptionId, owner.NetId, LocalContext.NetId, notifyingPlayer,
                    remote, success, GeminiSilentConfig.EnableMod, GeminiSilentConfig.EnableIcons,
                    owner.Character is Silent, GeminiSilentConfig.ReplaceTeammateSilent)) return;

            var seat = room.GetCharacterForPlayer(owner);
            if (!Live(seat) || !ReferenceEquals(seat!.Player, owner)) return;
            var visual = seat.GetNodeOrNull<Node2D>(RestSiteVisualNodeName);
            if (!Live(visual) || !visual!.HasMethod("play_rest_option_reaction")) return;
            var locale = RestSiteReactionPolicy.BubbleLocale(LocManager.Instance?.Language, TranslationServer.GetLocale);
            visual.Call("play_rest_option_reaction", option.OptionId, locale, GeminiSilentConfig.EnableTextOverride, true);
        }
        catch (Exception)
        {
            // Optional presentation only. A changed/missing host API must not interrupt selection.
        }
    }

    internal static void ApplyMerchantRoomHakimi(NMerchantRoom room)
    {
        if (!IsSceneReplacementEnabled()) return;
        if (room == null || !GodotObject.IsInstanceValid(room)) return;

        var players = MerchantRoomPlayersField?.GetValue(room) as List<Player>;
        var visuals = room.PlayerVisuals;
        if (players == null || visuals == null) return;

        var useDedicatedMerchantVisual =
            ResourceLoader.Exists(MerchantVisualScriptPath) && ResourceLoader.Exists(MerchantTexturePath);

        Script? merchantVisualScript = null;
        Resource? fallbackSkelData = null;

        if (useDedicatedMerchantVisual)
        {
            merchantVisualScript = ResourceLoader.Load<Script>(MerchantVisualScriptPath);
            if (merchantVisualScript == null || !GodotObject.IsInstanceValid(merchantVisualScript))
            {
                useDedicatedMerchantVisual = false;
            }
        }

        if (!useDedicatedMerchantVisual)
        {
            if (!ResourceLoader.Exists(CreatureVisualsPatch.SkelDataResPath)) return;
            fallbackSkelData = ResourceLoader.Load<Resource>(CreatureVisualsPatch.SkelDataResPath);
            if (fallbackSkelData == null || !GodotObject.IsInstanceValid(fallbackSkelData)) return;
        }

        var count = Math.Min(players.Count, visuals.Count);
        for (var i = 0; i < count; i++)
        {
            var player = players[i];
            var merchantChar = visuals[i];
            if (player?.Character is not Silent) continue;
            if (GeminiSilentConfig.LocalPlayerOnly && !LocalContext.IsMe(player)) continue;
            if (merchantChar == null || !GodotObject.IsInstanceValid(merchantChar)) continue;
            if (merchantChar.GetChildCount() <= 0) continue;

            var spineNode = merchantChar.GetChild(0);
            if (spineNode == null || !GodotObject.IsInstanceValid(spineNode)) continue;

            // Primary Path: Dedicated 1024x1024 Shop/Merchant Hakimi sprite + living shader
            if (useDedicatedMerchantVisual && merchantVisualScript != null)
            {
                if (spineNode is CanvasItem ci && GodotObject.IsInstanceValid(ci))
                {
                    // Hide (NEVER queue_free) so vanilla NMerchantCharacter.PlayAnimation(...) never throws!
                    ci.Visible = false;
                }

                if (merchantChar.GetNodeOrNull(MerchantVisualNodeName) == null)
                {
                    var visual = new Node2D { Name = MerchantVisualNodeName };
                    visual.SetScript(merchantVisualScript);
                    merchantChar.AddChild(visual);
                }
                continue;
            }

            // Fallback Path: Only when dedicated merchant sprite/script is unavailable
            spineNode.Set("skeleton_data_res", fallbackSkelData!);
            if (spineNode is Node2D n2d)
            {
                n2d.Scale = MerchantSpineScale;
            }

            try
            {
                merchantChar.PlayAnimation("relaxed_loop", true);
            }
            catch
            {
                TryPlayRelaxedLoop(spineNode);
            }

            Callable.From(() =>
            {
                if (!GodotObject.IsInstanceValid(merchantChar)) return;
                try
                {
                    merchantChar.PlayAnimation("relaxed_loop", true);
                }
                catch
                {
                    TryPlayRelaxedLoop(spineNode);
                }
            }).CallDeferred();
        }
    }

    /// <summary>
    /// 假商人事件房间（NFakeMerchant，fake_merchant.tscn）：
    /// 原版 NFakeMerchant 不继承 NMerchantRoom，且在 _characterContainer（scale=1.75, offset_top=276）中直接调用
    /// Character.CreateVisuals() 并 MoveChildSafely(visuals, 0) 逆序挂载 NCreatureVisuals。
    /// 此处统一复用与真商人完全一致的 HakimiMerchantVisual（hakimi_merchant_sprite.gd + merchant_hakimi.png + 双星特效），
    /// 并动态按 1.0 / container.Scale（1 / 1.75 = 0.57143x）等比例逆缩放与 y=-20 贴地对齐，使假商人与真商人角色立绘同模同尺寸！
    /// </summary>
    internal static void ApplyFakeMerchantHakimi(NFakeMerchant fakeMerchant)
    {
        if (!IsSceneReplacementEnabled()) return;
        if (fakeMerchant == null || !GodotObject.IsInstanceValid(fakeMerchant)) return;

        var players = FakeMerchantPlayersField?.GetValue(fakeMerchant) as List<Player>;
        var container = FakeMerchantCharacterContainerField?.GetValue(fakeMerchant) as Control;
        if (players == null || players.Count == 0 || container == null || !GodotObject.IsInstanceValid(container)) return;

        var useDedicatedMerchantVisual =
            ResourceLoader.Exists(MerchantVisualScriptPath) && ResourceLoader.Exists(MerchantTexturePath);

        Script? merchantVisualScript = null;
        Resource? fallbackSkelData = null;

        if (useDedicatedMerchantVisual)
        {
            merchantVisualScript = ResourceLoader.Load<Script>(MerchantVisualScriptPath);
            if (merchantVisualScript == null || !GodotObject.IsInstanceValid(merchantVisualScript))
            {
                useDedicatedMerchantVisual = false;
            }
        }

        if (!useDedicatedMerchantVisual)
        {
            if (!ResourceLoader.Exists(CreatureVisualsPatch.SkelDataResPath)) return;
            fallbackSkelData = ResourceLoader.Load<Resource>(CreatureVisualsPatch.SkelDataResPath);
            if (fallbackSkelData == null || !GodotObject.IsInstanceValid(fallbackSkelData)) return;
        }

        // Dynamic proportional inverse scale against NFakeMerchant's CharacterContainer (vanilla scale = 1.75x)
        // so on-screen height matches Real Merchant (container scale = 1.0x) 1:1!
        var cs = container.Scale;
        var invScale = new Vector2(
            MathF.Abs(cs.X) > 0.01f ? (1.0f / cs.X) : (1.0f / 1.75f),
            MathF.Abs(cs.Y) > 0.01f ? (1.0f / cs.Y) : (1.0f / 1.75f));

        // NFakeMerchant inserts each player's NCreatureVisuals via MoveChildSafely(v, 0) in players[0..N-1] order,
        // so players[k] resides at child index (visualChildren.Count - 1 - k).
        var visualChildren = new List<NCreatureVisuals>();
        foreach (var ch in container.GetChildren())
        {
            if (ch is NCreatureVisuals cv && GodotObject.IsInstanceValid(cv))
            {
                visualChildren.Add(cv);
            }
        }

        var count = Math.Min(players.Count, visualChildren.Count);
        for (var k = 0; k < count; k++)
        {
            var player = players[k];
            if (player?.Character is not Silent) continue;
            if (GeminiSilentConfig.LocalPlayerOnly && !LocalContext.IsMe(player)) continue;

            var childIdx = visualChildren.Count - 1 - k;
            if (childIdx < 0 || childIdx >= visualChildren.Count) continue;
            var visuals = visualChildren[childIdx];
            if (visuals == null || !GodotObject.IsInstanceValid(visuals)) continue;

            Node? spineNode = visuals.GetNodeOrNull<Node>("Visuals");
            if (spineNode == null || !GodotObject.IsInstanceValid(spineNode))
            {
                foreach (var ch in visuals.GetChildren())
                {
                    if (ch != null && GodotObject.IsInstanceValid(ch) && ch.GetClass() == "SpineSprite")
                    {
                        spineNode = ch;
                        break;
                    }
                }
            }

            if (useDedicatedMerchantVisual && merchantVisualScript != null)
            {
                // Hide (NEVER queue_free) vanilla SpineSprite so NFakeMerchant animations never throw!
                if (spineNode is CanvasItem sci && GodotObject.IsInstanceValid(sci))
                {
                    sci.Visible = false;
                }

                if (visuals.GetNodeOrNull(MerchantVisualNodeName) == null)
                {
                    var visual = new Node2D
                    {
                        Name = MerchantVisualNodeName,
                        Scale = invScale,
                        Position = new Vector2(0f, -20f),
                    };
                    visual.SetScript(merchantVisualScript);
                    visuals.AddChild(visual);
                }
                continue;
            }

            if (spineNode != null && GodotObject.IsInstanceValid(spineNode))
            {
                spineNode.Set("skeleton_data_res", fallbackSkelData!);
                if (spineNode is Node2D s2d)
                {
                    s2d.Scale = s2d.Scale * CreatureVisualsPatch.CombatVisualScaleMultiplier;
                }
                TryPlayRelaxedLoop(spineNode);
                Callable.From(() => TryPlayRelaxedLoop(spineNode)).CallDeferred();
            }
        }
    }

    internal static void FlipRestSiteHakimi(NRestSiteCharacter restChar)
    {
        if (restChar == null || !GodotObject.IsInstanceValid(restChar)) return;
        // The host calls FlipX for zero-based odd indexes: the second and fourth seats.
        var mirrored = !(restChar.HasMeta(MirrorMeta) && restChar.GetMeta(MirrorMeta).AsBool());
        restChar.SetMeta(MirrorMeta, mirrored); // also remember flips while the skin is disabled
        var visual = restChar.GetNodeOrNull<Node2D>(RestSiteVisualNodeName);
        if (!Live(visual)) return;
        visual!.Scale = new Vector2(RestSiteReactionPolicy.FlipX(visual.Scale.X), visual.Scale.Y);
        visual.Position = new Vector2(-visual.Position.X, visual.Position.Y);
        if (visual.HasMethod("sync_mirror_state")) visual.Call("sync_mirror_state");
    }

    private static List<Node> CollectSpineSprites(NRestSiteCharacter restChar)
    {
        var result = new List<Node>();
        try
        {
            if (RestSiteGetChildSpineNodesMethod?.Invoke(restChar, null) is IEnumerable<Node2D> nodes)
            {
                foreach (var n in nodes)
                {
                    if (n != null && GodotObject.IsInstanceValid(n)) result.Add(n);
                }
            }
        }
        catch
        {
            // Fallback below
        }

        if (result.Count == 0)
        {
            foreach (var child in restChar.GetChildren())
            {
                if (child != null && GodotObject.IsInstanceValid(child)
                    && (child.GetClass() == "SpineSprite" || child.Name.ToString().Contains("Spine", StringComparison.OrdinalIgnoreCase)))
                {
                    result.Add(child);
                }
            }
        }

        return result;
    }

    private static void TryPlayRelaxedLoop(Node spineNode)
    {
        try
        {
            if (!GodotObject.IsInstanceValid(spineNode)) return;
            if (!spineNode.HasMethod("get_animation_state")) return;

            var animState = spineNode.Call("get_animation_state").AsGodotObject();
            if (animState == null || !GodotObject.IsInstanceValid(animState)) return;

            var animName = "relaxed_loop";
            if (spineNode.HasMethod("get_skeleton"))
            {
                var skel = spineNode.Call("get_skeleton").AsGodotObject();
                var data = skel != null && GodotObject.IsInstanceValid(skel) && skel.HasMethod("get_data")
                    ? skel.Call("get_data").AsGodotObject()
                    : null;
                if (data != null && GodotObject.IsInstanceValid(data) && data.HasMethod("find_animation"))
                {
                    var found = data.Call("find_animation", "relaxed_loop").AsGodotObject();
                    if (found == null) animName = "idle_loop";
                }
            }

            if (animState.HasMethod("set_animation"))
            {
                animState.Call("set_animation", animName, true, 0);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] TryPlayRelaxedLoop skipped: {ex.Message}");
        }
    }
}


internal static class RestSiteReactionPolicy
{
    internal static float FlipX(float x) => -x;

    // Prefer the game's chosen language; the engine is only a fallback before it is set.
    internal static string BubbleLocale(string? gameLanguage, Func<string?> engineLocale)
    {
        var language = string.IsNullOrWhiteSpace(gameLanguage) ? engineLocale() : gameLanguage;
        var tag = language?.Trim().Replace('_', '-').ToLowerInvariant();
        return tag is "zh" or "zhs" or "zht" or "chinese" or "schinese" or "tchinese"
            || tag?.StartsWith("zh-", StringComparison.Ordinal) == true ? "zh" : "en";
    }

    internal static bool Eligible(bool mod, bool icons, bool silent, bool local, bool replaceTeammate) =>
        mod && icons && silent && (local || replaceTeammate);

    internal static bool TryRoute(string? id, ulong owner, ulong? localId, ulong? notifyingPlayer, bool remote,
        bool success, bool mod, bool icons, bool silent, bool replaceTeammate)
    {
        if (!success || !localId.HasValue || !Eligible(mod, icons, silent, owner == localId, replaceTeammate)) return false;
        if (remote ? owner == localId || notifyingPlayer != owner : owner != localId || notifyingPlayer.HasValue) return false;
        return id is "KINDLE" or "LIFT" or "SMITH" or "MEND" or "DIG" or "HEAL"
            or "COOK" or "HATCH" or "CLONE" or "EVOLVE" or "RESTORE";
    }
}

// Resolve exact callback signatures without binding to private methods or changing results.
[HarmonyPatch]
internal static class RestSiteLocalSuccessPatch
{
    private static readonly MethodInfo? Hook = typeof(NRestSiteRoom).GetMethod("AfterSelectingOption",
        BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance, null, new[] { typeof(RestSiteOption) }, null);
    [HarmonyPrepare] static bool Prepare() => Hook?.ReturnType == typeof(void);
    [HarmonyTargetMethod] static MethodBase? TargetMethod() => Hook;
    [HarmonyPostfix] static void Postfix(NRestSiteRoom __instance, RestSiteOption __0) =>
        SceneCharacterPatch.React(__instance, __0, false, true, null);
}

[HarmonyPatch]
internal static class RestSiteRemoteSuccessPatch
{
    private static readonly MethodInfo? Hook = typeof(NRestSiteRoom).GetMethod("OnAfterPlayerSelectedRestSiteOption",
        BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance, null,
        new[] { typeof(RestSiteOption), typeof(bool), typeof(ulong) }, null);
    [HarmonyPrepare] static bool Prepare() => Hook?.ReturnType == typeof(void);
    [HarmonyTargetMethod] static MethodBase? TargetMethod() => Hook;
    [HarmonyPostfix] static void Postfix(NRestSiteRoom __instance, RestSiteOption __0, bool __1, ulong __2) =>
        SceneCharacterPatch.React(__instance, __0, true, __1, __2);
}

[HarmonyPatch(typeof(CharacterModel))]
public static class CharacterSelectScenePatch
{
    [HarmonyPatch(nameof(CharacterModel.CharacterSelectBg), MethodType.Getter)]
    [HarmonyPostfix]
    public static void CharacterSelectBgPostfix(CharacterModel __instance, ref string __result)
    {
        try
        {
            if (!SceneCharacterPatch.IsSceneReplacementEnabled() || __instance is not Silent) return;
            if (!ResourceLoader.Exists(SceneCharacterPatch.CharSelectBgScenePath)) return;
            __result = SceneCharacterPatch.CharSelectBgScenePath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CharacterSelectBgPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.CharacterSelectTransitionPath), MethodType.Getter)]
    [HarmonyPostfix]
    public static void CharacterSelectTransitionPathPostfix(CharacterModel __instance, ref string __result)
    {
        try
        {
            if (!SceneCharacterPatch.IsSceneReplacementEnabled() || __instance is not Silent) return;
            // CRITICAL: NTransition calls AssetCache.GetMaterial(transitionPath) expecting a ShaderMaterial .tres!
            // Only replace the path when a custom ShaderMaterial .tres exists; otherwise TransitionMaterialPatch
            // safely injects silent_transition.png into vanilla silent_transition_mat.tres's transitionTex uniform.
            if (!ResourceLoader.Exists(SceneCharacterPatch.CharSelectTransitionMatPath)) return;
            __result = SceneCharacterPatch.CharSelectTransitionMatPath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CharacterSelectTransitionPathPostfix skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(NTransition))]
public static class TransitionMaterialPatch
{
    [HarmonyPatch(nameof(NTransition.FadeOut))]
    [HarmonyPrefix]
    public static void FadeOutPrefix(string transitionPath)
    {
        try
        {
            SceneCharacterPatch.SyncTransitionMaterialTexture(transitionPath);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] TransitionMaterialPatch.FadeOutPrefix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(NTransition.FadeIn))]
    [HarmonyPrefix]
    public static void FadeInPrefix(string transitionPath)
    {
        try
        {
            SceneCharacterPatch.SyncTransitionMaterialTexture(transitionPath);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] TransitionMaterialPatch.FadeInPrefix skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(NRestSiteCharacter), nameof(NRestSiteCharacter._Ready))]
public static class RestSiteCharacterPatch
{
    [HarmonyPostfix]
    public static void ReadyPostfix(NRestSiteCharacter __instance)
    {
        try
        {
            SceneCharacterPatch.ApplyRestSiteHakimi(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RestSiteCharacterPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(NRestSiteCharacter), nameof(NRestSiteCharacter.FlipX))]
public static class RestSiteCharacterFlipPatch
{
    [HarmonyPostfix]
    public static void FlipXPostfix(NRestSiteCharacter __instance)
    {
        try
        {
            SceneCharacterPatch.FlipRestSiteHakimi(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RestSiteCharacterFlipPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(NMerchantRoom), nameof(NMerchantRoom._Ready))]
public static class MerchantRoomCharacterPatch
{
    [HarmonyPostfix]
    public static void ReadyPostfix(NMerchantRoom __instance)
    {
        try
        {
            SceneCharacterPatch.ApplyMerchantRoomHakimi(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] MerchantRoomCharacterPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(NFakeMerchant), nameof(NFakeMerchant._Ready))]
public static class FakeMerchantCharacterPatch
{
    [HarmonyPostfix]
    public static void ReadyPostfix(NFakeMerchant __instance)
    {
        try
        {
            SceneCharacterPatch.ApplyFakeMerchantHakimi(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] FakeMerchantCharacterPatch skipped: {ex.Message}");
        }
    }
}
