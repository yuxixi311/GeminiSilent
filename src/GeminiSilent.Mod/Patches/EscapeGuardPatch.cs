using System;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Combat.History;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models.Cards;

namespace GeminiSilent.Patches;

// An enchantment can grant block using the same CardPlay after OnPlay.
// Only follow the card's own async execution, including the draw await.
[HarmonyPatch]
internal static class EscapeGuardPatch
{
    private static readonly AsyncLocal<CardPlay?> Active = new();

    [HarmonyPrefix]
    [HarmonyPatch(typeof(EscapePlan), "OnPlay")]
    private static void Enter(CardPlay cardPlay, out CardPlay? __state)
    {
        __state = Active.Value;
        Active.Value = cardPlay;
    }

    [HarmonyFinalizer]
    [HarmonyPatch(typeof(EscapePlan), "OnPlay")]
    private static void Leave(CardPlay? __state) => Active.Value = __state;

    // History records the integer gain before the native presentation wait.
    [HarmonyPostfix]
    [HarmonyPatch(typeof(CombatHistory), nameof(CombatHistory.BlockGained))]
    private static void Confirm(ICombatState combatState, Creature receiver, int amount, CardPlay? cardPlay)
    {
        try
        {
            if (amount < 1 || cardPlay is null || !ReferenceEquals(Active.Value, cardPlay)
                || cardPlay.Card is not EscapePlan card || receiver?.Player is not { } owner
                || !ReferenceEquals(card.Owner, owner) || !ReferenceEquals(receiver.CombatState, combatState)
                || !GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableSkeleton
                || !GeminiSilentConfig.EnableCardDirector || !GeminiSilentConfig.EnableExtendedCombatVfx
                || !CreatureVisualsPatch.IsLocalSilentOwner(owner)) return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(receiver);
            if (director is null || !GodotObject.IsInstanceValid(director)
                || !director.HasMethod("confirm_escape_guard")) return;
            director.Call("confirm_escape_guard");
            PoisonImpactPatch.Log("escape_guard", "escape_plan");
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }
}
