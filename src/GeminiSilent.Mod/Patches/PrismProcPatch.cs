using System;
using System.Collections.Generic;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;

namespace GeminiSilent.Patches;

/// <summary>
/// Observe committed mechanics separately from playing a card or acquiring a power.
/// No gameplay writes, replacement tasks, waits, or calls to PowerModel.Flash().
/// </summary>
[HarmonyPatch]
internal static partial class PrismProcPatch
{
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_PRISM_TRACE") == "1";
    private static readonly ConditionalWeakTable<InfiniteBladesPower, WeakReference<PlayerChoiceContext>> Draws = new();

    private static bool Enabled => GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton
                                   && GeminiSilentConfig.EnablePersistentStatusAuras;

    private static bool IsLocal(PowerModel power, ICombatState? combat)
    {
        var owner = power.Owner;
        return combat != null && owner != null && ReferenceEquals(owner.CombatState, combat)
               && power.Amount > 0 && LocalContext.IsMe(owner)
               && CreatureVisualsPatch.IsEligibleLocalSilent(owner);
    }

    private static bool Notify(PowerModel power, string reason, string? card = null, decimal delta = 0)
    {
        var id = power.Id?.Entry;
        if (string.IsNullOrWhiteSpace(id)) return false;
        var director = CreatureVisualsPatch.TryFindLocalSilentDirector(power.Owner);
        bool ready = director != null && GodotObject.IsInstanceValid(director)
                     && !director.IsQueuedForDeletion() && director.HasMethod("notify_power_flash");
        if (Trace)
            GD.Print($"[PrismProc] ms={Time.GetTicksMsec()} id={id} amount={power.Amount} via={reason} " +
                     $"card={card ?? "-"} delta={delta} ready={ready}");
        if (ready) director!.Call("notify_power_flash", id);
        return ready;
    }

    private static void Report(Exception ex)
    {
        if (Trace) GD.Print($"[PrismProc] skipped {ex.GetType().Name}: {ex.Message}");
    }

    // Only CreatureCmd.Damage calls this hook. Previews also call ModifyDamage, but
    // never arrive here. A multiplier can contribute even when block absorbs damage.
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterModifyingDamageAmount))]
    [HarmonyPrefix]
    private static void OnDamage(ICombatState? combatState, CardModel? cardSource,
        IEnumerable<AbstractModel>? modifiers)
    {
        try
        {
            // The game supplies a materialized list. Don't consume deferred iterators.
            if (!Enabled || cardSource == null || modifiers is not IReadOnlyList<AbstractModel> list) return;
            int seen = 0;
            for (int i = 0; i < list.Count; ++i)
            {
                if (list[i] is not PowerModel power) continue;
                int flag = power switch
                {
                    TrackingPower => 1,
                    AccuracyPower => 2,
                    PhantomBladesPower => 4,
                    StrengthPower => 8,
                    VigorPower => 16,
                    _ => 0
                };
                if (flag == 0 || (seen & flag) != 0 || !IsLocal(power, combatState)) continue;
                seen |= flag;
                Notify(power, "damage_modifier", cardSource.Id?.Entry);
            }
        }
        catch (Exception ex) { Report(ex); }
    }

    // AfterDamageGiven pushes the responsible model around its awaited callback.
    // Envenom passes this context through PowerCmd.Apply with a null source card.
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterPowerAmountChanged))]
    [HarmonyPrefix]
    private static void OnPoison(ICombatState combatState, PlayerChoiceContext? choiceContext,
        PowerModel? power, decimal amount, Creature? applier, CardModel? cardSource)
    {
        try
        {
            if (!Enabled || power == null || cardSource != null) return;
            ObserveTurnPower(combatState, power, amount, applier);
            if (power is not PoisonPower || amount < 1
                || choiceContext?.LastInvolvedModel is not EnvenomPower envenom
                || !ReferenceEquals(applier, envenom.Owner) || !IsLocal(envenom, combatState)
                || power.Amount <= 0 || power.Owner?.IsEnemy != true) return;
            if (!AlreadySent((PoisonPower)power, choiceContext, envenom, amount))
                Notify(envenom, "enemy_poison_added", delta: amount);
        }
        catch (Exception ex) { Report(ex); }
    }

    // The generated-card hook has no context parameter. Keep a weak link for the
    // current draw, and require the same model to still be executing at delivery.
    [HarmonyPatch(typeof(InfiniteBladesPower), nameof(InfiniteBladesPower.BeforeHandDraw))]
    [HarmonyPrefix]
    private static void OnBladesDraw(InfiniteBladesPower __instance, Player? player,
        PlayerChoiceContext? choiceContext, ICombatState combatState)
    {
        try
        {
            if (player == null || !ReferenceEquals(player, __instance.Owner.Player)) return;
            Draws.Remove(__instance);
            if (!Enabled || choiceContext == null || !ReferenceEquals(choiceContext.LastInvolvedModel, __instance)
                || !IsLocal(__instance, combatState)) return;
            Draws.Add(__instance, new WeakReference<PlayerChoiceContext>(choiceContext));
        }
        catch (Exception ex) { Report(ex); }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterCardGeneratedForCombat))]
    [HarmonyPrefix]
    private static void OnShiv(ICombatState combatState, CardModel? card, Player? creator)
    {
        try
        {
            if (!Enabled || card is not Shiv || creator == null || !ReferenceEquals(creator, card.Owner)
                || card.Pile?.Type != PileType.Hand
                || creator.Creature?.GetPower<InfiniteBladesPower>() is not { } blades
                || !Draws.TryGetValue(blades, out var pending) || !pending.TryGetTarget(out var context)
                || !ReferenceEquals(context.LastInvolvedModel, blades) || !IsLocal(blades, combatState)) return;
            Draws.Remove(blades); // A stack of N shivs has one visual beat.
            Notify(blades, "first_shiv_in_hand", card.Id?.Entry);
        }
        catch (Exception ex) { Report(ex); }
    }
}
