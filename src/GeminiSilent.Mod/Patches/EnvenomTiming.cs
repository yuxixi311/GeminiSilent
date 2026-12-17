using System;
using System.Linq;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Combat.History;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;

namespace GeminiSilent.Patches;

internal static partial class PrismProcPatch
{
    // Apply<T> creates a unique mutable model for a first application. Stacks use
    // ModifyAmount and are already timely. Never infer a proc from a prediction.
    private sealed record FirstDose(PlayerChoiceContext Context, PowerModel Source, Creature Target,
        LivingEffectScope.Stamp? Wave)
    {
        public decimal Sent;
    }

    private static readonly ConditionalWeakTable<PoisonPower, FirstDose> FirstDoses = new();

    [HarmonyPatch(typeof(PowerCmd), nameof(PowerCmd.Apply),
        new[] { typeof(PlayerChoiceContext), typeof(PowerModel), typeof(Creature),
                typeof(decimal), typeof(Creature), typeof(CardModel), typeof(bool) })]
    [HarmonyPrefix]
    private static void RememberFirstDose(PlayerChoiceContext? choiceContext, PowerModel power,
        Creature target, decimal amount, Creature? applier, CardModel? cardSource)
    {
        try
        {
            if (power is not PoisonPower poison || !Enabled || amount < 1 || cardSource != null
                || choiceContext == null || target?.IsEnemy != true || applier == null) return;
            PowerModel source;
            LivingEffectScope.Stamp? wave = null;
            if (choiceContext.LastInvolvedModel is EnvenomPower envenom) source = envenom;
            else if (LivingEffectScope.Current is { Fired: false } scope && scope.Source is CorrosiveWavePower corrosion)
            {
                source = corrosion;
                wave = scope;
            }
            else return;
            if (!ReferenceEquals(source.Owner, applier) || !IsLocal(source, target.CombatState)
                || target.GetPower<PoisonPower>() != null) return;
            FirstDoses.TryAdd(poison, new FirstDose(choiceContext, source, target, wave));
        }
        catch (Exception ex) { Report(ex); }
    }

    // First application has already called ApplyInternal when this event commits.
    // PowerCmd waits before AfterPowerAmountChanged only on that first application.
    [HarmonyPatch(typeof(CombatHistory), nameof(CombatHistory.PowerReceived))]
    [HarmonyPostfix]
    private static void FirstDoseCommitted(ICombatState combatState, PowerModel power,
        decimal amount, Creature? applier)
    {
        try
        {
            if (power is not PoisonPower poison || !FirstDoses.TryGetValue(poison, out var mark)
                || mark.Sent != 0 || !Enabled || amount < 1 || poison.Amount != (int)amount
                || !mark.Source.Owner.Powers.Any(p => ReferenceEquals(p, mark.Source))
                || !ReferenceEquals(mark.Source.Owner, applier) || !IsLocal(mark.Source, combatState)
                || !ReferenceEquals(mark.Target.CombatState, combatState) || !mark.Target.IsEnemy
                || !ReferenceEquals(poison.Owner, mark.Target)
                || !ReferenceEquals(mark.Target.GetPower<PoisonPower>(), poison)) return;
            if (mark.Wave is { } wave)
            {
                FirstDoses.Remove(poison);
                if (ReferenceEquals(LivingEffectScope.Current, wave) && !wave.Fired
                    && wave.Source is CorrosiveWavePower && ReferenceEquals(wave.Source, mark.Source))
                    ObserveTurnPower(combatState, power, amount, applier);
                return;
            }
            if (mark.Source is not EnvenomPower || !ReferenceEquals(mark.Context.LastInvolvedModel, mark.Source)) return;
            if (!Notify(mark.Source, "enemy_poison_added", delta: amount)) return;
            mark.Sent = amount;
        }
        catch (Exception ex) { Report(ex); }
    }

    private static bool AlreadySent(PoisonPower poison, PlayerChoiceContext context, EnvenomPower source, decimal amount)
    {
        if (!FirstDoses.TryGetValue(poison, out var mark) || !ReferenceEquals(mark.Context, context)
            || !ReferenceEquals(mark.Source, source) || !ReferenceEquals(mark.Target, poison.Owner)) return false;
        FirstDoses.Remove(poison);
        return mark.Sent == amount;
    }
}
