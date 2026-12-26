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
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.Sts2.Core.Nodes.Events.Custom;
using MegaCrit.Sts2.Core.Nodes.RestSite;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Screens.CardLibrary;
using MegaCrit.Sts2.Core.Nodes.Multiplayer;
using MegaCrit.sts2.Core.Nodes.TopBar;
using MegaCrit.Sts2.Core.Runs;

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
///    PlayerVisuals 配对校验静默与 LocalPlayerOnly，保留原骨架，仅显示或撤回专属立绘。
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

    private const string OriginalTransitionPath = "res://materials/transitions/silent_transition_mat.tres";
    private const string OriginalTransitionArt = "res://images/ui/transitions/silent_transition.png";
    private const string ActiveScenes = "_gs_skin_scenes";
    private const string OwnedVisual = "_gs_scene_visual";
    private const string MerchantPrior = "_gs_merchant_visible";
    private static ulong _transitionId;

    private static readonly FieldInfo? CurrentRun = AccessTools.Field(typeof(NRun), "_state");

    internal static bool LocalSilentInCoop() => NRun.Instance is { } run && Live(run) &&
        LocalContext.NetId.HasValue && CurrentRun?.GetValue(run) is RunState state &&
        state.Players.Count > 1 && LocalContext.GetMe(state)?.Character is Silent;

    internal static bool IsManagedNode(Node node) => node is NCharacterSelectScreen or NMerchantRoom
        or NMerchantCharacter or NFakeMerchant or NRestSiteCharacter or NTopBarPortrait or NCardLibrary
        or NMultiplayerPlayerState or NEnergyCounter or NCard ||
        node is TextureRect && node.GetParent() is NMultiplayerVoteContainer;

    // A manager is allowed to filter provider Harmony callbacks or load the DLL
    // after _Ready. The observer supplies existing nodes and newly readied nodes.
    internal static void RefreshAddedNode(Node node)
    {
        if (!Live(node) || !node.IsNodeReady()) return;
        try
        {
            switch (node)
            {
                case NCharacterSelectScreen screen:
                    Track(screen);
                    ActiveCharacterSelectPatch.Refresh(screen);
                    break;
                case NMerchantRoom room: ApplyMerchantRoomHakimi(room); break;
                case NMerchantCharacter actor:
                    for (var parent = actor.GetParent(); Live(parent); parent = parent!.GetParent())
                        if (parent is NMerchantRoom shop) { ApplyMerchantRoomHakimi(shop); break; }
                    break;
                case NFakeMerchant fake: ApplyFakeMerchantHakimi(fake); break;
                case NRestSiteCharacter seat: ApplyRestSiteHakimi(seat); break;
                case NTopBarPortrait portrait:
                    if (NRun.Instance is { } run && Live(run) && run.IsAncestorOf(portrait) &&
                        LocalContext.NetId.HasValue && CurrentRun?.GetValue(run) is RunState state)
                        CharacterUiPatch.TrackAndSyncTopBarPortrait(portrait, LocalContext.GetMe(state));
                    break;
                case NCardLibrary library: CharacterUiPatch.TrackAndSyncCardLibraryFilter(library); break;
                case NMultiplayerPlayerState row: MultiplayerPortraitPatch.Sync(row); break;
                case TextureRect icon when icon.GetParent() is NMultiplayerVoteContainer votes:
                    MapVoteSkin.Observe(votes);
                    break;
                case NEnergyCounter counter:
                    EnergyOrbPatch.TrackCounter(counter);
                    EnergyOrbPatch.ApplyToCounter(counter);
                    break;
                case NCard card: CardClassHintPatch.AttachIfMissing(card); break;
            }
        }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Active UI refresh skipped: {ex.Message}"); }
    }

    internal static void Track(Node scene)
    {
        if (Live(scene) && !scene.IsInGroup(ActiveScenes)) scene.AddToGroup(ActiveScenes);
    }

    // Reconcile existing displays on the main thread, including ones created
    // while disabled. Never replay SelectCharacter, a room's _Ready or gameplay.
    internal static void RefreshActiveScenes()
    {
        if (Engine.GetMainLoop() is not SceneTree tree) return;
        try
        {
            if (_transitionId != 0 && GodotObject.InstanceFromId(_transitionId) is ShaderMaterial mat)
                ApplyTransition(mat);
        }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Transition refresh skipped: {ex.Message}"); }
        try { RefreshRestSiteVisuals(); }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Rest refresh skipped: {ex.Message}"); }
        foreach (var scene in tree.GetNodesInGroup(ActiveScenes))
        {
            if (!Live(scene)) continue;
            try
            {
                switch (scene)
                {
                    case NCharacterSelectScreen screen: ActiveCharacterSelectPatch.Refresh(screen); break;
                    case NMerchantRoom room: ApplyMerchantRoomHakimi(room); break;
                    case NFakeMerchant fake: ApplyFakeMerchantHakimi(fake); break;
                }
            }
            catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Scene refresh skipped: {ex.Message}"); }
        }
    }

    private static bool OurVisual(Node node) => node.HasMeta(OwnedVisual)
        && node.GetMeta(OwnedVisual).AsUInt64() == node.GetInstanceId();

    private static void ApplyTransition(ShaderMaterial mat)
    {
        if (!GodotObject.IsInstanceValid(mat) || mat.ResourcePath != OriginalTransitionPath) return;
        using var value = mat.GetShaderParameter(TransitionTexParam);
        if (value.AsGodotObject() is not Texture2D current || !GodotObject.IsInstanceValid(current)) return;
        if (IsSceneReplacementEnabled())
        {
            if (!CharacterUiPatch.IsTexture(current, OriginalTransitionArt) ||
                CharacterUiPatch.TryLoadTexture2D(CharSelectTransitionTexPath) is not { } custom) return;
            mat.SetMeta(OriginalTransitionTexMeta, current);
            mat.SetShaderParameter(TransitionTexParam, custom);
        }
        else if (mat.HasMeta(OriginalTransitionTexMeta))
        {
            if (CharacterUiPatch.IsCachedTexture(CharSelectTransitionTexPath, current) &&
                mat.GetMeta(OriginalTransitionTexMeta).AsGodotObject() is Texture2D original &&
                GodotObject.IsInstanceValid(original)) mat.SetShaderParameter(TransitionTexParam, original);
            mat.RemoveMeta(OriginalTransitionTexMeta);
        }
    }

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
        return GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton;
    }

    internal static void SyncTransitionMaterialTexture(string? transitionPath)
    {
        if (transitionPath != OriginalTransitionPath) return;
        try
        {
            if (!ResourceLoader.Exists(transitionPath)) return;
            var mat = ResourceLoader.Load<ShaderMaterial>(transitionPath);
            if (mat == null || !GodotObject.IsInstanceValid(mat)) return;
            _transitionId = mat.GetInstanceId();
            ApplyTransition(mat);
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
        if (Live(visual) && !OurVisual(visual!)) return;
        bool local = player != null && LocalContext.IsMe(player);
        bool enabled = player != null && player.Character is Silent &&
            RestSiteReactionPolicy.Eligible(local ? GeminiSilentConfig.PresentationEnabled :
                GeminiSilentConfig.EnableMod && SkinCompatGuard.AllowsTeammate(player.Character, player),
                GeminiSilentConfig.EnableIcons, true, local, GeminiSilentConfig.ReplaceTeammateSilent);
        // The manager may already have supplied its own resting Spine.
        var spineNodes = CollectSpineSprites(restChar);
        if (enabled && spineNodes.Exists(n => n.GetClass() == "SpineSprite" &&
            n.Get("skeleton_data_res").AsGodotObject() is Resource data &&
            !SkinCompatGuard.MatchesStock(data.ResourcePath, "res://animations/rest_site/silent/rest_site_silent_skel_data.tres", !local)))
            enabled = false;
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
            foreach (var spine in spineNodes)
                if (spine is CanvasItem ci && ci.HasMeta(SpineVisibleMeta))
                {
                    if (!ci.Visible) ci.Visible = ci.GetMeta(SpineVisibleMeta).AsBool();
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
        visual = new Node2D { Name = RestSiteVisualNodeName };
        visual.SetScript(script);
        visual.SetMeta(OwnedVisual, visual.GetInstanceId());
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
                    remote, success, remote
                        ? GeminiSilentConfig.EnableMod && SkinCompatGuard.AllowsTeammate(owner.Character, owner)
                        : GeminiSilentConfig.PresentationEnabled, GeminiSilentConfig.EnableIcons,
                    owner.Character is Silent, GeminiSilentConfig.ReplaceTeammateSilent)) return;

            var seat = room.GetCharacterForPlayer(owner);
            if (!Live(seat) || !ReferenceEquals(seat!.Player, owner)) return;
            var visual = seat.GetNodeOrNull<Node2D>(RestSiteVisualNodeName);
            if (!Live(visual) || !OurVisual(visual!) || !visual!.HasMethod("play_rest_option_reaction")) return;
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
        if (!Live(room)) return;
        Track(room);
        if (MerchantRoomPlayersField?.GetValue(room) is not List<Player> players ||
            room.PlayerVisuals is not { } visuals) return;
        for (var i = 0; i < visuals.Count; ++i)
        {
            var host = visuals[i];
            if (!Live(host) || host.GetChildCount() == 0) continue;
            SyncMerchant(host, host.GetChild(0) as CanvasItem,
                i < players.Count ? players[i] : null, false, Vector2.One);
        }
    }

    internal static void ApplyFakeMerchantHakimi(NFakeMerchant fakeMerchant)
    {
        if (!Live(fakeMerchant)) return;
        Track(fakeMerchant);
        if (FakeMerchantPlayersField?.GetValue(fakeMerchant) is not List<Player> players ||
            FakeMerchantCharacterContainerField?.GetValue(fakeMerchant) is not Control container ||
            !Live(container)) return;
        var cs = container.Scale;
        var inverse = new Vector2(MathF.Abs(cs.X) > 0.01f ? 1f / cs.X : 1f / 1.75f,
            MathF.Abs(cs.Y) > 0.01f ? 1f / cs.Y : 1f / 1.75f);
        // The host inserts each new player at index zero. Ignore unrelated children.
        var hosts = new List<NCreatureVisuals>();
        foreach (var node in container.GetChildren())
            if (node is NCreatureVisuals actor && Live(actor)) hosts.Add(actor);
        for (int i = 0; i < hosts.Count; ++i)
        {
            var host = hosts[hosts.Count - 1 - i];
            var spine = host.GetNodeOrNull<CanvasItem>("Visuals");
            if (spine == null)
                foreach (var child in host.GetChildren())
                    if (child is CanvasItem item && item.GetClass() == "SpineSprite") { spine = item; break; }
            SyncMerchant(host, spine, i < players.Count ? players[i] : null, true, inverse);
        }
    }

    // Only hide the stock sprite after our visual has been attached. If the
    // sprite script is missing, keep the original actor and its animation.
    private static void SyncMerchant(Node host, CanvasItem? spine, Player? player, bool fake, Vector2 scale)
    {
        var visual = host.GetNodeOrNull<Node>(MerchantVisualNodeName);
        if (visual != null && !OurVisual(visual)) return;
        bool local = player != null && LocalContext.IsMe(player);
        bool enabled = player?.Character is Silent && (local ? IsSceneReplacementEnabled() :
            GeminiSilentConfig.EnableMod && GeminiSilentConfig.EnableSkeleton &&
            !GeminiSilentConfig.LocalPlayerOnly && SkinCompatGuard.AllowsTeammate(player.Character, player)) &&
            Live(spine) &&
            spine!.GetClass() == "SpineSprite" && spine.Get("skeleton_data_res").AsGodotObject() is Resource data &&
            SkinCompatGuard.MatchesStock(data.ResourcePath, fake
                ? "res://animations/characters/silent/silent_skel_data.tres"
                : "res://animations/merchant/silent/silent_merchant_skel_data.tres", !local);
        if (!enabled)
        {
            if (Live(visual))
            {
                host.RemoveChild(visual!);
                visual!.QueueFree();
            }
            foreach (var child in host.GetChildren())
                if (child is CanvasItem item && item.HasMeta(MerchantPrior))
                {
                    if (!item.Visible) item.Visible = item.GetMeta(MerchantPrior).AsBool();
                    item.RemoveMeta(MerchantPrior);
                }
            return;
        }
        if (visual != null || !spine!.Visible || !ResourceLoader.Exists(MerchantTexturePath) ||
            !ResourceLoader.Exists(MerchantVisualScriptPath) ||
            ResourceLoader.Load<Script>(MerchantVisualScriptPath) is not { } script || !script.CanInstantiate()) return;
        var layer = new Node2D { Name = MerchantVisualNodeName, Scale = scale,
            Position = fake ? new Vector2(0f, -20f) : Vector2.Zero };
        layer.SetScript(script);
        layer.SetMeta(OwnedVisual, layer.GetInstanceId());
        host.AddChild(layer);
        if (!Live(layer) || !Live(spine) || spine.GetParent() != host) return;
        spine.SetMeta(MerchantPrior, spine.Visible);
        spine.Visible = false;
    }

    internal static void FlipRestSiteHakimi(NRestSiteCharacter restChar)
    {
        if (restChar == null || !GodotObject.IsInstanceValid(restChar)) return;
        // The host calls FlipX for zero-based odd indexes: the second and fourth seats.
        var mirrored = !(restChar.HasMeta(MirrorMeta) && restChar.GetMeta(MirrorMeta).AsBool());
        restChar.SetMeta(MirrorMeta, mirrored); // also remember flips while the skin is disabled
        var visual = restChar.GetNodeOrNull<Node2D>(RestSiteVisualNodeName);
        if (!Live(visual) || !OurVisual(visual!)) return;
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
            if (!SkinCompatGuard.IsManagedStockPath(__result, ActiveCharacterSelectPatch.StockBackground) || !ResourceLoader.Exists(SceneCharacterPatch.CharSelectBgScenePath)) return;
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
            if (__result != "res://materials/transitions/silent_transition_mat.tres" || !ResourceLoader.Exists(SceneCharacterPatch.CharSelectTransitionMatPath)) return;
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
