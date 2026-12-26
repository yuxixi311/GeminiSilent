using System;
using System.Collections.Generic;
using System.Reflection;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Multiplayer;
using MegaCrit.Sts2.Core.Nodes.Screens.CardLibrary;
using MegaCrit.Sts2.Core.Nodes.Screens.Map;
using MegaCrit.Sts2.Core.Nodes.CommonUi;
using MegaCrit.sts2.Core.Nodes.TopBar;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-1：哈基米联机四手、顶栏头像与同源轮廓、图鉴静默筛选圆头像、地图标记与选人立绘图标（100% 纯视觉只读，零玩法侵入）。
/// - 严格遵守 STS2 IL 类型契约：MapMarker / CharacterSelectIcon / CharacterSelectLockedIcon 均返回
///   Godot 无损导入的 CompressedTexture2D（绝不使用运行时 ImageTexture）；
/// - 同步加固 CharacterModel 的 virtual/路径 getter（CharacterSelectIconPath / CharacterSelectLockedIconPath /
///   MapMarkerPath / IconTexturePath / IconOutlineTexturePath），杜绝跨 Mod RyuJIT 内联绕过；
/// - 覆盖 card_library.tscn 中硬编码在 %SilentPool/Image 与 Image/Shadow 的原版圆头像（绝不触碰 SelectionReticle）；
/// - 禁止负缓存 null（防止 PCK 加载前探测污染缓存）；
/// - 全部受 EnableMod && EnableIcons 开关控制，资源未打包时静默回退原版纹理，不报错。
/// </summary>
[HarmonyPatch(typeof(CharacterModel))]
public static class CharacterUiPatch
{
    private const string HandsRoot = "res://gemini_silent_icons/hands/";
    private const string UiIconsRoot = "res://gemini_silent_icons/ui_icons/";

    private const string HandPaperPath = HandsRoot + "multiplayer_hand_silent_paper.png";
    private const string HandPointPath = HandsRoot + "multiplayer_hand_silent_point.png";
    private const string HandRockPath = HandsRoot + "multiplayer_hand_silent_rock.png";
    private const string HandScissorsPath = HandsRoot + "multiplayer_hand_silent_scissors.png";

    internal const string TopBarIconPath = UiIconsRoot + "character_icon_silent.png";
    internal const string TopBarOutlinePath = UiIconsRoot + "character_icon_silent_outline.png";
    private const string MapMarkerPrimaryPath = UiIconsRoot + "map_marker_silent_49x64.png";
    private const string MapMarkerFallbackPath = UiIconsRoot + "map_marker_silent_46x60.png";
    private const string CharSelectIconPath = UiIconsRoot + "char_select_silent.png";
    private const string CharSelectLockedIconPath = UiIconsRoot + "char_select_silent_locked.png";

    internal const string StockIcon = "res://images/ui/top_panel/character_icon_silent.png";
    internal const string StockOutline = "res://images/ui/top_panel/character_icon_silent_outline.png";
    private const string StockMapMarker = "res://images/packed/map/icons/map_marker_silent.png";
    private const string StockSelect = "res://images/packed/character_select/char_select_silent.png";
    private const string StockLocked = "res://images/packed/character_select/char_select_silent_locked.png";

    private static readonly Dictionary<string, Texture2D?> TextureCache =
        new(StringComparer.OrdinalIgnoreCase);

    private static readonly Dictionary<string, CompressedTexture2D?> CompressedCache =
        new(StringComparer.OrdinalIgnoreCase);

    private static readonly List<(WeakReference<NTopBarPortrait> PortraitRef, WeakReference<Player> PlayerRef)> TrackedPortraits = new();
    private static readonly List<WeakReference<Control>> TrackedCardLibraryFilters = new();

    private static readonly FieldInfo? CardLibrarySilentFilterField =
        AccessTools.Field(typeof(NCardLibrary), "_silentFilter");

    private static bool IsEnabled()
    {
        return GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableIcons;
    }

    // Only a positively identified remote seat can differ from the local
    // selection. Never carry that permission into a global character getter.
    internal static bool AllowsPlayerSkin(Player player, bool local, out bool remoteOwner)
    {
        remoteOwner = false;
        if (local || !LocalContext.NetId.HasValue) return GeminiSilentConfig.PresentationEnabled;
        remoteOwner = SkinCompatGuard.AllowsTeammate(player.Character, player);
        return remoteOwner;
    }

