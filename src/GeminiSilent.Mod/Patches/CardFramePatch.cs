using System;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;

namespace GeminiSilent.Patches;

/// <summary>
/// 为静默猎手（哈基米）牌池应用蓝紫幻彩星夜卡框 Shader，并支持 BaseLib 开关实时回退原版。
/// </summary>
[HarmonyPatch(typeof(CardPoolModel))]
public static class CardFramePatch
{
    public const string FrameMaterialResPath = "res://gemini_silent/shaders/hakimi_card_frame.tres";
    private static ShaderMaterial? _cachedMaterial;
    private static bool _loadAttempted;

    internal static ShaderMaterial? GetOrLoadMaterial()
    {
        if (_cachedMaterial != null && GodotObject.IsInstanceValid(_cachedMaterial))
        {
            return _cachedMaterial;
        }
        if (_loadAttempted && _cachedMaterial == null)
        {
            return null;
        }
        _loadAttempted = true;
        try
        {
            if (ResourceLoader.Exists(FrameMaterialResPath))
            {
                _cachedMaterial = ResourceLoader.Load<ShaderMaterial>(FrameMaterialResPath);
                RefreshShaderParameters();
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Could not load custom card frame material: {ex.Message}");
        }
        return _cachedMaterial;
    }

    internal static bool Owns(Material? material) => _cachedMaterial != null &&
        GodotObject.IsInstanceValid(_cachedMaterial) && material == _cachedMaterial;

    public static void DisposeCachedResources()
    {
        // Other active views or the game's resource cache may still own this resource.
        if (_cachedMaterial != null && GodotObject.IsInstanceValid(_cachedMaterial)
            && _cachedMaterial.GetReferenceCount() == 1) _cachedMaterial.Dispose();
        _cachedMaterial = null;
        _loadAttempted = false;
    }

    public static void RefreshShaderParameters()
    {
        if (_cachedMaterial == null || !GodotObject.IsInstanceValid(_cachedMaterial)) return;
        _cachedMaterial.SetShaderParameter("quality_tier", (int)GeminiSilentConfig.EffectQuality);
        _cachedMaterial.SetShaderParameter("shimmer_speed", (float)GeminiSilentConfig.CardFrameShimmerSpeed);
    }

    [HarmonyPatch(nameof(CardPoolModel.FrameMaterial), MethodType.Getter)]
    [HarmonyPostfix]
    public static void FrameMaterialPostfix(CardPoolModel __instance, ref Material __result)
    {
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableCardFrame) return;
        if (__instance is not SilentCardPool) return;

        var mat = GetOrLoadMaterial();
        if (mat != null && GodotObject.IsInstanceValid(mat))
        {
            __result = mat;
        }
    }
}
