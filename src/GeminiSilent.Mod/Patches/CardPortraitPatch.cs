using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.UI;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Screens;

namespace GeminiSilent.Patches;

/// <summary>
/// 按需双清晰度无损路由静默猎手及衍生小刀（Shiv）卡面至 GeminiSilentCards.pck：
/// - CardModel.Portrait（手牌/卡组缩略图）优先加载 atlas/（500×380 2× 无损 VP8L，抗锯齿闪烁），缺失时回退 hd/；
/// - CardModel.BigPortrait（右键放大检视）加载 hd/（1000×760 官方满血无损 VP8L），缺失时回退 atlas/；
/// 仅有一个取图入口时两种尺寸共用高清图。开关变化也会同步当前手牌和检视页。
/// </summary>
[HarmonyPatch]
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
        if (loaded != null) TextureCache[fullPath] = loaded;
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

    private static readonly MethodInfo? BigGetter = typeof(CardModel).GetProperty("BigPortrait")?.GetMethod;

    private static readonly MethodInfo? SetTexture = typeof(NCard).GetMethod("SetPortraitTexture",
        BindingFlags.Public | BindingFlags.Instance, null, new[] { typeof(Texture2D) }, null);

    internal static bool Enabled => GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.CardArtEnabled;

    // An image from a different stock card can itself be another mod's overlay.
    // Check the exact slot and card, not just the texture directory.
    internal static bool MatchesPortrait(string path, bool owned, string primary, string? fallback, bool enlarged)
    {
        if (owned)
            return path == AtlasRoot + primary || path == HdRoot + primary ||
                   (fallback != null && (path == AtlasRoot + fallback || path == HdRoot + fallback));
        return path == "res://images/atlases/card_atlas.sprites/" + primary[..^4] + ".tres" ||
               (enlarged && path == "res://images/packed/card_portraits/" + primary);
    }

    internal static void Refresh(NCard card, CardModel model)
    {
        if (card.Visibility != ModelVisibility.Visible || !card.IsInsideTree() ||
            !TryGetCandidateKeys(model, out var key, out var fallback)) return;
        var slot = card.GetNodeOrNull<TextureRect>(
            model.Rarity == CardRarity.Ancient ? "%AncientPortrait" : "%Portrait");
        if (slot == null || !slot.Visible || slot.IsQueuedForDeletion() || !card.IsAncestorOf(slot) ||
            slot.Texture is not { } current || !GodotObject.IsInstanceValid(current)) return;

        bool enabled = Enabled, enlarged = BigGetter != null && card.GetParent() is NInspectCardScreen;
        if (enabled == OwnsPortrait(current) ||
            !MatchesPortrait(current.ResourcePath, !enabled, key, fallback, enlarged) ||
            (enabled && !CharacterUiPatch.IsTexture(current, current.ResourcePath))) return;

        // Resolve through the host and its other patches. Never reassign the
        // model or reload the hand, selection, upgrade preview or card pool.
        var next = enlarged ? BigGetter!.Invoke(model, null) as Texture2D : model.Portrait;
        if (next == null || !GodotObject.IsInstanceValid(next) || enabled != OwnsPortrait(next) ||
            (enabled && !MatchesPortrait(next.ResourcePath, true, key, fallback, enlarged)) ||
            enabled != Enabled || !GodotObject.IsInstanceValid(card) || !card.IsInsideTree() ||
            card.IsQueuedForDeletion() || !ReferenceEquals(card.Model, model) ||
            !GodotObject.IsInstanceValid(slot) || slot.IsQueuedForDeletion() || slot.Texture != current) return;

        // The host setter, where present, also updates the portrait blur.
        if (SetTexture != null) SetTexture.Invoke(card, new object[] { next });
        else slot.Texture = next;
    }

    [HarmonyTargetMethods]
    private static IEnumerable<MethodBase> Targets()
    {
        yield return AccessTools.PropertyGetter(typeof(CardModel), nameof(CardModel.Portrait));
        if (BigGetter != null) yield return BigGetter;
    }

    [HarmonyPostfix]
    public static void PortraitPostfix(CardModel __instance, MethodBase __originalMethod, ref Texture2D __result, bool __runOriginal)
    {
        if (!__runOriginal || !Enabled || __result == null || !GodotObject.IsInstanceValid(__result)) return;
        if (!TryGetCandidateKeys(__instance, out var primaryKey, out var fallbackKey)) return;

        // Respect a provider's short-circuit, packed override or already-resolved
        // result even when its Harmony priority places us after that provider.
        bool big = BigGetter != null && __originalMethod.Equals(BigGetter);
        if (!MatchesPortrait(__result.ResourcePath, false, primaryKey, fallbackKey, big) ||
            !CharacterUiPatch.IsTexture(__result, __result.ResourcePath)) return;

        // Hosts with only one getter reuse it for enlarged previews.
        var custom = BigGetter == null || big
            ? TryLoadForTier(HdRoot, AtlasRoot, primaryKey, fallbackKey)
            : TryLoadForTier(AtlasRoot, HdRoot, primaryKey, fallbackKey);
        if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
    }
}