    internal static bool UsePlayerIcons(Player player, out bool remoteOwner)
    {
        remoteOwner = false;
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableIcons || player.Character is not Silent)
            return false;
        bool local = LocalContext.IsMe(player);
        return (local || GeminiSilentConfig.ReplaceTeammateSilent) &&
               AllowsPlayerSkin(player, local, out remoteOwner);
    }

    internal static bool IsCachedTexture(string path, Texture2D? texture) =>
        texture != null && GodotObject.IsInstanceValid(texture) && TextureCache.TryGetValue(path, out var cached) && texture == cached;

    internal static Texture2D? TryLoadTexture2D(string resPath)
    {
        if (TextureCache.TryGetValue(resPath, out var cached))
        {
            if (cached != null && GodotObject.IsInstanceValid(cached))
            {
                return cached;
            }
            TextureCache.Remove(resPath);
        }

        Texture2D? loaded = null;
        try
        {
            if (ResourceLoader.Exists(resPath))
            {
                loaded = ResourceLoader.Load<Texture2D>(resPath);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Failed loading UI texture {resPath}: {ex.Message}");
        }

        // Never negative-cache null so a pre-PCK probe cannot poison subsequent loads
        if (loaded != null && GodotObject.IsInstanceValid(loaded))
        {
            TextureCache[resPath] = loaded;
            return loaded;
        }

        return null;
    }

    internal static CompressedTexture2D? TryLoadCompressedTexture2D(string resPath)
    {
        if (CompressedCache.TryGetValue(resPath, out var cached))
        {
            if (cached != null && GodotObject.IsInstanceValid(cached))
            {
                return cached;
            }
            CompressedCache.Remove(resPath);
        }

        CompressedTexture2D? loaded = null;
        try
        {
            if (ResourceLoader.Exists(resPath))
            {
                loaded = ResourceLoader.Load<CompressedTexture2D>(resPath);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Failed loading CompressedTexture2D {resPath}: {ex.Message}");
        }

        // Never negative-cache null so a pre-PCK probe cannot poison subsequent loads
        if (loaded != null && GodotObject.IsInstanceValid(loaded))
        {
            CompressedCache[resPath] = loaded;
            return loaded;
        }

        return null;
    }

    // A portrait container may also contain foreign badges, outlines and hover
    // layers. Never adopt an arbitrary texture as the original Silent icon.
    internal static bool IsTexture(Texture2D? texture, string path, bool remoteOwner = false)
    {
        if (texture == null || !GodotObject.IsInstanceValid(texture) || string.IsNullOrEmpty(path)) return false;
        string current = texture.ResourcePath;
        if (current == path && ResourceLoader.GetCachedRef(path) == texture) return true;

        // Gurio loads isolated icon packs with CacheMode.IgnoreDeep. The
        // displayed texture can be absent from the global cache and its path
        // can be empty. Accept only a selected provider's exact stock alias,
        // including its imported texture, never arbitrary in-memory images.
        if (!SkinCompatGuard.UsesManagedScenes) return false;
        if (path == EnergyOrbPatch.OriginalCardIcon && texture is AtlasTexture)
            return current != path && SkinCompatGuard.MatchesStock(current, path, remoteOwner);
        if (path is not (StockIcon or StockOutline or StockSelect or StockLocked) ||
            texture is not CompressedTexture2D shown) return false;
        if (current != path && SkinCompatGuard.MatchesStock(current, path, remoteOwner)) return true;
        if (current != "" && current != path) return false;
        if (!shown.LoadPath.StartsWith("res://sts2_skin_runtime/", StringComparison.Ordinal) ||
            TryLoadCompressedTexture2D(path) is not { } stock ||
            !stock.LoadPath.StartsWith("res://.godot/imported/", StringComparison.Ordinal)) return false;
        return SkinCompatGuard.MatchesStock(shown.LoadPath, stock.LoadPath, remoteOwner);
    }

    internal static void SyncTexture(TextureRect? slot, string stock, string own, bool enabled, Texture2D? next = null, bool remoteOwner = false)
    {
        if (slot == null || !GodotObject.IsInstanceValid(slot) || slot.IsQueuedForDeletion() ||
            slot.Texture is not { } old || !IsTexture(old, enabled ? stock : own, remoteOwner)) return;
        // A filtered getter may give us the canonical stock texture while
        // the screen still shows Gurio's isolated copy (or vice versa).
        if (next == null || !GodotObject.IsInstanceValid(next) || next == old ||
            (enabled && IsTexture(next, stock, remoteOwner)))
            next = TryLoadTexture2D(enabled ? own : stock);
        if (next != null && GodotObject.IsInstanceValid(next) && GodotObject.IsInstanceValid(slot) &&
            !slot.IsQueuedForDeletion() && slot.Texture == old) slot.Texture = next;
    }

    internal static void RefreshSelectIcon(TextureRect? slot, Silent model, bool locked)
    {
        bool enabled = IsEnabled();
        string stock = locked ? StockLocked : StockSelect;
        string own = locked ? CharSelectLockedIconPath : CharSelectIconPath;
        if (slot == null || !GodotObject.IsInstanceValid(slot) || slot.IsQueuedForDeletion() ||
            !IsTexture(slot.Texture, enabled ? stock : own)) return;
        var next = locked ? model.CharacterSelectLockedIcon : model.CharacterSelectIcon;
        SyncTexture(slot, stock, own, enabled, next);
    }

    private static void ApplyIconToTextureRect(TextureRect? tr, bool useCustom, bool remoteOwner = false)
    {
        SyncTexture(tr, StockIcon, TopBarIconPath, useCustom, remoteOwner: remoteOwner);
        SyncTexture(tr, StockOutline, TopBarOutlinePath, useCustom, remoteOwner: remoteOwner);
    }

    private static void ApplyIconToControlTree(Node? root, Player player)
    {
        if (root == null || !GodotObject.IsInstanceValid(root)) return;

        bool use = UsePlayerIcons(player, out bool remoteOwner);
        ApplyIconRecursive(root, use, remoteOwner);
    }

    private static void ApplyIconRecursive(Node node, bool useCustom, bool remoteOwner)
    {
        if (!GodotObject.IsInstanceValid(node)) return;

        if (node is TextureRect tr)
        {
            ApplyIconToTextureRect(tr, useCustom, remoteOwner);
        }

        foreach (var child in node.GetChildren())
        {
            ApplyIconRecursive(child, useCustom, remoteOwner);
        }
    }

    private static void ApplyIconToCardLibraryFilter(Control? silentFilter, bool useCustom)
    {
        if (silentFilter == null || !GodotObject.IsInstanceValid(silentFilter)) return;

        // Target ONLY Image & Image/Shadow baked in card_library.tscn (never touch SelectionReticle!)
        ApplyIconToTextureRect(silentFilter.GetNodeOrNull<TextureRect>("Image"), useCustom);
        ApplyIconToTextureRect(silentFilter.GetNodeOrNull<TextureRect>("Image/Shadow"), useCustom);
    }

    internal static void TrackAndSyncCardLibraryFilter(NCardLibrary cardLibrary)
    {
        if (cardLibrary == null || !GodotObject.IsInstanceValid(cardLibrary)) return;

        var silentFilter = cardLibrary.GetNodeOrNull<Control>("%SilentPool")
                           ?? CardLibrarySilentFilterField?.GetValue(cardLibrary) as Control
                           ?? cardLibrary.GetNodeOrNull<Control>("Sidebar/MarginContainer/TopVBox/PoolFilters/SilentPool");
        if (silentFilter == null || !GodotObject.IsInstanceValid(silentFilter)) return;

        TrackedCardLibraryFilters.RemoveAll(r => !r.TryGetTarget(out var f) || !GodotObject.IsInstanceValid(f) || f == silentFilter);
        TrackedCardLibraryFilters.Add(new WeakReference<Control>(silentFilter));

        ApplyIconToCardLibraryFilter(silentFilter, IsEnabled());
    }

    internal static void TrackAndSyncTopBarPortrait(NTopBarPortrait portrait, Player? player)
    {
        if (!GodotObject.IsInstanceValid(portrait)) return;
        TrackedPortraits.RemoveAll(entry => !entry.PortraitRef.TryGetTarget(out var p) || !GodotObject.IsInstanceValid(p) || p == portrait);
        if (player?.Character is not Silent) return;
        TrackedPortraits.Add((new WeakReference<NTopBarPortrait>(portrait), new WeakReference<Player>(player)));

        ApplyIconToControlTree(portrait, player);
    }

    /// <summary>
    /// BaseLib 配置项实时变更时刷新当前场景中存活的静默猎手顶栏头像与图鉴筛选头像。
    /// </summary>
    public static void RefreshActivePortraits()
    {
        try
        {
            for (var i = TrackedPortraits.Count - 1; i >= 0; i--)
            {
                var (portraitRef, playerRef) = TrackedPortraits[i];
                if (!portraitRef.TryGetTarget(out var portrait) || !GodotObject.IsInstanceValid(portrait))
                {
                    TrackedPortraits.RemoveAt(i);
                    continue;
                }

                playerRef.TryGetTarget(out var player);
                if (player?.Character is not Silent) continue;

                ApplyIconToControlTree(portrait, player);
            }

            MultiplayerPortraitPatch.RefreshRows();

            // Keep optional map/rest UI independent of the established portrait/filter refresh.
            try { MapVoteSkin.RefreshActive(); } catch (Exception) { }
            var useCardLibCustom = IsEnabled();
            for (var i = TrackedCardLibraryFilters.Count - 1; i >= 0; i--)
            {
                if (!TrackedCardLibraryFilters[i].TryGetTarget(out var filter) || !GodotObject.IsInstanceValid(filter))
                {
                    TrackedCardLibraryFilters.RemoveAt(i);
                    continue;
                }

                ApplyIconToCardLibraryFilter(filter, useCardLibCustom);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RefreshActivePortraits skipped: {ex.Message}");
        }
    }

    // ---- 1. Co-op Multiplayer Hands (4x 422x1200) ----

    [HarmonyPatch(nameof(CharacterModel.ArmPaperTexture), MethodType.Getter)]
    [HarmonyPostfix]
    public static void ArmPaperTexturePostfix(CharacterModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, "res://images/ui/hands/multiplayer_hand_silent_paper.png")) return;
            var custom = TryLoadTexture2D(HandPaperPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] ArmPaperTexturePostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.ArmPointingTexture), MethodType.Getter)]
    [HarmonyPostfix]
    public static void ArmPointingTexturePostfix(CharacterModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, "res://images/ui/hands/multiplayer_hand_silent_point.png")) return;
            var custom = TryLoadTexture2D(HandPointPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] ArmPointingTexturePostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.ArmRockTexture), MethodType.Getter)]
    [HarmonyPostfix]
    public static void ArmRockTexturePostfix(CharacterModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, "res://images/ui/hands/multiplayer_hand_silent_rock.png")) return;
            var custom = TryLoadTexture2D(HandRockPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] ArmRockTexturePostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.ArmScissorsTexture), MethodType.Getter)]
    [HarmonyPostfix]
    public static void ArmScissorsTexturePostfix(CharacterModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, "res://images/ui/hands/multiplayer_hand_silent_scissors.png")) return;
            var custom = TryLoadTexture2D(HandScissorsPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] ArmScissorsTexturePostfix skipped: {ex.Message}");
        }
    }

    // ---- 2. Top-Bar & Co-op Portrait Icons (85x85 + Exact Matched Outline + Path Getters) ----

    [HarmonyPatch("IconTexturePath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconTexturePathPostfix(CharacterModel __instance, ref string __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (__result != StockIcon) return;
            if (ResourceLoader.Exists(TopBarIconPath)) __result = TopBarIconPath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] IconTexturePathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch("IconOutlineTexturePath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconOutlineTexturePathPostfix(CharacterModel __instance, ref string __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (__result != StockOutline) return;
            if (ResourceLoader.Exists(TopBarOutlinePath)) __result = TopBarOutlinePath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] IconOutlineTexturePathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.IconTexture), MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconTexturePostfix(CharacterModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, StockIcon)) return;
            var custom = TryLoadTexture2D(TopBarIconPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] IconTexturePostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.IconOutlineTexture), MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconOutlineTexturePostfix(CharacterModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, StockOutline)) return;
            var custom = TryLoadTexture2D(TopBarOutlinePath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] IconOutlineTexturePostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.Icon), MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconControlPostfix(CharacterModel __instance, ref Control __result)
    {
        try
        {
            if (__instance is not Silent || __result == null || !GodotObject.IsInstanceValid(__result)) return;
            ApplyIconRecursive(__result, IsEnabled(), remoteOwner: false);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] IconControlPostfix skipped: {ex.Message}");
        }
    }

    // ---- 3. Map Marker (49x64 primary / 46x60 fallback — virtual path + strict CompressedTexture2D) ----

    [HarmonyPatch("MapMarkerPath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void MapMarkerPathPostfix(CharacterModel __instance, ref string __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (__result != StockMapMarker) return;
            if (ResourceLoader.Exists(MapMarkerPrimaryPath)) __result = MapMarkerPrimaryPath;
            else if (ResourceLoader.Exists(MapMarkerFallbackPath)) __result = MapMarkerFallbackPath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] MapMarkerPathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.MapMarker), MethodType.Getter)]
    [HarmonyPostfix]
    public static void MapMarkerPostfix(CharacterModel __instance, ref CompressedTexture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, StockMapMarker)) return;
            var custom = TryLoadCompressedTexture2D(MapMarkerPrimaryPath)
                         ?? TryLoadCompressedTexture2D(MapMarkerFallbackPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] MapMarkerPostfix skipped: {ex.Message}");
        }
    }

    // ---- 4. Character Select Icons (132x195 unlocked & matched locked — virtual path + strict CompressedTexture2D) ----

    [HarmonyPatch("CharacterSelectIconPath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void CharacterSelectIconPathPostfix(CharacterModel __instance, ref string __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (__result != StockSelect) return;
            if (ResourceLoader.Exists(CharSelectIconPath)) __result = CharSelectIconPath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CharacterSelectIconPathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch("CharacterSelectLockedIconPath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void CharacterSelectLockedIconPathPostfix(CharacterModel __instance, ref string __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (__result != StockLocked) return;
            if (ResourceLoader.Exists(CharSelectLockedIconPath)) __result = CharSelectLockedIconPath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CharacterSelectLockedIconPathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.CharacterSelectIcon), MethodType.Getter)]
    [HarmonyPostfix]
    public static void CharacterSelectIconPostfix(CharacterModel __instance, ref CompressedTexture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, StockSelect)) return;
            var custom = TryLoadCompressedTexture2D(CharSelectIconPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CharacterSelectIconPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(CharacterModel.CharacterSelectLockedIcon), MethodType.Getter)]
    [HarmonyPostfix]
    public static void CharacterSelectLockedIconPostfix(CharacterModel __instance, ref CompressedTexture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            if (!IsTexture(__result, StockLocked)) return;
            var custom = TryLoadCompressedTexture2D(CharSelectLockedIconPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CharacterSelectLockedIconPostfix skipped: {ex.Message}");
        }
    }
}

