using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Relics;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-1：全部 10 枚静默猎手专属遗物图标替换（BigIcon 256x256 / Icon 85x85 / IconOutline 85x85 同源轮廓）。
/// - 覆盖 SilentRelicPool 全 8 枚（蛇之戒指、异蛇头骨、铜钹、扭曲漏斗、螺线飞镖、纸鹤、结实绷带、忍术卷轴）
///   + 初始升级遗物长蛇戒指（RingOfTheDrake）+ 共享古遗物美味饼干（YummyCookie 静默形态）；
/// - 严格隔离 YummyCookie：先校验 !IsCanonical（避免图鉴/预览触发 AssertMutable 异常），且仅当
///   Owner.Character is Silent 且满足 LocalPlayerOnly 时才替换，绝不影响其他 4 名角色；
/// - 全部受 EnableMod && EnableIcons 控制，PNG 缺失时静默回退原版。
/// </summary>
[HarmonyPatch(typeof(RelicModel))]
public static class RelicIconPatch
{
    private const string BigRoot = "res://gemini_silent_icons/relics/big/";
    private const string IconRoot = "res://gemini_silent_icons/relics/icon/";
    private const string OutlineRoot = "res://gemini_silent_icons/relics/outline/";

    private static readonly Dictionary<Type, string> ExclusiveRelicStems = new()
    {
        [typeof(RingOfTheSnake)] = "ring_of_the_snake",
        [typeof(RingOfTheDrake)] = "ring_of_the_drake",
        [typeof(SneckoSkull)]    = "snecko_skull",
        [typeof(Tingsha)]        = "tingsha",
        [typeof(TwistedFunnel)]  = "twisted_funnel",
        [typeof(HelicalDart)]    = "helical_dart",
        [typeof(PaperKrane)]     = "paper_krane",
        [typeof(ToughBandages)]  = "tough_bandages",
        [typeof(NinjaScroll)]    = "ninja_scroll",
    };

    private static bool TryResolveStem(RelicModel relic, out string stem)
    {
        stem = string.Empty;

        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod || !cfg.EnableIcons) return false;

        if (ExclusiveRelicStems.TryGetValue(relic.GetType(), out var mapped))
        {
            // Respect LocalPlayerOnly if this relic is a live owned instance in multiplayer
            if (!relic.IsCanonical && cfg.LocalPlayerOnly)
            {
                var owner = relic.Owner;
                if (owner != null && !LocalContext.IsMe(owner)) return false;
            }

            stem = mapped;
            return true;
        }

        if (relic is YummyCookie)
        {
            // CRITICAL: Check !IsCanonical BEFORE accessing Owner (Owner calls AssertMutable()!).
            if (relic.IsCanonical) return false;
            var owner = relic.Owner;
            if (owner?.Character is not Silent) return false;
            if (cfg.LocalPlayerOnly && !LocalContext.IsMe(owner)) return false;

            stem = "yummy_cookie_silent";
            return true;
        }

        return false;
    }

    [HarmonyPatch(nameof(RelicModel.BigIcon), MethodType.Getter)]
    [HarmonyPostfix]
    public static void BigIconPostfix(RelicModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem)) return;
            var custom = CharacterUiPatch.TryLoadTexture2D($"{BigRoot}{stem}.png");
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.BigIconPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(RelicModel.Icon), MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconPostfix(RelicModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem)) return;
            var custom = CharacterUiPatch.TryLoadTexture2D($"{IconRoot}{stem}.png");
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.IconPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(RelicModel.IconOutline), MethodType.Getter)]
    [HarmonyPostfix]
    public static void IconOutlinePostfix(RelicModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem)) return;
            var custom = CharacterUiPatch.TryLoadTexture2D($"{OutlineRoot}{stem}_outline.png");
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.IconOutlinePostfix skipped: {ex.Message}");
        }
    }
}
