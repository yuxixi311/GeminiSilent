using System;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

// One knot per real power instance. Never infer loss of HP from the next card.
[HarmonyPatch]
internal static class StrangleCue
{
    private static readonly ConditionalWeakTable<StranglePower, Node> Marks = new();

    private static bool Visible => GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton
        && GeminiSilentConfig.EnableCardDirector && GeminiSilentConfig.EnablePersistentStatusAuras
        && GeminiSilentConfig.EnableExtendedCombatVfx && (int)GeminiSilentConfig.EffectQuality > 0;

    private static void Release(StranglePower power)
    {
        if (!Marks.TryGetValue(power, out var node)) return;
        Marks.Remove(power);
        if (GodotObject.IsInstanceValid(node) && !node.IsQueuedForDeletion()) node.QueueFree();
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterPowerAmountChanged))]
    [HarmonyPrefix]
    private static void OnAmount(PowerModel? power, decimal amount, Creature? applier, CardModel? cardSource)
    {
        if (power is not StranglePower knot) return;
        try
        {
            if (knot.Amount <= 0) { Release(knot); return; }
            if (amount <= 0 || !Visible || knot.Owner is not { IsEnemy: true, IsAlive: true } victim) return;
            var player = applier?.Player ?? cardSource?.Owner;
            if (!CreatureVisualsPatch.IsLocalSilentOwner(player)) return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(player!.Creature);
            var room = NCombatRoom.Instance;
            if (director == null || !GodotObject.IsInstanceValid(director) || !director.HasMethod("tie_strangle")
                || room == null || !GodotObject.IsInstanceValid(room)) return;
            var enemy = room.GetCreatureNode(victim);
            if (enemy == null || !GodotObject.IsInstanceValid(enemy)) return;
            if (Marks.TryGetValue(knot, out var existing) && GodotObject.IsInstanceValid(existing)
                && !existing.IsQueuedForDeletion()) return;
            if (director.Call("tie_strangle", enemy, enemy.VfxSpawnPosition).AsGodotObject() is Node mark)
                Marks.AddOrUpdate(knot, mark);
        }
        catch (Exception e) { GD.PushWarning($"[GeminiSilent] Knot attachment skipped: {e.Message}"); }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterDamageGiven))]
    [HarmonyPrefix]
    private static void OnLoss(PlayerChoiceContext? choiceContext, Creature? target, CardModel? cardSource, DamageResult? results)
    {
        try
        {
            if (cardSource != null || results == null || results.UnblockedDamage <= 0
                || choiceContext?.LastInvolvedModel is not StranglePower knot
                || !ReferenceEquals(knot.Owner, target) || !Marks.TryGetValue(knot, out var mark)) return;
            if (!Visible || target?.IsAlive != true) { Release(knot); return; }
            if (GodotObject.IsInstanceValid(mark) && !mark.IsQueuedForDeletion() && mark.HasMethod("tighten"))
                mark.Call("tighten");
        }
        catch (Exception e) { GD.PushWarning($"[GeminiSilent] Knot pulse skipped: {e.Message}"); }
    }

    [HarmonyPatch(typeof(Creature), nameof(Creature.RemovePowerInternal))]
    [HarmonyPostfix]
    private static void OnRemove(PowerModel power)
    {
        if (power is not StranglePower knot) return;
        try { Release(knot); }
        catch (Exception e) { GD.PushWarning($"[GeminiSilent] Knot release skipped: {e.Message}"); }
    }
}
