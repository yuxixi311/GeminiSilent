using System;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Nodes.Cards;

namespace GeminiSilent.Patches;

// Returned cards can outlive a run. Drop only our bindings after the
// native pool owns the detached card. Never free or edit a shared resource.
[HarmonyPatch(typeof(NCard), nameof(NCard.OnFreedToPool))]
internal static class PooledCardVisualPatch
{
    private static readonly FieldInfo? Frame = AccessTools.Field(typeof(NCard), "_frame");
    private static readonly FieldInfo? Energy = AccessTools.Field(typeof(NCard), "_energyIcon");
    private static readonly FieldInfo? AncientPortrait = AccessTools.Field(typeof(NCard), "_ancientPortrait");

    [HarmonyPostfix]
    private static void Postfix(NCard __instance, bool __runOriginal)
    {
        if (!__runOriginal) return;
        try
        {
            if (!GodotObject.IsInstanceValid(__instance) || __instance.IsInsideTree() ||
                __instance.GetParent() != null || __instance.IsQueuedForDeletion()) return;

            if (Frame?.GetValue(__instance) is TextureRect frame && GodotObject.IsInstanceValid(frame) &&
                !frame.IsInsideTree() && __instance.IsAncestorOf(frame) &&
                frame.Material is ShaderMaterial material && GodotObject.IsInstanceValid(material) &&
                material.ResourcePath == CardFramePatch.FrameMaterialResPath)
                frame.Material = null;

            if (Energy?.GetValue(__instance) is TextureRect icon && GodotObject.IsInstanceValid(icon) &&
                !icon.IsInsideTree() && __instance.IsAncestorOf(icon) &&
                icon.Texture is { } texture && GodotObject.IsInstanceValid(texture) &&
                texture.ResourcePath == EnergyOrbPatch.CardEnergyIconPath)
                icon.Texture = null;

            // Native OnFreedToPool clears %Portrait only. Ancient cards use a separate slot.
            if (AncientPortrait?.GetValue(__instance) is TextureRect portrait &&
                GodotObject.IsInstanceValid(portrait) && !portrait.IsInsideTree() &&
                !portrait.IsQueuedForDeletion() && __instance.IsAncestorOf(portrait) &&
                portrait.Texture is { } art && GodotObject.IsInstanceValid(art) &&
                CardPortraitPatch.OwnsPortrait(art))
                portrait.Texture = null;

            // Only drop our association. The tween belongs to the game.
            CardTrailPatch.ForgetPooledDraw(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Pooled card cleanup skipped: {ex.Message}");
        }
    }
}
