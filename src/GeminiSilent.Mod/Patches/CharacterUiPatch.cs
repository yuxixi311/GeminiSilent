using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.sts2.Core.Nodes.TopBar;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-1：哈基米联机四手、顶栏头像与同源轮廓、地图标记与选人立绘图标（100% 纯视觉只读，零玩法侵入）。
/// - 严格遵守 STS2 IL 类型契约：MapMarker / CharacterSelectIcon / CharacterSelectLockedIcon 均返回
///   Godot 无损导入的 CompressedTexture2D（绝不使用运行时 ImageTexture）；
/// - 全部受 EnableMod && EnableIcons 开关控制，资源未打包时静默回退原版纹理，不报错；
/// - 顶栏 NTopBarPortrait 支持联机 LocalPlayerOnly 隔离及 BaseLib 热开关实时刷新。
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

    private const string TopBarIconPath = UiIconsRoot + "character_icon_silent.png";
    private const string TopBarOutlinePath = UiIconsRoot + "character_icon_silent_outline.png";
    private const string MapMarkerPrimaryPath = UiIconsRoot + "map_marker_silent_49x64.png";
    private const string MapMarkerFallbackPath = UiIconsRoot + "map_marker_silent_46x60.png";
    private const string CharSelectIconPath = UiIconsRoot + "char_select_silent.png";
    private const string CharSelectLockedIconPath = UiIconsRoot + "char_select_silent_locked.png";

    private static readonly StringName OriginalTextureMeta = new("_gemini_silent_orig_icon_tex");

    private static readonly Dictionary<string, Texture2D?> TextureCache =
        new(StringComparer.OrdinalIgnoreCase);

    private static readonly Dictionary<string, CompressedTexture2D?> CompressedCache =
        new(StringComparer.OrdinalIgnoreCase);

    private static readonly List<(WeakReference<NTopBarPortrait> PortraitRef, WeakReference<Player> PlayerRef)> TrackedPortraits = new();

    private static bool IsEnabled()
    {
        var cfg = GeminiSilentConfig.Instance;
        return cfg.EnableMod && cfg.EnableIcons;
    }

    internal static Texture2D? TryLoadTexture2D(string resPath)
    {
        if (TextureCache.TryGetValue(resPath, out var cached))
        {
            if (cached == null || GodotObject.IsInstanceValid(cached))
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

        TextureCache[resPath] = loaded;
        return loaded;
    }

    internal static CompressedTexture2D? TryLoadCompressedTexture2D(string resPath)
    {
        if (CompressedCache.TryGetValue(resPath, out var cached))
        {
            if (cached == null || GodotObject.IsInstanceValid(cached))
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

        CompressedCache[resPath] = loaded;
        return loaded;
    }

    private static void ApplyIconToControlTree(Node? root, bool useCustom)
    {
        if (root == null || !GodotObject.IsInstanceValid(root)) return;

        var customTex = useCustom ? TryLoadTexture2D(TopBarIconPath) : null;
        ApplyIconRecursive(root, useCustom, customTex);
    }

    private static void ApplyIconRecursive(Node node, bool useCustom, Texture2D? customTex)
    {
        if (!GodotObject.IsInstanceValid(node)) return;

        if (node is TextureRect tr)
        {
            if (!tr.HasMeta(OriginalTextureMeta) && tr.Texture != null && GodotObject.IsInstanceValid(tr.Texture))
            {
                tr.SetMeta(OriginalTextureMeta, tr.Texture);
            }

            if (useCustom && customTex != null && GodotObject.IsInstanceValid(customTex))
            {
                tr.Texture = customTex;
            }
            else if (!useCustom && tr.HasMeta(OriginalTextureMeta))
            {
                var orig = tr.GetMeta(OriginalTextureMeta).AsGodotObject() as Texture2D;
                if (orig != null && GodotObject.IsInstanceValid(orig))
                {
                    tr.Texture = orig;
                }
            }
        }

        foreach (var child in node.GetChildren())
        {
            ApplyIconRecursive(child, useCustom, customTex);
        }
    }

    internal static void TrackAndSyncTopBarPortrait(NTopBarPortrait portrait, Player? player)
    {
        if (!GodotObject.IsInstanceValid(portrait) || player?.Character is not Silent) return;

        TrackedPortraits.RemoveAll(entry => !entry.PortraitRef.TryGetTarget(out var p) || !GodotObject.IsInstanceValid(p));
        TrackedPortraits.Add((new WeakReference<NTopBarPortrait>(portrait), new WeakReference<Player>(player)));

        var cfg = GeminiSilentConfig.Instance;
        var shouldUseCustom = cfg.EnableMod && cfg.EnableIcons && (!cfg.LocalPlayerOnly || LocalContext.IsMe(player));
        ApplyIconToControlTree(portrait, shouldUseCustom);
    }

    /// <summary>
    /// BaseLib 配置项实时变更时刷新当前场景中存活的静默猎手顶栏头像。
    /// </summary>
    public static void RefreshActivePortraits()
    {
        try
        {
            var cfg = GeminiSilentConfig.Instance;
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

                var shouldUseCustom = cfg.EnableMod && cfg.EnableIcons && (!cfg.LocalPlayerOnly || LocalContext.IsMe(player));
                ApplyIconToControlTree(portrait, shouldUseCustom);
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
            var custom = TryLoadTexture2D(HandScissorsPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] ArmScissorsTexturePostfix skipped: {ex.Message}");
        }
    }

    // ---- 2. Top-Bar & Co-op Portrait Icons (85x85 + Exact Matched Outline) ----

    [HarmonyPatch(nameof(CharacterModel.IconTexture), MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconTexturePostfix(CharacterModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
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
            ApplyIconToControlTree(__result, IsEnabled());
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] IconControlPostfix skipped: {ex.Message}");
        }
    }

    // ---- 3. Map Marker (49x64 primary / 46x60 fallback — strict CompressedTexture2D) ----

    [HarmonyPatch(nameof(CharacterModel.MapMarker), MethodType.Getter)]
    [HarmonyPostfix]
    public static void MapMarkerPostfix(CharacterModel __instance, ref CompressedTexture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
            var custom = TryLoadCompressedTexture2D(MapMarkerPrimaryPath)
                         ?? TryLoadCompressedTexture2D(MapMarkerFallbackPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] MapMarkerPostfix skipped: {ex.Message}");
        }
    }

    // ---- 4. Character Select Icons (132x195 unlocked & matched locked — strict CompressedTexture2D) ----

    [HarmonyPatch(nameof(CharacterModel.CharacterSelectIcon), MethodType.Getter)]
    [HarmonyPostfix]
    public static void CharacterSelectIconPostfix(CharacterModel __instance, ref CompressedTexture2D __result)
    {
        try
        {
            if (!IsEnabled() || __instance is not Silent) return;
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
            var custom = TryLoadCompressedTexture2D(CharSelectLockedIconPath);
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CharacterSelectLockedIconPostfix skipped: {ex.Message}");
        }
    }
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