// Gurio queues one more icon write after Ready and after player selection
// messages. Check only the affected slot after drawing, never inside Draw.
// The signal belongs to the icon, and the weak table does not keep a row alive.
internal sealed class ManagedIconWatch
{
    private static readonly ConditionalWeakTable<TextureRect, ManagedIconWatch> Bound = new();
    private readonly TextureRect _icon;

    internal static void Track(TextureRect? icon)
    {
        if (SkinCompatGuard.UsesManagedScenes && icon != null && GodotObject.IsInstanceValid(icon) &&
            !icon.IsQueuedForDeletion())
            Bound.GetValue(icon, static slot => new ManagedIconWatch(slot));
    }

    private ManagedIconWatch(TextureRect icon)
    {
        _icon = icon;
        icon.Connect(CanvasItem.SignalName.Draw, Callable.From(AfterDraw),
            (uint)GodotObject.ConnectFlags.Deferred);
    }

    private void AfterDraw()
    {
        if (!SkinCompatGuard.UsesManagedScenes || !GodotObject.IsInstanceValid(_icon) ||
            !_icon.IsInsideTree() || _icon.IsQueuedForDeletion()) return;
        if (_icon.GetParent() is NMultiplayerPlayerState row) MultiplayerPortraitPatch.Sync(row);
        else if (_icon.GetParent() is NMultiplayerVoteContainer votes) MapVoteSkin.Observe(votes);
    }
}

