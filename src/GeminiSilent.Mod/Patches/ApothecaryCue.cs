using System;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

// The native BubbleBubble puff plays on an unpoisoned target, too. Observe
// a committed increase, never the animation, the card text, or a prediction.
[HarmonyPatch(typeof(Hook), nameof(Hook.AfterPowerAmountChanged))]
internal static class ApothecaryCue
{
    [HarmonyPrefix]
    private static void OnAmount(PowerModel? power, decimal amount, Creature? applier, CardModel? cardSource)
    {
        if (cardSource is not (BubbleBubble or Outbreak) || power is not PoisonPower || amount <= 0) return;
        try
        {
            if (!GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableSkeleton ||
                !GeminiSilentConfig.EnableCardDirector || !GeminiSilentConfig.EnableExtendedCombatVfx ||
                (int)GeminiSilentConfig.EffectQuality <= 0 || power.Amount <= 0 ||
                power.Owner is not { IsEnemy: true, IsAlive: true } enemy ||
                !ReferenceEquals(applier, cardSource.Owner.Creature) ||
                !CreatureVisualsPatch.IsLocalSilentOwner(cardSource.Owner) ||
                !ReferenceEquals(enemy.CombatState, cardSource.Owner.Creature.CombatState)) return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(cardSource.Owner.Creature);
            var room = NCombatRoom.Instance;
            if (director == null || !GodotObject.IsInstanceValid(director) || !director.HasMethod("apothecary_dose")
                || room == null || !GodotObject.IsInstanceValid(room)) return;
            var node = room.GetCreatureNode(enemy);
            if (node == null || !GodotObject.IsInstanceValid(node)) return;
            director.Call("apothecary_dose", cardSource is Outbreak ? "outbreak" : "bubble_bubble", node.VfxSpawnPosition);
        }
        catch (Exception e) { GD.PushWarning($"[GeminiSilent] Apothecary cue skipped: {e.Message}"); }
    }
}
