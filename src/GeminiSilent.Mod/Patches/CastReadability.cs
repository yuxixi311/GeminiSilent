using System;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Nodes.Vfx.Cards;
using MegaCrit.Sts2.Core.Nodes.Vfx.Utilities;

namespace GeminiSilent.Patches;

// Own only the overlapping native foreground. Leave both animations running
// so that their callbacks, pooling, choice timing and teardown stay native.
internal static class CastReadability
{
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_READABILITY_TRACE") == "1";

    internal static bool HasArt(Creature? actor, string? key = null)
    {
        if (actor == null || !GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableSkeleton ||
            !GeminiSilentConfig.EnableCardDirector || !GeminiSilentConfig.EnableExtendedCombatVfx ||
            GeminiSilentConfig.EffectQuality is not (QualityPreset.Medium or QualityPreset.High) ||
            !CreatureVisualsPatch.IsLocalSilentOwner(actor.Player) ||
            CreatureVisualsPatch.TryFindLocalSilentDirector(actor) is not { } director ||
            !Live(director) || !director.Get("_extended_combat_vfx_enabled").AsBool()) return false;
        return key == null || (director.HasMethod("ink_serial") && director.Call("ink_serial", key).AsInt64() > 0);
    }

    internal static bool Live(Node node) => GodotObject.IsInstanceValid(node) && node.IsInsideTree() && !node.IsQueuedForDeletion();

    internal static void YieldForeground(CanvasItem item, string key)
    {
        var color = item.Modulate;
        color.A = 0f;
        item.Modulate = color;
        if (Trace) GD.Print($"[GeminiSilent] Native foreground yielded to {key}.");
    }
}

[HarmonyPatch]
internal static class DreamForeground
{
    // OnPlay can suspend for an arbitrary time while the player chooses.
    // Scope the factory to that exact continuation, not the next VFX event.
    private static readonly AsyncLocal<WeakReference<Creature>?> Owner = new();

    [HarmonyPrefix, HarmonyPatch(typeof(Nightmare), "OnPlay")]
    private static void Begin(Nightmare __instance, out WeakReference<Creature>? __state)
    {
        __state = Owner.Value;
        Owner.Value = null;
        try
        {
            var who = __instance.Owner?.Creature;
            if (who != null && CastReadability.HasArt(who, "nightmare")) Owner.Value = new(who);
        }
        catch (Exception) { /* Keep native artwork. */ }
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(Nightmare), "OnPlay")]
    private static void End(WeakReference<Creature>? __state) => Owner.Value = __state;

    [HarmonyPostfix, HarmonyPatch(typeof(NNightmareHandsVfx), nameof(NNightmareHandsVfx.Create))]
    private static void Hands(NNightmareHandsVfx? __result, bool __runOriginal)
    {
        try
        {
            if (!__runOriginal || __result == null || !GodotObject.IsInstanceValid(__result) ||
                __result.IsQueuedForDeletion() || Owner.Value is not { } link ||
                !link.TryGetTarget(out var actor) || !CastReadability.HasArt(actor)) return;
            CastReadability.YieldForeground(__result, "nightmare");
        }
        catch (Exception) { /* An unrecognized instance keeps its own presentation. */ }
    }
}

[HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayFullScreenInCombat), typeof(string), typeof(Creature))]
internal static class PulseForeground
{
    [HarmonyPrefix]
    private static void Start(string __0, Creature? __1, out (Node? Parent, int Count) __state)
    {
        __state = default;
        if (__0 != "vfx/vfx_adrenaline" || __1 == null) return;
        try
        {
            if (!CastReadability.HasArt(__1, "adrenaline")) return;
            var parent = __1.GetVfxContainer();
            if (parent != null && CastReadability.Live(parent)) __state = (parent, parent.GetChildCount());
        }
        catch (Exception) { /* Missing parent leaves the native effect intact. */ }
    }

    [HarmonyPostfix]
    private static void Finish((Node? Parent, int Count) __state, bool __runOriginal)
    {
        if (!__runOriginal || __state.Parent is not { } parent) return;
        try
        {
            if (!CastReadability.Live(parent) || parent.GetChildCount() != __state.Count + 1 ||
                parent.GetChild(__state.Count) is not NVfxSpine pulse || !CastReadability.Live(pulse) ||
                pulse.GetParent() != parent || pulse.SceneFilePath != "res://scenes/vfx/vfx_adrenaline.tscn") return;
            CastReadability.YieldForeground(pulse, "adrenaline");
        }
        catch (Exception) { /* Leave unrelated Spine effects untouched. */ }
    }
}
