using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.UI;
using MegaCrit.Sts2.Core.Helpers;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Combat;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-1：哈基米五层星辉战斗能量球 + 74x74 卡角能量徽章 + 24x24 内联能量图标（100% 纯视觉只读）。
/// - NEnergyCounter._Ready：仅针对静默猎手（遵循 LocalPlayerOnly）替换 Layer1..5 TextureRect 与前后粒子着色，
///   同时快照原版贴图/着色，支持 BaseLib 开关实时热切换回退原版；
/// - Silent.EnergyLabelOutlineColor & SilentCardPool.EnergyOutlineColor：统一替换为星夜深紫蓝 #1A1044FF；
/// - CardPoolModel.EnergyIconPath & EnergyIconHelper.GetPath(string)：经 live IL 验证二者共同服务 74x74 卡角/悬停能量图标，
///   统一路由至 res://gemini_silent_icons/energy_orb/energy_silent.png；
/// - LocString.GetFormattedText：经 live IL 验证 EnergyIconsFormatter 内联输出 [img]res://images/packed/sprite_fonts/silent_energy_icon.png[/img]，
///   安全定向替换为 24x24 res://gemini_silent_icons/energy_orb/silent_energy_icon.png。
/// </summary>
public static class EnergyOrbPatch
{
    private const string OrbRoot = "res://gemini_silent_icons/energy_orb/";

    public const string CardEnergyIconPath = OrbRoot + "energy_silent.png";
    public const string InlineEnergyIconPath = OrbRoot + "silent_energy_icon.png";

    internal const string OriginalCardIcon = "res://images/atlases/ui_atlas.sprites/card/energy_silent.tres";

    private static readonly (string NodePath, string ResPath)[] OrbLayerBindings =
    {
        ("Layers/Layer1",                 OrbRoot + "silent_orb_layer_1.png"),
        ("Layers/RotationLayers/Layer2",  OrbRoot + "silent_orb_layer_2.png"),
        ("Layers/RotationLayers/Layer3",  OrbRoot + "silent_orb_layer_3.png"),
        ("Layers/Layer4",                 OrbRoot + "silent_orb_layer_4.png"),
        ("Layers/Layer5",                 OrbRoot + "silent_orb_layer_5.png"),
    };

    // Spec colors (module_c1_ui_coop_orb_relics_spec v1.1)
    internal static readonly Color HakimiOutlineColor = new(0x1A / 255f, 0x10 / 255f, 0x44 / 255f, 1.0f);
    internal static readonly Color VanillaCardOutlineColor = new("1A6625");
    internal static readonly Color VanillaLabelOutlineColor = new("004F04");
    private static readonly Color HakimiBackVfxTint = new(0x72 / 255f, 0xD8 / 255f, 0xFF / 255f, 1.0f);
    private static readonly Color HakimiFrontVfxTint = new(0xC4 / 255f, 0x9E / 255f, 0xFF / 255f, 1.0f);
    private static readonly Color HakimiSpeckVfxTint = new(0xDA / 255f, 0x86 / 255f, 0xEC / 255f, 1.0f);

    private static readonly StringName FontOutlineColorName = new("font_outline_color");
    private const string StockOrbRoot = "res://images/ui/combat/energy_counters/silent/";
    private static readonly StringName OriginalSelfModulateMeta = new("_gemini_silent_orig_vfx_selfmod");
    private static readonly StringName OriginalVisibleMeta = new("_gemini_silent_orig_vfx_vis");
    private static readonly StringName OriginalLabelOutlineMeta = new("_gemini_silent_orig_lbl_outline");

    private static readonly FieldInfo? PlayerField = AccessTools.Field(typeof(NEnergyCounter), "_player");
    private static readonly FieldInfo? LabelField = AccessTools.Field(typeof(NEnergyCounter), "_label");
    private static readonly FieldInfo? BackVfxField = AccessTools.Field(typeof(NEnergyCounter), "_backVfx");
    private static readonly FieldInfo? FrontVfxField = AccessTools.Field(typeof(NEnergyCounter), "_frontVfx");
    private static readonly MethodInfo? RefreshLabelMethod = AccessTools.Method(typeof(NEnergyCounter), "RefreshLabel");

    private static readonly List<WeakReference<NEnergyCounter>> TrackedCounters = new();

    private static bool _cardEnergyIconExists;
    private static bool _inlineEnergyIconExists;

