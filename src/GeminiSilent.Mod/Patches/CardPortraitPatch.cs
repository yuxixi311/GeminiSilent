using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;

namespace GeminiSilent.Patches;

/// <summary>
/// 按需路由静默猎手及衍生小刀（Shiv）卡面至 GeminiSilentCards.pck。
/// 关闭 EnableCardArt 即可瞬时回退原版卡面，且未绘制完成的卡牌自动保留原版卡面不出错。
/// </summary>
[HarmonyPatch(typeof(CardModel))]
public static class CardPortraitPatch
{
    private const string CardsRoot = "res://gemini_silent/cards/";
    private static readonly Dictionary<string, Texture2D?> TextureCache = new(StringComparer.OrdinalIgnoreCase);

    private static bool IsTargetCard(CardModel card, out string relKey)
    {
        relKey = string.Empty;
        var idEntry = card.Id?.Entry;
        if (string.IsNullOrEmpty(idEntry)) return false;

        var normalized = idEntry.ToLowerInvariant();
        if (normalized == "shiv")
        {
            relKey = "token/shiv.png";
            return true;
        }

        if (card.VisualCardPool is SilentCardPool)
        {
            // Match STS2 v0.114.0 portrait naming (e.g., strike_silent, defend_silent, afterimage, blade_dance)
            relKey = $"silent/{normalized}.png";
            return true;
        }

        return false;
    }

    private static Texture2D? TryLoadCustomPortrait(string relKey)
    {
        if (TextureCache.TryGetValue(relKey, out var cached))
        {
            if (cached == null || GodotObject.IsInstanceValid(cached))
            {
                return cached;
            }
            TextureCache.Remove(relKey);
        }

        var fullPath = CardsRoot + relKey;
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

        TextureCache[relKey] = loaded;
        return loaded;
    }

    [HarmonyPatch(nameof(CardModel.Portrait), MethodType.Getter)]
    [HarmonyPostfix]
    public static void PortraitPostfix(CardModel __instance, ref Texture2D __result)
    {
        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod || !cfg.EnableCardArt) return;
        if (!IsTargetCard(__instance, out var relKey)) return;

        var custom = TryLoadCustomPortrait(relKey);
        if (custom != null && GodotObject.IsInstanceValid(custom))
        {
            __result = custom;
        }
    }

    [HarmonyPatch(nameof(CardModel.BigPortrait), MethodType.Getter)]
    [HarmonyPostfix]
    public static void BigPortraitPostfix(CardModel __instance, ref Texture2D __result)
    {
        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod || !cfg.EnableCardArt) return;
        if (!IsTargetCard(__instance, out var relKey)) return;

        var custom = TryLoadCustomPortrait(relKey);
        if (custom != null && GodotObject.IsInstanceValid(custom))
        {
            __result = custom;
        }
    }
}
