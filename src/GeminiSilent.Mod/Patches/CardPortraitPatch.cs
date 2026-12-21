using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;

namespace GeminiSilent.Patches;

/// <summary>
/// 按需双清晰度无损路由静默猎手及衍生小刀（Shiv）卡面至 GeminiSilentCards.pck：
/// - CardModel.Portrait（手牌/卡组缩略图）优先加载 atlas/（500×380 2× 无损 VP8L，抗锯齿闪烁），缺失时回退 hd/；
/// - CardModel.BigPortrait（右键放大检视）加载 hd/（1000×760 官方满血无损 VP8L），缺失时回退 atlas/；
/// 关闭 EnableMod 或 EnableCardArt 即可瞬时回退原版卡面，未绘制卡牌自动保留原版不出错。
/// </summary>
[HarmonyPatch(typeof(CardModel))]
public static class CardPortraitPatch
{
    private const string AtlasRoot = "res://gemini_silent/cards/atlas/";
    private const string HdRoot = "res://gemini_silent/cards/hd/";

    private static readonly Dictionary<string, Texture2D?> TextureCache = new(StringComparer.OrdinalIgnoreCase);

    internal static bool OwnsPortrait(Texture2D texture)
    {
        var path = texture.ResourcePath;
        return (path.StartsWith(AtlasRoot, StringComparison.Ordinal) ||
                path.StartsWith(HdRoot, StringComparison.Ordinal)) &&
               TextureCache.TryGetValue(path, out var cached) &&
               cached != null && GodotObject.IsInstanceValid(cached) &&
               cached.GetInstanceId() == texture.GetInstanceId();
    }

    // One connection for the game window, even when changing runs.
    // Texture instances may still be held by the native card previews.
    private static ulong cacheRoot;
    private static void BindCacheLifetime()
    {
        if (cacheRoot != 0 || Engine.GetMainLoop() is not SceneTree tree || tree.Root is not { } root) return;
        root.TreeExiting += ReleasePortraits;
        cacheRoot = root.GetInstanceId();
    }

    private static void ReleasePortraits()
    {
        if (GodotObject.InstanceFromId(cacheRoot) is Window root)
            root.TreeExiting -= ReleasePortraits;
        cacheRoot = 0;
        // At tree shutdown only, release wrappers whose sole remaining
        // native reference belongs to this cache. Shared art stays alive.
        foreach (var texture in TextureCache.Values)
            if (texture != null && GodotObject.IsInstanceValid(texture) && texture.GetReferenceCount() == 1)
                texture.Dispose();
        TextureCache.Clear();
    }

    private static bool TryGetCandidateKeys(CardModel card, out string primaryKey, out string? fallbackKey)
    {
        primaryKey = string.Empty;
        fallbackKey = null;

        var idEntry = card.Id?.Entry;
        if (string.IsNullOrEmpty(idEntry)) return false;

        var normalized = idEntry.ToLowerInvariant();
        if (normalized == "shiv")
        {
            primaryKey = "token/shiv.png";
            return true;
        }

        if (card.VisualCardPool is SilentCardPool)
        {
            // Match STS2 v0.114.0 portrait naming (e.g., strike_silent, defend_silent, afterimage, blade_dance)
            primaryKey = $"silent/{normalized}.png";
            if (normalized.Contains('_'))
            {
                var compact = normalized.Replace("_", string.Empty);
                if (!string.IsNullOrEmpty(compact) && compact != normalized)
                {
                    fallbackKey = $"silent/{compact}.png";
                }
            }
            return true;
        }

        return false;
    }

    private static Texture2D? TryLoadTextureAtPath(string fullPath)
    {
        if (TextureCache.TryGetValue(fullPath, out var cached))
        {
            if (cached == null || GodotObject.IsInstanceValid(cached))
            {
                return cached;
            }
            TextureCache.Remove(fullPath);
        }

        Texture2D? loaded = null;
        try
        {
            if (ResourceLoader.Exists(fullPath))
            {
                loaded = ResourceLoader.Load<Texture2D>(fullPath);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Failed loading custom portrait {fullPath}: {ex.Message}");
        }

        BindCacheLifetime();
        TextureCache[fullPath] = loaded;
        return loaded;
    }

    private static Texture2D? TryLoadForTier(string primaryRoot, string secondaryRoot, string primaryKey, string? fallbackKey)
    {
        // Primary resolution tier (exact key, then underscore-stripped compatibility key)
        var tex = TryLoadTextureAtPath(primaryRoot + primaryKey);
        if (tex != null && GodotObject.IsInstanceValid(tex)) return tex;

        if (fallbackKey != null)
        {
            tex = TryLoadTextureAtPath(primaryRoot + fallbackKey);
            if (tex != null && GodotObject.IsInstanceValid(tex)) return tex;
        }

        // Secondary resolution tier fallback
        tex = TryLoadTextureAtPath(secondaryRoot + primaryKey);
        if (tex != null && GodotObject.IsInstanceValid(tex)) return tex;

        if (fallbackKey != null)
        {
            tex = TryLoadTextureAtPath(secondaryRoot + fallbackKey);
            if (tex != null && GodotObject.IsInstanceValid(tex)) return tex;
        }

        return null;
    }

    [HarmonyPatch(nameof(CardModel.Portrait), MethodType.Getter)]
    [HarmonyPostfix]
    public static void PortraitPostfix(CardModel __instance, ref Texture2D __result)
    {
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableCardArt) return;
        if (!TryGetCandidateKeys(__instance, out var primaryKey, out var fallbackKey)) return;

        var custom = TryLoadForTier(AtlasRoot, HdRoot, primaryKey, fallbackKey);
        if (custom != null && GodotObject.IsInstanceValid(custom))
        {
            __result = custom;
        }
    }

    [HarmonyPatch(nameof(CardModel.BigPortrait), MethodType.Getter)]
    [HarmonyPostfix]
    public static void BigPortraitPostfix(CardModel __instance, ref Texture2D __result)
    {
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableCardArt) return;
        if (!TryGetCandidateKeys(__instance, out var primaryKey, out var fallbackKey)) return;

        var custom = TryLoadForTier(HdRoot, AtlasRoot, primaryKey, fallbackKey);
        if (custom != null && GodotObject.IsInstanceValid(custom))
        {
            __result = custom;
        }
    }
}