// Co-op rows own their own textures. A top bar refresh does not change
// them, and one Silent can be local while another uses the stock visuals.
[HarmonyPatch(typeof(NMultiplayerPlayerState))]
internal static class MultiplayerPortraitPatch
{
    private const string StockIcon = CharacterUiPatch.StockIcon;
    private const string StockOutline = CharacterUiPatch.StockOutline;
    private const string Energy = "TopInfoContainer/EnergyCountContainer/";
    private static readonly StringName FontOutline = new("font_outline_color");

    internal static void RefreshRows()
    {
        var list = NRun.Instance?.GlobalUi?.MultiplayerPlayerContainer;
        if (list == null || !GodotObject.IsInstanceValid(list) || !list.IsInsideTree()) return;
        foreach (var child in list.GetChildren())
            if (child is NMultiplayerPlayerState row) Sync(row);
    }

    [HarmonyPostfix, HarmonyPatch(nameof(NMultiplayerPlayerState._Ready))]
    private static void OnReady(NMultiplayerPlayerState __instance, bool __runOriginal)
    {
        if (__runOriginal) Sync(__instance);
    }

    [HarmonyPostfix, HarmonyPatch("RefreshCombatValues")]
    private static void OnValues(NMultiplayerPlayerState __instance, bool __runOriginal)
    {
        // A remote manager selection may change without a local settings
        // signal. Re-evaluate that row when the host updates its energy.
        if (!__runOriginal || !GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableIcons) return;
        if (SkinCompatGuard.UsesManagedScenes) Sync(__instance);
        else if (GeminiSilentConfig.LocalPlayerOnly) Sync(__instance, labelOnly: true);
    }

