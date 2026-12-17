using System;
using System.Collections.Generic;
using System.Reflection;
using System.Threading;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;

namespace GeminiSilent.Patches;

/// <summary>
/// A few STS2 commands omit the responsible model or create a fresh choice context.
/// Stamp only the relevant async invocation. The original continuation inherits the
/// stamp through ExecutionContext. The synchronous caller gets its previous stamp
/// back as soon as the method returns its Task, even when the invocation fails.
/// No Task wrapping, waiting, polling, action injection or lifetime extension of powers.
/// </summary>
[HarmonyPatch]
internal static class LivingEffectScope
{
    internal sealed class Stamp(PowerModel owner, bool hudOnly = false)
    {
        private readonly WeakReference<PowerModel> _power = new(owner);
        internal PowerModel? Source => _power.TryGetTarget(out var p) ? p : null;
        internal readonly bool HudOnly = hudOnly;
        internal int Hits;
        internal bool Fired;
    }

    private static readonly AsyncLocal<Stamp?> Ambient = new();
    // A nonlocal cloud needs the exact invocation for HUD placement only.
    // Never publish it to the local benefit, animation, badge or tide paths.
    internal static Stamp? Current => Ambient.Value is { HudOnly: false } local ? local : null;
    internal static PowerModel? CloudOwner => Ambient.Value is { Fired: false } scope ? scope.Source : null;

    [HarmonyTargetMethods]
    private static IEnumerable<MethodBase> Targets()
    {
        yield return AccessTools.DeclaredMethod(typeof(AfterimagePower), nameof(AfterimagePower.AfterCardPlayed));
        yield return AccessTools.DeclaredMethod(typeof(SneakyPower), nameof(SneakyPower.AfterCardPlayed));
        yield return AccessTools.DeclaredMethod(typeof(SpeedsterPower), nameof(SpeedsterPower.AfterCardDrawn));
        yield return AccessTools.DeclaredMethod(typeof(CorrosiveWavePower), nameof(CorrosiveWavePower.AfterCardDrawn));
        yield return AccessTools.DeclaredMethod(typeof(ConcoctPower), nameof(ConcoctPower.AfterDamageGiven));
        yield return AccessTools.DeclaredMethod(typeof(NoxiousFumesPower), nameof(NoxiousFumesPower.AfterSideTurnStart));
        yield return AccessTools.DeclaredMethod(typeof(WraithFormPower), nameof(WraithFormPower.AfterSideTurnStart));
        yield return AccessTools.DeclaredMethod(typeof(PoisonPower), nameof(PoisonPower.Trigger));
        yield return AccessTools.DeclaredMethod(typeof(AutomationPower), nameof(AutomationPower.AfterCardDrawn));
        yield return AccessTools.DeclaredMethod(typeof(BeaconOfHopePower), nameof(BeaconOfHopePower.AfterBlockGained));
        yield return AccessTools.DeclaredMethod(typeof(CalamityPower), nameof(CalamityPower.AfterCardPlayed));
        yield return AccessTools.DeclaredMethod(typeof(EntropyPower), nameof(EntropyPower.AfterPlayerTurnStart));
        yield return AccessTools.DeclaredMethod(typeof(PlatingPower), nameof(PlatingPower.BeforeSideTurnEndEarly));
        yield return AccessTools.DeclaredMethod(typeof(MayhemPower), nameof(MayhemPower.AfterAutoPrePlayPhaseEntered));
        yield return AccessTools.DeclaredMethod(typeof(PanachePower), nameof(PanachePower.AfterCardPlayed));
        yield return AccessTools.DeclaredMethod(typeof(PrepTimePower), nameof(PrepTimePower.AfterSideTurnStart));
        yield return AccessTools.DeclaredMethod(typeof(StratagemPower), nameof(StratagemPower.AfterShuffle));
    }

    [HarmonyPrefix]
    private static void Enter(PowerModel __instance, out Stamp? __state)
    {
        __state = Ambient.Value;
        Ambient.Value = PrismProcPatch.IsWatching(__instance) ? new Stamp(__instance)
            : __instance is CorrosiveWavePower or NoxiousFumesPower ? new Stamp(__instance, true) : null;
    }

    [HarmonyFinalizer]
    private static void Restore(Stamp? __state) => Ambient.Value = __state;
}
