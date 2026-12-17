using System;
using System.Runtime.CompilerServices;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;

namespace GeminiSilent.Patches;

internal static partial class PrismProcPatch
{
    private static readonly ConditionalWeakTable<CardModel,NostalgiaPower> Recalled = new();
    private static readonly ConditionalWeakTable<RollingBoulderPower,WeakReference<PlayerChoiceContext>> Boulders = new();

    // The action runs later on a Godot signal. Only the actual damage result qualifies.
    [HarmonyPatch(typeof(RollingBoulderPower), nameof(RollingBoulderPower.AfterPlayerTurnStart))]
    [HarmonyPrefix]
    private static void BeforeBoulder(RollingBoulderPower __instance, PlayerChoiceContext? choiceContext, Player? player)
    {
        try
        {
            if (player == null || !ReferenceEquals(player, __instance.Owner.Player)) return;
            Boulders.Remove(__instance);
            if (choiceContext != null && IsWatching(__instance))
                Boulders.Add(__instance, new WeakReference<PlayerChoiceContext>(choiceContext));
        }
        catch (Exception ex) { Report(ex); }
    }

    private static bool FirstBoulderHit(RollingBoulderPower power, PlayerChoiceContext context)
    {
        if (!Boulders.TryGetValue(power,out var scope) || !scope.TryGetTarget(out var actual)
            || !ReferenceEquals(actual,context)) return false;
        Boulders.Remove(power);
        return true;
    }

    [HarmonyPatch(typeof(PlayerCombatState), nameof(PlayerCombatState.GainEnergy))]
    [HarmonyPrefix]
    private static void BeforeEnergy(PlayerCombatState __instance, out int __state)
    {
        __state = -1;
        try
        {
            if (Enabled && LivingEffectScope.Current?.Source is AutomationPower power &&
                ReferenceEquals(power.Owner.Player?.PlayerCombatState, __instance)) __state=__instance.Energy;
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(PlayerCombatState), nameof(PlayerCombatState.GainEnergy))]
    [HarmonyPostfix]
    private static void AfterEnergy(PlayerCombatState __instance, int __state)
    {
        try
        {
            if (__state < 0 || __instance.Energy <= __state || LivingEffectScope.Current is not {Fired:false} scope
                || scope.Source is not AutomationPower power || !IsWatching(power)
                || !ReferenceEquals(power.Owner.Player?.PlayerCombatState, __instance)) return;
            scope.Fired = true;
            Notify(power, "energy_received", delta:__instance.Energy-__state);
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterCardGeneratedForCombat))]
    [HarmonyPrefix]
    private static void OnGeneratedAttack(ICombatState combatState, CardModel? card, Player? creator)
    {
        try
        {
            if (!Enabled || card is not {Type:CardType.Attack} || creator == null || !ReferenceEquals(card.Owner,creator)
                || card.Pile?.Type != PileType.Hand || LivingEffectScope.Current is not {Fired:false} scope
                || scope.Source is not CalamityPower power || !ReferenceEquals(creator,power.Owner.Player)
                || !IsLocal(power,combatState)) return;
            scope.Fired = true;
            Notify(power, "generated_attack_in_hand", card.Id?.Entry);
        }
        catch (Exception ex) { Report(ex); }
    }

    // Selection screens can pause for any duration. Only a real move into the
    // owner's hand is evidence. An empty selection has no callback.
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterCardChangedPiles))]
    [HarmonyPrefix]
    private static void OnMovedCard(ICombatState? combatState, CardModel? card, PileType oldPile)
    {
        try
        {
            if (!Enabled || card == null || combatState == null) return;
            if (oldPile==PileType.Play && Recalled.TryGetValue(card,out var source))
            {
                Recalled.Remove(card);
                if (card.Pile?.Type==PileType.Draw && ReferenceEquals(card.Owner,source.Owner.Player)
                    && IsLocal(source,combatState)) Notify(source, "played_card_to_draw", card.Id?.Entry);
            }
            if (card.Pile?.Type != PileType.Hand || LivingEffectScope.Current is not {Fired:false} scope ||
                scope.Source is not { } power || !ReferenceEquals(card.Owner,power.Owner.Player)
                || !IsLocal(power,combatState)) return;
            if (power is EntropyPower && oldPile == PileType.Hand)
            {
                scope.Fired = true;
                Notify(power, "transformed_card_in_hand", card.Id?.Entry);
            }
            else if (power is StratagemPower && oldPile==PileType.Draw)
            {
                scope.Fired = true;
                Notify(power, "selected_draw_to_hand", card.Id?.Entry);
            }
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(NostalgiaPower), nameof(NostalgiaPower.AfterModifyingCardPlayResultLocation))]
    [HarmonyPrefix]
    private static void BeforeRecall(NostalgiaPower __instance, CardModel? card, CardLocation location)
    {
        try
        {
            if (card == null) return;
            Recalled.Remove(card);
            if (IsWatching(__instance) && location.pileType==PileType.Draw && location.position==CardPilePosition.Top
                && ReferenceEquals(card.Owner,__instance.Owner.Player)) Recalled.Add(card,__instance);
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.BeforeCardPlayed))]
    [HarmonyPrefix]
    private static void OnActualAutoPlay(ICombatState combatState, CardPlay? cardPlay)
    {
        try
        {
            if (!Enabled || cardPlay?.IsAutoPlay != true || LivingEffectScope.Current is not {Fired:false} scope ||
                scope.Source is not MayhemPower power || !ReferenceEquals(cardPlay.Card.Owner,power.Owner.Player)
                || !IsLocal(power,combatState)) return;
            scope.Fired = true;
            Notify(power, "auto_play_started",cardPlay.Card.Id?.Entry);
        }
        catch (Exception ex) { Report(ex); }
    }
}