    internal static void Sync(NMultiplayerPlayerState row, bool labelOnly = false)
    {
        try
        {
            if (!GodotObject.IsInstanceValid(row) || !row.IsInsideTree() || row.IsQueuedForDeletion() ||
                row.Player is not { Character: Silent } player) return;
            bool custom = CharacterUiPatch.UsePlayerIcons(player, out bool remoteOwner);
            if (labelOnly && custom) return;
            if (!labelOnly)
            {
                var icon = row.GetNodeOrNull<TextureRect>("CharacterIcon");
                ManagedIconWatch.Track(icon);
                var outline = icon?.GetNodeOrNull<TextureRect>("CharacterOutline");
                // Public has no outline. Apply only to an intact stock/owned
                // pair, but always relinquish our half if the other is foreign.
                bool pair = custom && Known(icon, StockIcon, CharacterUiPatch.TopBarIconPath, remoteOwner) &&
                            (outline == null || Known(outline, StockOutline, CharacterUiPatch.TopBarOutlinePath, remoteOwner));
                CharacterUiPatch.SyncTexture(icon, StockIcon, CharacterUiPatch.TopBarIconPath, pair, remoteOwner: remoteOwner);
                CharacterUiPatch.SyncTexture(outline, StockOutline, CharacterUiPatch.TopBarOutlinePath, pair, remoteOwner: remoteOwner);
            }

            var orb = row.GetNodeOrNull<TextureRect>(Energy + "Image");
            if (!Known(orb, EnergyOrbPatch.OriginalCardIcon, EnergyOrbPatch.CardEnergyIconPath, remoteOwner)) return;
            if (!labelOnly)
                CharacterUiPatch.SyncTexture(orb, EnergyOrbPatch.OriginalCardIcon, EnergyOrbPatch.CardEnergyIconPath, custom, remoteOwner: remoteOwner);
            var label = row.GetNodeOrNull<Control>(Energy + "EnergyCount");
            if (label == null || !label.HasThemeColorOverride(FontOutline)) return;
            var prior = custom ? EnergyOrbPatch.VanillaLabelOutlineColor : EnergyOrbPatch.HakimiOutlineColor;
            if (label.GetThemeColor(FontOutline).IsEqualApprox(prior))
                label.AddThemeColorOverride(FontOutline,
                    custom ? EnergyOrbPatch.HakimiOutlineColor : EnergyOrbPatch.VanillaLabelOutlineColor);
        }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Co-op portrait refresh skipped: {ex.Message}"); }
    }