    internal static bool IsEnabled()
    {
        return GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableIcons;
    }

    internal static bool HasCardEnergyIcon()
    {
        if (!_cardEnergyIconExists && ResourceLoader.Exists(CardEnergyIconPath))
        {
            _cardEnergyIconExists = true;
        }
        return _cardEnergyIconExists;
    }

    internal static bool HasInlineEnergyIcon()
    {
        if (!_inlineEnergyIconExists && ResourceLoader.Exists(InlineEnergyIconPath))
        {
            _inlineEnergyIconExists = true;
        }
        return _inlineEnergyIconExists;
    }

    // NCard sets its icon only on Reload. Rebind the image in place when
    // toggling the master or icon setting, without re-running CanPlay.
    internal static void RefreshCardIcon(NCard card, CardModel model)
    {
        if (!GodotObject.IsInstanceValid(card) || !card.IsInsideTree() || card.IsQueuedForDeletion() ||
            card.Visibility != ModelVisibility.Visible || !ReferenceEquals(card.Model, model) ||
            model.VisualCardPool is not SilentCardPool) return;
        var slot = card.GetNodeOrNull<TextureRect>("%EnergyIcon");
        if (slot == null || slot.IsQueuedForDeletion() || !card.IsAncestorOf(slot) ||
            slot.Texture is not { } current || !GodotObject.IsInstanceValid(current)) return;

        bool enabled = IsEnabled();
        var from = enabled ? OriginalCardIcon : CardEnergyIconPath;
        var to = enabled ? CardEnergyIconPath : OriginalCardIcon;
        // Leave neutral tokens and independently supplied textures alone.
        if (current.ResourcePath != from || ResourceLoader.Load<Texture2D>(from) != current) return;
        var next = model.EnergyIcon;
        if (next == null || !GodotObject.IsInstanceValid(next) || (enabled ? next.ResourcePath != to : next.ResourcePath == from) ||
            IsEnabled() != enabled || !GodotObject.IsInstanceValid(card) || !card.IsInsideTree() ||
            card.IsQueuedForDeletion() || !ReferenceEquals(card.Model, model) ||
            !GodotObject.IsInstanceValid(slot) || slot.IsQueuedForDeletion() || slot.Texture != current) return;
        slot.Texture = next;

        // Only change the default Silent outline. Discount, upgrade, penalty,
        // insufficient-energy and third-party colors have separate meanings.
        var label = card.GetNodeOrNull<Control>("%EnergyLabel");
        if (label == null || label.IsQueuedForDeletion() || !slot.IsAncestorOf(label) ||
            !label.HasThemeColorOverride(FontOutlineColorName) || model.Pool is not SilentCardPool pool) return;
        var prior = enabled ? VanillaCardOutlineColor : HakimiOutlineColor;
        if (label.GetThemeColor(FontOutlineColorName).IsEqualApprox(prior))
            label.AddThemeColorOverride(FontOutlineColorName, pool.EnergyOutlineColor);
    }

