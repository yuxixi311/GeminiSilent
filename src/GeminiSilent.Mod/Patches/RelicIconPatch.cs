using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Relics;
using MegaCrit.Sts2.Core.Nodes;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-1：全部 10 枚静默猎手专属遗物图标替换（BigIcon 256x256 / Icon 85x85 / IconOutline 85x85 同源轮廓）。
/// - 覆盖 SilentRelicPool 全 8 枚（蛇之戒指、异蛇头骨、铜钹、扭曲漏斗、螺线飞镖、纸鹤、结实绷带、忍术卷轴）
///   + 初始升级遗物长蛇戒指（RingOfTheDrake）+ 共享古遗物美味饼干（YummyCookie 静默形态）；
/// - 根治 .NET 9 跨 Mod 内联（v0.9.1）：BaseLib 在本 Mod 之前 Patch 了 NRelic.Reload / NCharacterSelectScreen.SelectCharacter，
///   导致非虚 15B getter（Icon/IconOutline/BigIcon）被 RyuJIT 内联绕过！
///   因此主通道直接 Patch RelicModel 的 3 个 virtual 路径属性（PackedIconPath / PackedIconOutlinePath / BigIconPath）
///   及 ResolvedBigIconPath，与 BaseLib.Patches.UI.RelicImageOverridePatch 架构一致，同时保留纹理 getter 兜底；
/// - 严格隔离 YummyCookie：先校验 !IsCanonical（避免图鉴/预览触发 AssertMutable 异常），且仅当
///   Owner.Character is Silent 且满足 LocalPlayerOnly（并兼容战绩回放 LocalContext.NetId == null）时才替换，绝不影响其他 4 名角色；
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

    internal static bool TryResolveStem(RelicModel relic, out string stem)
    {
        stem = string.Empty;

        if (!GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableIcons) return false;

        if (ExclusiveRelicStems.TryGetValue(relic.GetType(), out var mapped))
        {
            // Respect LocalPlayerOnly only when a live run has an active LocalContext.NetId
            // (prevents false rejection on Run History / Relic Library / Main Menu screens).
            if (!relic.IsCanonical && GeminiSilentConfig.LocalPlayerOnly)
            {
                var owner = relic.Owner;
                if (owner != null && LocalContext.NetId.HasValue && !LocalContext.IsMe(owner))
                {
                    return false;
                }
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
            if (GeminiSilentConfig.LocalPlayerOnly && LocalContext.NetId.HasValue && !LocalContext.IsMe(owner))
            {
                return false;
            }

            stem = "yummy_cookie_silent";
            return true;
        }

        return false;
    }

    private static bool TryResolveIconPath(RelicModel relic, out string resPath)
    {
        resPath = string.Empty;
        if (!TryResolveStem(relic, out var stem)) return false;
        var candidate = $"{IconRoot}{stem}.png";
        if (!ResourceLoader.Exists(candidate)) return false;
        resPath = candidate;
        return true;
    }

    private static bool TryResolveOutlinePath(RelicModel relic, out string resPath)
    {
        resPath = string.Empty;
        if (!TryResolveStem(relic, out var stem)) return false;
        var candidate = $"{OutlineRoot}{stem}_outline.png";
        if (!ResourceLoader.Exists(candidate)) return false;
        resPath = candidate;
        return true;
    }

    private static bool TryResolveBigIconPath(RelicModel relic, out string resPath)
    {
        resPath = string.Empty;
        if (!TryResolveStem(relic, out var stem)) return false;
        var candidate = $"{BigRoot}{stem}.png";
        if (!ResourceLoader.Exists(candidate)) return false;
        resPath = candidate;
        return true;
    }

    private static readonly MethodInfo? RelicIconChangedMethod =
        AccessTools.Method(typeof(RelicModel), "RelicIconChanged");

    /// <summary>
    /// BaseLib 配置项实时变更时清理静默遗物的 _resolvedBigIconPath 缓存，保证热切换即时生效/回退。
    /// </summary>
    public static void RefreshRelicIconCache()
    {
        if (RelicIconChangedMethod is not { } changed) return;
        try
        {
            // BaseLib can apply saved settings before ModelDb.Init. AllRelics
            // enumerates the starting relics of *every* character, including
            // characters which may not exist yet. Only touch loaded owners.
            void RefreshIfLoaded(Type type)
            {
                var relic = ModelDb.GetByIdOrNull<RelicModel>(ModelDb.GetId(type));
                if (relic != null && relic.GetType() == type)
                    changed.Invoke(relic, null);
            }
            foreach (var type in ExclusiveRelicStems.Keys) RefreshIfLoaded(type);
            RefreshIfLoaded(typeof(YummyCookie));
            RefreshInventory(changed);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RefreshRelicIconCache skipped: {ex.Message}");
        }
    }

    // The big-icon cache belongs to the model. The live HUD holds two
    // separate textures which survive cache invalidation and card redraws.
    private static void RefreshInventory(MethodInfo changed)
    {
        var inventory = NRun.Instance?.GlobalUi?.RelicInventory;
        if (inventory == null || !GodotObject.IsInstanceValid(inventory) || !inventory.IsInsideTree()) return;
        foreach (var holder in inventory.RelicNodes.ToArray())
        {
            if (holder == null || !GodotObject.IsInstanceValid(holder) || !holder.IsInsideTree()) continue;
            var node = holder.Relic;
            if (node == null || !GodotObject.IsInstanceValid(node) || !node.IsNodeReady() ||
                node.IsQueuedForDeletion() || node.Model is not { } model || model.IsCanonical) continue;
            if (!ExclusiveRelicStems.TryGetValue(model.GetType(), out var stem))
            {
                if (model is not YummyCookie || model.Owner?.Character is not Silent) continue;
                stem = "yummy_cookie_silent";
            }
            changed.Invoke(model, null);

            var icon = node.Icon;
            var outline = node.Outline;
            if (icon?.Texture is not { } a || outline?.Texture is not { } b) continue;
            bool enabled = TryResolveStem(model, out _);
            if (!Matches(a, b, stem, !enabled)) continue;
            var next = model.Icon;
            var border = model.IconOutline;
            if (!Matches(next, border, stem, enabled) || !GodotObject.IsInstanceValid(node) ||
                !node.IsInsideTree() || node.IsQueuedForDeletion() || !ReferenceEquals(node.Model, model) ||
                !GodotObject.IsInstanceValid(icon) || !GodotObject.IsInstanceValid(outline) ||
                icon.Texture != a || outline.Texture != b) continue;
            // Never reload the relic or touch the used, wax or pulse state.
            icon.Texture = next;
            outline.Texture = border;
        }
    }

    internal static void RefreshStarter(RingOfTheSnake relic, TextureRect? icon, TextureRect? outline)
    {
        bool enabled = TryResolveStem(relic, out _);
        CharacterUiPatch.SyncTexture(icon, "res://images/atlases/relic_atlas.sprites/ring_of_the_snake.tres",
            IconRoot + "ring_of_the_snake.png", enabled, relic.Icon);
        CharacterUiPatch.SyncTexture(outline, "res://images/atlases/relic_outline_atlas.sprites/ring_of_the_snake.tres",
            OutlineRoot + "ring_of_the_snake_outline.png", enabled, relic.IconOutline);
    }

    private static string OriginalPath(string stem, string layer)
    {
        string file = stem == "yummy_cookie_silent" ? "yummy_cookie" : stem;
        return layer switch
        {
            "big" => $"res://images/relics/{file}.png",
            "outline" => $"res://images/atlases/relic_outline_atlas.sprites/{file}.tres",
            _ => $"res://images/atlases/relic_atlas.sprites/{file}.tres"
        };
    }

    private static bool Matches(Texture2D? icon, Texture2D? outline, string stem, bool custom)
    {
        if (icon == null || outline == null ||
            !GodotObject.IsInstanceValid(icon) || !GodotObject.IsInstanceValid(outline)) return false;
        string a = custom ? $"{IconRoot}{stem}.png" : OriginalPath(stem, "icon");
        string b = custom ? $"{OutlineRoot}{stem}_outline.png" : OriginalPath(stem, "outline");
        return icon.ResourcePath == a && outline.ResourcePath == b &&
               ResourceLoader.Load<Texture2D>(a) == icon && ResourceLoader.Load<Texture2D>(b) == outline;
    }

    // ---- 1. Primary Virtual Path Getters (100% immune to BaseLib/RyuJIT inlining!) ----

    [HarmonyPatch(nameof(RelicModel.PackedIconPath), MethodType.Getter)]
    [HarmonyPostfix]
    public static void PackedIconPathPostfix(RelicModel __instance, ref string __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem) || __result != OriginalPath(stem, "icon")) return;
            if (TryResolveIconPath(__instance, out var customPath))
            {
                __result = customPath;
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.PackedIconPathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch("PackedIconOutlinePath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void PackedIconOutlinePathPostfix(RelicModel __instance, ref string __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem) || __result != OriginalPath(stem, "outline")) return;
            if (TryResolveOutlinePath(__instance, out var customPath))
            {
                __result = customPath;
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.PackedIconOutlinePathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch("BigIconPath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void BigIconPathPostfix(RelicModel __instance, ref string __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem) || __result != OriginalPath(stem, "big")) return;
            if (TryResolveBigIconPath(__instance, out var customPath))
            {
                __result = customPath;
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.BigIconPathPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch("ResolvedBigIconPath", MethodType.Getter)]
    [HarmonyPostfix]
    public static void ResolvedBigIconPathPostfix(RelicModel __instance, ref string __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem) || __result != OriginalPath(stem, "big")) return;
            if (TryResolveBigIconPath(__instance, out var customPath))
            {
                __result = customPath;
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.ResolvedBigIconPathPostfix skipped: {ex.Message}");
        }
    }

    // ---- 2. Secondary Texture Getters (belt-and-suspenders fallback for non-inlined callers) ----

    [HarmonyPatch(nameof(RelicModel.BigIcon), MethodType.Getter)]
    [HarmonyPostfix]
    public static void BigIconPostfix(RelicModel __instance, ref Texture2D __result)
    {
        try
        {
            if (!TryResolveStem(__instance, out var stem)) return;
            if (!CharacterUiPatch.IsTexture(__result, OriginalPath(stem, "big"))) return;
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
            if (!CharacterUiPatch.IsTexture(__result, OriginalPath(stem, "icon"))) return;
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
            if (!CharacterUiPatch.IsTexture(__result, OriginalPath(stem, "outline"))) return;
            var custom = CharacterUiPatch.TryLoadTexture2D($"{OutlineRoot}{stem}_outline.png");
            if (custom != null && GodotObject.IsInstanceValid(custom)) __result = custom;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RelicIconPatch.IconOutlinePostfix skipped: {ex.Message}");
        }
    }
}