    private static bool Known(TextureRect? slot, string stock, string own, bool remoteOwner) =>
        slot != null && GodotObject.IsInstanceValid(slot) && !slot.IsQueuedForDeletion() &&
        (CharacterUiPatch.IsTexture(slot.Texture, stock, remoteOwner) || CharacterUiPatch.IsTexture(slot.Texture, own));
}

/// <summary>
/// 顶栏头像初始化后绑定联机隔离与 BaseLib 实时热刷新。
/// </summary>
[HarmonyPatch(typeof(NTopBarPortrait), nameof(NTopBarPortrait.Initialize))]
public static class TopBarPortraitPatch
{
    [HarmonyPostfix]
    public static void InitializePostfix(NTopBarPortrait __instance, Player player)
    {
        try
        {
            CharacterUiPatch.TrackAndSyncTopBarPortrait(__instance, player);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] TopBarPortraitPatch skipped: {ex.Message}");
        }
    }
}

/// <summary>
/// 卡牌图鉴左上角静默猎手筛选圆头像替换（card_library.tscn 硬编码了 %SilentPool/Image 与 Image/Shadow）。
/// 仅替换 Image 与 Image/Shadow，绝不触碰 SelectionReticle，支持 BaseLib 热开关即时恢复原版。
/// </summary>
[HarmonyPatch(typeof(NCardLibrary), nameof(NCardLibrary._Ready))]
public static class CardLibrarySilentFilterPatch
{
    [HarmonyPostfix]
    public static void ReadyPostfix(NCardLibrary __instance)
    {
        try
        {
            CharacterUiPatch.TrackAndSyncCardLibraryFilter(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CardLibrarySilentFilterPatch skipped: {ex.Message}");
        }
    }
}

/// <summary>
/// 哈基米星夜亮紫主题色补丁（地图作画线条 / 联机名牌色 / 联机瞄准线色，纯视觉零玩法侵入）：
/// - 经 live sts2.dll 验证 NMapDrawings.CreateLineForPlayer 直接读取 Character.MapDrawingColor（Silent 原版为深绿 #2F6729）；
/// - 替换为高辨识度鲜明亮紫 #7E3BFF（在羊皮纸底图清晰鲜明，且与亡灵契约师品红 #AC0486 / 故障机器人青蓝 #0D638C 明确区分）；
/// - 同步统一联机角色名牌与联机瞄准线为柔和星夜亮紫，关闭 EnableMod 或 EnableIcons 即刻回退原版。
/// </summary>
[HarmonyPatch(typeof(Silent))]
public static class SilentThemeColorPatches
{
    public static readonly Color HakimiMapDrawingColor = new(0.494f, 0.231f, 1.0f, 1.0f);          // #7E3BFF 鲜明亮紫
    public static readonly Color HakimiNameColor = new(0.773f, 0.608f, 1.0f, 1.0f);                // #C59BFF 星夜淡紫
    public static readonly Color HakimiRemoteTargetingLineColor = new(0.608f, 0.420f, 1.0f, 1.0f); // #9B6BFF 幻彩亮紫