    internal static void ApplyToCounter(NEnergyCounter counter)
    {
        if (!GodotObject.IsInstanceValid(counter)) return;

        var player = PlayerField?.GetValue(counter) as Player;
        if (player?.Character is not Silent) return;

        var useCustom = GeminiSilentConfig.PresentationEnabled
                        && GeminiSilentConfig.EnableIcons
                        && (!GeminiSilentConfig.LocalPlayerOnly || LocalContext.IsMe(player));

        var anyCustomLayerApplied = false;
        foreach (var (nodePath, resPath) in OrbLayerBindings)
        {
            var tr = counter.GetNodeOrNull<TextureRect>(nodePath);
            if (tr == null || !GodotObject.IsInstanceValid(tr)) continue;

            string stock = StockOrbRoot + resPath[OrbRoot.Length..];
            CharacterUiPatch.SyncTexture(tr, stock, resPath, useCustom);
            anyCustomLayerApplied |= CharacterUiPatch.IsCachedTexture(resPath, tr.Texture);
        }

        // Only native and previously installed colours participate. In particular
        // an externally tinted counter cannot become our "original" by accident.
        var label = LabelField?.GetValue(counter) as Control ?? counter.GetNodeOrNull<Control>("Label");
        if (label != null && GodotObject.IsInstanceValid(label))
        {
            var color = label.GetThemeColor(FontOutlineColorName);
            if (useCustom && anyCustomLayerApplied && color.IsEqualApprox(VanillaLabelOutlineColor))
            {
                label.SetMeta(OriginalLabelOutlineMeta, label.HasThemeColorOverride(FontOutlineColorName));
                label.AddThemeColorOverride(FontOutlineColorName, HakimiOutlineColor);
            }
            else if (!useCustom && label.HasMeta(OriginalLabelOutlineMeta))
            {
                if (color.IsEqualApprox(HakimiOutlineColor))
                {
                    if (label.GetMeta(OriginalLabelOutlineMeta).AsBool())
                        label.AddThemeColorOverride(FontOutlineColorName, VanillaLabelOutlineColor);
                    else label.RemoveThemeColorOverride(FontOutlineColorName);
                }
                label.RemoveMeta(OriginalLabelOutlineMeta);
            }
        }

        // Override child particle SelfModulate directly (since .tscn children bake bright green self_modulate)
        // and cleanly hide green-material vfx_ribbon_flipbook_2 while custom orb is active!
        var applyVfx = useCustom && anyCustomLayerApplied;
        var backVfx = BackVfxField?.GetValue(counter) as Node ?? counter.GetNodeOrNull<Node>("EnergyVfxBack");
        var frontVfx = FrontVfxField?.GetValue(counter) as Node ?? counter.GetNodeOrNull<Node>("EnergyVfxFront");
        ApplyVfxTreeStyling(backVfx, applyVfx, HakimiBackVfxTint, HakimiBackVfxTint, hideGreenRibbon: false);
        ApplyVfxTreeStyling(frontVfx, applyVfx, HakimiFrontVfxTint, HakimiSpeckVfxTint, hideGreenRibbon: true);

        try
        {
            RefreshLabelMethod?.Invoke(counter, null);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] NEnergyCounter.RefreshLabel skipped: {ex.Message}");
        }
    }

    private static void ApplyVfxTreeStyling(Node? root, bool applyCustom, Color primaryTint, Color speckTint, bool hideGreenRibbon)
    {
        if (root == null || !GodotObject.IsInstanceValid(root)) return;

        foreach (var child in root.GetChildren())
        {
            if (!GodotObject.IsInstanceValid(child)) continue;

            if (child is CanvasItem ci)
            {
                var name = child.Name.ToString();
                if (hideGreenRibbon && name.Contains("vfx_ribbon_flipbook", StringComparison.OrdinalIgnoreCase))
                {
                    if (applyCustom && !ci.HasMeta(OriginalVisibleMeta))
                    {
                        ci.SetMeta(OriginalVisibleMeta, ci.Visible);
                        ci.Visible = false;
                    }
                    else if (!applyCustom && ci.HasMeta(OriginalVisibleMeta))
                    {
                        if (!ci.Visible) ci.Visible = ci.GetMeta(OriginalVisibleMeta).AsBool();
                        ci.RemoveMeta(OriginalVisibleMeta);
                    }
                }
                else
                {
                    var tint = name.Contains("speck", StringComparison.OrdinalIgnoreCase) ? speckTint : primaryTint;
                    if (applyCustom && !ci.HasMeta(OriginalSelfModulateMeta))
                    {
                        ci.SetMeta(OriginalSelfModulateMeta, ci.SelfModulate);
                        ci.SelfModulate = new Color(tint, ci.SelfModulate.A);
                    }
                    else if (!applyCustom && ci.HasMeta(OriginalSelfModulateMeta))
                    {
                        var original = ci.GetMeta(OriginalSelfModulateMeta).AsColor();
                        if (ci.SelfModulate.IsEqualApprox(new Color(tint, original.A))) ci.SelfModulate = original;
                        ci.RemoveMeta(OriginalSelfModulateMeta);
                    }
                }
            }

            if (child.GetChildCount() > 0)
            {
                ApplyVfxTreeStyling(child, applyCustom, primaryTint, speckTint, hideGreenRibbon);
            }
        }
    }

    internal static void TrackCounter(NEnergyCounter counter)
    {
        TrackedCounters.RemoveAll(r => !r.TryGetTarget(out var c) || !GodotObject.IsInstanceValid(c) || c == counter);
        TrackedCounters.Add(new WeakReference<NEnergyCounter>(counter));
    }

    /// <summary>
    /// BaseLib 配置项实时变更时刷新场上存活的静默猎手战斗能量球。
    /// </summary>
    public static void RefreshActiveCounters()
    {
        try
        {
            for (var i = TrackedCounters.Count - 1; i >= 0; i--)
            {
                if (!TrackedCounters[i].TryGetTarget(out var counter) || !GodotObject.IsInstanceValid(counter))
                {
                    TrackedCounters.RemoveAt(i);
                    continue;
                }
                ApplyToCounter(counter);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RefreshActiveCounters skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(NEnergyCounter), nameof(NEnergyCounter._Ready))]
public static class EnergyCounterReadyPatch
{
    [HarmonyPostfix]
    public static void ReadyPostfix(NEnergyCounter __instance)
    {
        try
        {
            EnergyOrbPatch.TrackCounter(__instance);
            EnergyOrbPatch.ApplyToCounter(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] EnergyCounterReadyPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(Silent), nameof(Silent.EnergyLabelOutlineColor), MethodType.Getter)]
public static class SilentEnergyLabelOutlineColorPatch
{
    [HarmonyPostfix]
    public static void EnergyLabelOutlineColorPostfix(ref Color __result)
    {
        try
        {
            if (!EnergyOrbPatch.IsEnabled()) return;
            if (!__result.IsEqualApprox(EnergyOrbPatch.VanillaLabelOutlineColor)) return;
            __result = EnergyOrbPatch.HakimiOutlineColor;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] SilentEnergyLabelOutlineColorPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(CardPoolModel), nameof(CardPoolModel.EnergyIconPath), MethodType.Getter)]
public static class CardPoolEnergyIconPathPatch
{
    [HarmonyPostfix]
    public static void EnergyIconPathPostfix(CardPoolModel __instance, ref string __result)
    {
        try
        {
            if (!EnergyOrbPatch.IsEnabled() || __instance is not SilentCardPool) return;
            if (__result != EnergyOrbPatch.OriginalCardIcon || !EnergyOrbPatch.HasCardEnergyIcon()) return;
            __result = EnergyOrbPatch.CardEnergyIconPath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CardPoolEnergyIconPathPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(SilentCardPool), nameof(SilentCardPool.EnergyOutlineColor), MethodType.Getter)]
public static class SilentCardPoolEnergyOutlineColorPatch
{
    [HarmonyPostfix]
    public static void EnergyOutlineColorPostfix(ref Color __result)
    {
        try
        {
            if (!EnergyOrbPatch.IsEnabled()) return;
            if (!__result.IsEqualApprox(EnergyOrbPatch.VanillaCardOutlineColor)) return;
            __result = EnergyOrbPatch.HakimiOutlineColor;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] SilentCardPoolEnergyOutlineColorPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(EnergyIconHelper), nameof(EnergyIconHelper.GetPath), new[] { typeof(string) })]
public static class EnergyIconHelperGetPathPatch
{
    [HarmonyPostfix]
    public static void GetPathPostfix(string prefix, ref string __result)
    {
        try
        {
            if (!EnergyOrbPatch.IsEnabled()) return;
            if (!string.Equals(prefix, "silent", StringComparison.OrdinalIgnoreCase)) return;
            if (__result != EnergyOrbPatch.OriginalCardIcon || !EnergyOrbPatch.HasCardEnergyIcon()) return;
            __result = EnergyOrbPatch.CardEnergyIconPath;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] EnergyIconHelperGetPathPatch skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(LocString), nameof(LocString.GetFormattedText))]
public static class InlineEnergyIconPatch
{
    private const string VanillaSilentInlinePath = "res://images/packed/sprite_fonts/silent_energy_icon.png";

    [HarmonyPostfix]
    public static void GetFormattedTextPostfix(ref string __result)
    {
        try
        {
            if (string.IsNullOrEmpty(__result)) return;
            if (!EnergyOrbPatch.IsEnabled()) return;
            if (!__result.Contains(VanillaSilentInlinePath, StringComparison.Ordinal)) return;
            if (!EnergyOrbPatch.HasInlineEnergyIcon()) return;

            __result = __result.Replace(VanillaSilentInlinePath, EnergyOrbPatch.InlineEnergyIconPath, StringComparison.Ordinal);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] InlineEnergyIconPatch skipped: {ex.Message}");
        }
    }
}
