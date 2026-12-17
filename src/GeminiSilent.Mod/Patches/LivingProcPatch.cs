using System;
using System.Collections.Generic;
using System.Runtime.CompilerServices;
using System.Threading.Tasks;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.ValueProps;

namespace GeminiSilent.Patches;

internal static partial class PrismProcPatch
{
    private static readonly ConditionalWeakTable<Shiv, FanOfKnivesPower> Fans = new();
    private static readonly ConditionalWeakTable<WellLaidPlansPower, HashSet<CardModel>> Keeps = new();

    internal static bool IsWatching(PowerModel? source)
    {
        try
        {
            return Enabled && source?.Owner?.CombatState is { } combat
                   && (source is PoisonPower ? source.Owner.IsEnemy : IsLocal(source, combat));
        }
        catch (Exception ex) { Report(ex); return false; }
    }

    // PowerCmd creates a new context here. Require an actual delta from the original
    // invocation. Wraith Form is a penalty. Its separate Intangible buff is below.
    private static void ObserveTurnPower(ICombatState combat, PowerModel power, decimal amount, Creature? applier)
    {
        if (LivingEffectScope.Current is not { Fired: false } stamp || stamp.Source is not { } source
            || !ReferenceEquals(applier, source.Owner) || !IsLocal(source, combat)) return;
        // Observe the first positive enemy delta within this draw or unblocked hit.
        // Multiple targets from a single wave must not restart the crest.
        if (source is CorrosiveWavePower or ConcoctPower && power is PoisonPower
            && power.Owner?.IsEnemy == true && amount >= 1 && power.Amount > 0)
        {
            stamp.Fired = true;
            Notify(source, source is CorrosiveWavePower ? "draw_poison_added" : "ally_poison_added", delta: amount);
        }
        else if (source is NoxiousFumesPower && power is PoisonPower && amount >= 1 && power.Amount > 0
            && power.Owner?.IsEnemy == true)
        {
            stamp.Fired = true;
            Notify(source, "fumes_poison_added", delta: amount);
        }
        else if (source is WraithFormPower && power is DexterityPower && amount <= -1
                 && ReferenceEquals(power.Owner, applier))
        {
            stamp.Fired = true;
            Notify(source, "dexterity_cost", delta: amount);
        }
        else if (source is PrepTimePower && power is VigorPower && amount >= 1 && power.Amount > 0
                 && ReferenceEquals(power.Owner, applier))
        {
            stamp.Fired = true;
            Notify(source, "vigor_granted", delta: amount);
        }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterModifyingBlockAmount))]
    [HarmonyPrefix]
    private static void OnBlockModifier(ICombatState combatState, decimal modifiedBlock,
        CardModel? cardSource, IEnumerable<AbstractModel>? modifiers)
    {
        try
        {
            if (!Enabled || modifiedBlock <= 0 || modifiers is not IReadOnlyList<AbstractModel> list) return;
            for (int i = 0; i < list.Count; i++)
                if (list[i] is PowerModel power && power is DexterityPower or FastenPower &&
                    IsLocal(power, combatState))
                {
                    Notify(power, "positive_block_modifier", cardSource?.Id?.Entry, power.Amount);
                }
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterBlockGained))]
    [HarmonyPrefix]
    private static void OnGainedBlock(ICombatState combatState, Creature? creature, decimal amount,
        ValueProp props, CardModel? cardSource)
    {
        try
        {
            if (!Enabled || amount <= 0 || cardSource != null || props != ValueProp.Unpowered
                || LivingEffectScope.Current is not { Fired: false } stamp
                || stamp.Source is not { } p || !IsLocal(p, combatState)) return;
            if (p is BeaconOfHopePower)
            {
                if (amount < 1 || creature?.Player == null || ReferenceEquals(creature, p.Owner)
                    || creature.Side != p.Owner.Side || !ReferenceEquals(creature.CombatState, combatState)) return;
                stamp.Fired = true;
                Notify(p, "teammate_block_gained", delta: (int)amount);
                return;
            }
            if (p is not (AfterimagePower or SneakyPower or PlatingPower)
                || !ReferenceEquals(creature, p.Owner)) return;
            stamp.Fired = true;
            Notify(p, "actual_block_gained", delta: amount);
        }
        catch (Exception ex) { Report(ex); }
    }

    // Draw-count participation is the effect of Tools of the Trade. No claim is
    // made about how many cards can fit in the hand or which cards will be discarded.
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterModifyingHandDraw))]
    [HarmonyPrefix]
    private static void OnDrawCount(ICombatState combatState, IEnumerable<AbstractModel>? modifiers)
    {
        try
        {
            if (!Enabled || modifiers is not IReadOnlyList<AbstractModel> list) return;
            for (int i = 0; i < list.Count; i++)
                if (list[i] is ToolsOfTheTradePower power && IsLocal(power, combatState))
                {
                    Notify(power, "hand_draw_modifier", delta: power.Amount);
                    return;
                }
        }
        catch (Exception ex) { Report(ex); }
    }

    // The native method is synchronous and returns Task.CompletedTask. Observe a
    // real transition to Sly; do not announce an existing keyword again.
    [HarmonyPatch(typeof(MasterPlannerPower), nameof(MasterPlannerPower.AfterCardPlayed))]
    [HarmonyPrefix]
    private static void BeforeKeyword(MasterPlannerPower __instance, CardPlay? cardPlay, out bool __state)
    {
        __state = false;
        try
        {
            __state = IsWatching(__instance) && cardPlay?.Card is { Type: CardType.Skill } card
                      && ReferenceEquals(card.Owner, __instance.Owner.Player)
                      && !card.Keywords.Contains(CardKeyword.Sly);
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(MasterPlannerPower), nameof(MasterPlannerPower.AfterCardPlayed))]
    [HarmonyPostfix]
    private static void AfterKeyword(MasterPlannerPower __instance, CardPlay? cardPlay, bool __state, Task? __result)
    {
        try
        {
            if (__state && __result?.IsCompletedSuccessfully == true && IsWatching(__instance)
                && cardPlay?.Card is { } card && card.Keywords.Contains(CardKeyword.Sly))
                Notify(__instance, "new_sly_keyword", card.Id?.Entry);
        }
        catch (Exception ex) { Report(ex); }
    }

    // Only the actual blocker queried by Hook.ShouldFlush participates. Verify a
    // card which otherwise lacked Retain survived that exact flush, including when
    // other powers might prevent the same flush.
    [HarmonyPatch(typeof(WellLaidPlansPower), nameof(WellLaidPlansPower.ShouldFlush))]
    [HarmonyPostfix]
    private static void RememberKeep(WellLaidPlansPower __instance, Player? player, bool __result)
    {
        try
        {
            if (__result || player == null || !ReferenceEquals(player, __instance.Owner.Player)) return;
            Keeps.Remove(__instance);
            if (!IsWatching(__instance)) return;
            var cards = new HashSet<CardModel>(ReferenceEqualityComparer.Instance);
            foreach (var card in PileType.Hand.GetPile(player).Cards)
                if (!card.ShouldRetainThisTurn) cards.Add(card);
            if (cards.Count != 0) Keeps.Add(__instance, cards);
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterFlush))]
    [HarmonyPrefix]
    private static void ConfirmKeep(ICombatState combatState, Player? player, IReadOnlyCollection<CardModel>? retainedCards)
    {
        try
        {
            if (player?.Creature?.GetPower<WellLaidPlansPower>() is not { } plans
                || !Keeps.TryGetValue(plans, out var eligible)) return;
            Keeps.Remove(plans);
            if (!Enabled || retainedCards == null || !IsLocal(plans, combatState)) return;
            int count = 0;
            foreach (var card in retainedCards)
                if (eligible.Contains(card) && card.Pile?.Type == PileType.Hand) ++count;
            if (count > 0) Notify(plans, "retained_cards", delta: count);
        }
        catch (Exception ex) { Report(ex); }
    }

    // Intangible alone calls Flash only after a cap was actually used. Both its
    // normal damage cap and post-redirection HP cap can participate without a card.
    [HarmonyPatch(typeof(PowerModel), "Flash")]
    [HarmonyPrefix]
    private static void OnProtection(PowerModel __instance)
    {
        try
        {
            if (__instance is IntangiblePower && IsWatching(__instance))
                Notify(__instance, "actual_damage_cap");
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(Shiv), "OnPlay")]
    [HarmonyPrefix]
    private static void BeforeShiv(Shiv __instance)
    {
        try
        {
            Fans.Remove(__instance);
            if (Enabled && __instance.Owner?.Creature?.GetPower<FanOfKnivesPower>() is { } fan
                && IsWatching(fan) && __instance.TargetType == TargetType.AllEnemies) Fans.Add(__instance, fan);
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterDamageGiven))]
    [HarmonyPrefix]
    private static void OnResult(PlayerChoiceContext? choiceContext, ICombatState combatState, Creature? dealer,
        DamageResult? results, ValueProp props, Creature? target, CardModel? cardSource)
    {
        try
        {
            if (!Enabled || results == null || target?.IsEnemy != true) return;
            if (cardSource is Shiv shiv && Fans.TryGetValue(shiv, out var fan)
                && ReferenceEquals(dealer, fan.Owner) && IsLocal(fan, combatState))
            {
                Fans.Remove(shiv);
                Notify(fan, "all_enemy_shiv", shiv.Id?.Entry);
            }
            if (cardSource != null || results.TotalDamage <= 0) return;
            if (dealer == null)
            {
                if (props == (ValueProp.Unpowered | ValueProp.Unblockable)) OnPoisonDamage(combatState, target);
                return;
            }
            if (choiceContext?.LastInvolvedModel is not PowerModel power
                || power is not (ThornsPower or SerpentFormPower or SpeedsterPower or PanachePower or RollingBoulderPower)
                || !ReferenceEquals(power.Owner, dealer) || !IsLocal(power, combatState)) return;
            if (power is SpeedsterPower or PanachePower)
            {
                // One pulse for the draw, even when one area attack hit several enemies.
                if (LivingEffectScope.Current is not { Fired: false } scope || !ReferenceEquals(scope.Source, power)) return;
                scope.Fired = true;
            }
            if (power is RollingBoulderPower boulder && !FirstBoulderHit(boulder, choiceContext)) return;
            Notify(power, "resolved_power_damage", delta: results.TotalDamage);
        }
        catch (Exception ex) { Report(ex); }
    }

    private static void OnPoisonDamage(ICombatState combat, Creature target)
    {
        if (LivingEffectScope.Current is not { Fired: false } stamp
            || stamp.Source is not PoisonPower poison || !ReferenceEquals(poison.Owner, target)
            || ++stamp.Hits < 2) return;
        // Multiple allies can contribute Accelerant. Never attribute an ambiguous
        // extra tick to this client. One confirmed contribution per enemy sequence.
        stamp.Fired = true;
        AccelerantPower? local = null;
        foreach (var opponent in combat.GetOpponentsOf(target))
        {
            if (!opponent.IsAlive || opponent.GetPower<AccelerantPower>() is not { Amount: > 0 } p) continue;
            if (!IsLocal(p, combat) || local != null) return;
            local = p;
        }
        if (local != null) Notify(local, "extra_poison_tick");
    }
}