    [HarmonyPatch(nameof(Silent.MapDrawingColor), MethodType.Getter)]
    [HarmonyPostfix]
    public static void MapDrawingColorPostfix(ref Color __result)
    {
        if (GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableIcons)
        {
            __result = HakimiMapDrawingColor;
        }
    }

    [HarmonyPatch(nameof(Silent.NameColor), MethodType.Getter)]
    [HarmonyPostfix]
    public static void NameColorPostfix(ref Color __result)
    {
        if (GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableIcons)
        {
            __result = HakimiNameColor;
        }
    }

    [HarmonyPatch(nameof(Silent.RemoteTargetingLineColor), MethodType.Getter)]
    [HarmonyPostfix]
    public static void RemoteTargetingLineColorPostfix(ref Color __result)
    {
        if (GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableIcons)
        {
            __result = HakimiRemoteTargetingLineColor;
        }
    }
}

internal enum VoteLayerAction { Leave, Apply, Restore }

internal static class VoteLayerPolicy
{
    // Art is a pair; on a disabled or incomplete pair only undo a layer this mod actually owns.
    internal static VoteLayerAction Decide(bool eligible, bool pairAvailable, bool layerOwned) =>
        eligible && pairAvailable ? VoteLayerAction.Apply : layerOwned ? VoteLayerAction.Restore : VoteLayerAction.Leave;
}

// Map vote rows are not top-bar portraits or single-player route markers. Use the host's
// player-to-node pairing; never infer a player's identity from visible child order.
[HarmonyPatch]
internal static class MapVoteSkin
{
    const string Root = "res://gemini_silent_icons/ui_icons/";
    const string Face = Root + "b06_vote_silent_face.png";
    const string Outline = Root + "b06_vote_silent_outline.png";
    static readonly Type Host = typeof(NMultiplayerVoteContainer);
    static readonly MethodInfo? Hook = Host.GetMethod("RefreshPlayerVotes",
        BindingFlags.Instance | BindingFlags.Public | BindingFlags.NonPublic, null, new[] { typeof(bool) }, null);
    static readonly Type? RowType = Host.GetNestedType("VoteIcon", BindingFlags.NonPublic | BindingFlags.Public);
    static readonly FieldInfo? Rows = Host.GetField("_votes", BindingFlags.Instance | BindingFlags.NonPublic);
    static readonly FieldInfo? Retiring = Host.GetField("_iconsAnimatingOut", BindingFlags.Instance | BindingFlags.NonPublic);
    static readonly FieldInfo? Owner = RowType?.GetField("player");
    static readonly FieldInfo? Icon = RowType?.GetField("node");
    static readonly List<WeakReference<NMultiplayerVoteContainer>> Tracked = new();

    [HarmonyPrepare] static bool Prepare() => Hook?.ReturnType == typeof(void) && Rows != null && Owner != null && Icon != null;
    [HarmonyTargetMethod] static MethodBase? TargetMethod() => Hook;
    internal static void Observe(NMultiplayerVoteContainer container) => Postfix(container);

    [HarmonyPostfix] static void Postfix(NMultiplayerVoteContainer __instance)
    {
        try
        {
            if (!IsMapVote(__instance)) return;
            var seen = false;
            for (var i = Tracked.Count - 1; i >= 0; i--)
            {
                if (!Tracked[i].TryGetTarget(out var c) || !Live(c)) Tracked.RemoveAt(i);
                else if (ReferenceEquals(c, __instance)) seen = true;
            }
            if (!seen) Tracked.Add(new WeakReference<NMultiplayerVoteContainer>(__instance));
            Update(__instance);
        }
        catch (Exception) { /* optional host view */ }
    }

    static bool Live(Node? n) => n != null && GodotObject.IsInstanceValid(n) && n.IsInsideTree() && !n.IsQueuedForDeletion();
    static bool IsMapVote(NMultiplayerVoteContainer c)
    {
        if (!Live(c)) return false;
        for (Node? p = c.GetParent(); p != null; p = p.GetParent())
            if (p is NMapPoint point) return point.VoteContainer == c;
        return false;
    }

    internal static void RefreshActive()
    {
        for (var i = Tracked.Count - 1; i >= 0; i--)
        {
            if (!Tracked[i].TryGetTarget(out var c) || !IsMapVote(c)) Tracked.RemoveAt(i);
            else Update(c);
        }
    }

    static void Update(NMultiplayerVoteContainer c)
    {
        ApplyRows(Rows?.GetValue(c) as System.Collections.IEnumerable);
        ApplyRows(Retiring?.GetValue(c) as System.Collections.IEnumerable);
        void ApplyRows(System.Collections.IEnumerable? rows)
        {
            if (rows == null) return;
            foreach (var row in rows)
            {
                if (row == null || !RowType!.IsInstanceOfType(row) || Owner?.GetValue(row) is not Player player
                    || Icon?.GetValue(row) is not TextureRect face || !Live(face) || face.GetParent() != c) continue;
                if (player.Character is not Silent) continue;
                ManagedIconWatch.Track(face);
                var outline = face.GetNodeOrNull<TextureRect>("Outline");
                if (!Live(outline)) continue;
                bool local = LocalContext.IsMe(player), remoteOwner = false;
                var use = RestSiteReactionPolicy.Eligible(GeminiSilentConfig.EnableMod, GeminiSilentConfig.EnableIcons,
                    player.Character is Silent, local, GeminiSilentConfig.ReplaceTeammateSilent) &&
                    CharacterUiPatch.AllowsPlayerSkin(player, local, out remoteOwner);
                var faceArt = use ? CharacterUiPatch.TryLoadTexture2D(Face) : null;
                var outlineArt = use ? CharacterUiPatch.TryLoadTexture2D(Outline) : null;
                var oldFace = face.Texture;
                var oldOutline = outline!.Texture;
                bool ours = CharacterUiPatch.IsCachedTexture(Face, oldFace);
                bool ourOutline = CharacterUiPatch.IsCachedTexture(Outline, oldOutline);
                // The host can initialise a remote row from our global Silent
                // getter, even before the first vote animation has started.
                bool top = CharacterUiPatch.IsTexture(oldFace, CharacterUiPatch.TopBarIconPath);
                bool topOutline = CharacterUiPatch.IsTexture(oldOutline, CharacterUiPatch.TopBarOutlinePath);
                bool both = faceArt != null && outlineArt != null &&
                            (ours || top || CharacterUiPatch.IsTexture(oldFace, CharacterUiPatch.StockIcon, remoteOwner)) &&
                            (ourOutline || topOutline || CharacterUiPatch.IsTexture(oldOutline, CharacterUiPatch.StockOutline, remoteOwner));
                switch (VoteLayerPolicy.Decide(use, both, ours || top))
                {
                    case VoteLayerAction.Apply:
                        if (!ours) face.Texture = faceArt;
                        break;
                    case VoteLayerAction.Restore:
                        Restore(face, oldFace, player.Character.IconTexture, CharacterUiPatch.TopBarIconPath, CharacterUiPatch.StockIcon);
                        break;
                }
                if (!Live(outline) || outline.Texture != oldOutline) continue;
                switch (VoteLayerPolicy.Decide(use, both, ourOutline || topOutline))
                {
                    case VoteLayerAction.Apply:
                        if (!ourOutline) outline.Texture = outlineArt;
                        break;
                    case VoteLayerAction.Restore:
                        Restore(outline, oldOutline, player.Character.IconOutlineTexture, CharacterUiPatch.TopBarOutlinePath, CharacterUiPatch.StockOutline);
                        break;
                }
            }
        }
    }

    // The character getter is global. If it handed back our own top-bar
    // artwork, use the stock resource directly. Keep any third-party result.
    static void Restore(TextureRect slot, Texture2D? old, Texture2D? candidate, string own, string stock)
    {
        if (candidate == null || !GodotObject.IsInstanceValid(candidate) || candidate == old ||
            CharacterUiPatch.IsTexture(candidate, own))
            candidate = CharacterUiPatch.TryLoadTexture2D(stock);
        if (GodotObject.IsInstanceValid(candidate) && Live(slot) && slot.Texture == old)
            slot.Texture = candidate;
    }
}
