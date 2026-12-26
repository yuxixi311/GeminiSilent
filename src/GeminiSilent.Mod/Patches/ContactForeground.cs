using System;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.ValueProps;

namespace GeminiSilent.Patches;

// Presentation only. Scope the two native factories to the exact invocation.
// Never change the task, original VFX lifetime, attack or power application.
[HarmonyPatch]
internal static class ContactForeground
{
    private sealed record Stamp(CardPlay Play, Node Stage, long Serial)
    {
        internal bool Used;
    }

    private static readonly AsyncLocal<Stamp?> Gas = new();
    private static readonly AsyncLocal<Stamp?> Knife = new();

    private static Node? GetStage(Creature? actor)
    {
        if (actor == null || !CastReadability.HasArt(actor) ||
            CreatureVisualsPatch.TryFindLocalSilentDirector(actor) is not { } director ||
            director.Get("_stage_vfx").AsGodotObject() is not Node stage ||
            !CastReadability.Live(stage) ||
            stage.Get("_front_canvas").AsGodotObject() is not CanvasItem canvas ||
            !CastReadability.Live(canvas) || !canvas.IsVisibleInTree()) return null;
        return stage;
    }

    private static bool Ready(Stamp s, bool gas)
    {
        var stage = GetStage(s.Play.Player.Creature);
        if (stage == null || s.Used || !ReferenceEquals(stage, s.Stage) ||
            stage.Get("_sky_serial").AsInt64() != s.Serial) return false;
        return gas
            ? stage.HasMethod("is_apothecary") && stage.Call("is_apothecary", "bubble_bubble").AsBool()
            : stage.HasMethod("has_target_arc") && stage.Call("has_target_arc", "dagger_throw").AsBool();
    }

    [HarmonyPrefix, HarmonyPatch(typeof(BubbleBubble), "OnPlay")]
    private static void BeginGas(BubbleBubble __instance, CardPlay cardPlay, out Stamp? __state)
    {
        __state = Gas.Value;
        Gas.Value = null;
        try
        {
            if (!ReferenceEquals(cardPlay.Card, __instance) || !ReferenceEquals(cardPlay.Player, __instance.Owner)
                || cardPlay.Target?.IsEnemy != true || GetStage(cardPlay.Player.Creature) is not { } stage) return;
            Gas.Value = new(cardPlay, stage, stage.Get("_sky_serial").AsInt64());
        }
        catch (Exception) { }
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(BubbleBubble), "OnPlay")]
    private static void EndGas(Stamp? __state) => Gas.Value = __state;

    // Before Restart, just the local pre-application puff. The existing
    // ApothecaryCue remains the sole signal for a committed amount increase.
    [HarmonyPrefix, HarmonyPatch(typeof(NGaseousImpactVfx), nameof(NGaseousImpactVfx._Ready))]
    private static void Puff(NGaseousImpactVfx __instance)
    {
        try
        {
            if (Gas.Value is not { } s || s.Used || s.Play.Target is not { } target ||
                NCombatRoom.Instance is not { } room || __instance.GetParent() != room.CombatVfxContainer ||
                room.GetCreatureNode(target) is not { } enemy ||
                !__instance.Position.IsEqualApprox(enemy.VfxSpawnPosition) ||
                !__instance.Modulate.IsEqualApprox(new Color("83eb85")) || !Ready(s,true)) return;
            s.Used = true;
            CastReadability.YieldForeground(__instance, "bubble_bubble");
        }
        catch (Exception) { }
    }

    [HarmonyPrefix, HarmonyPatch(typeof(AttackCommand), nameof(AttackCommand.Execute))]
    private static void BeginThrow(AttackCommand __instance, out Stamp? __state)
    {
        __state = Knife.Value;
        if (__state != null) Knife.Value = null;
        try
        {
            if (__instance.CardPlay is not { Card: DaggerThrow, Target: { } target } play ||
                !ReferenceEquals(__instance.ModelSource, play.Card) || !ReferenceEquals(CombatApi.SingleTarget(__instance), target) ||
                !ReferenceEquals(__instance.Attacker, play.Player.Creature) ||
                GetStage(play.Player.Creature) is not { } stage) return;
            Knife.Value = new(play, stage, stage.Get("_sky_serial").AsInt64());
        }
        catch (Exception) { }
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(AttackCommand), nameof(AttackCommand.Execute))]
    private static void EndThrow(Stamp? __state)
    {
        if (!ReferenceEquals(Knife.Value, __state)) Knife.Value = __state;
    }

    [HarmonyPostfix, HarmonyPatch(typeof(NDaggerSprayFlurryVfx), nameof(NDaggerSprayFlurryVfx.Create),
        typeof(Creature), typeof(Color), typeof(bool))]
    private static void ThrowFan(Creature creature, NDaggerSprayFlurryVfx? __result, bool __runOriginal)
    {
        try
        {
            if (!__runOriginal || Knife.Value is not { } s || !ReferenceEquals(s.Play.Player.Creature, creature) ||
                __result == null || !GodotObject.IsInstanceValid(__result) || __result.IsInsideTree() || !Ready(s,false)) return;
            s.Used = true;
            CastReadability.YieldForeground(__result, "dagger_throw");
        }
        catch (Exception) { }
    }

    // A preview, the caster's own attack, poison, redirection or a foreign
    // player's Flanking must never close the local pair.
    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterDamageGiven))]
    private static void AllyStrike(ICombatState combatState, Creature? dealer, Creature? target,
        DamageResult? results, ValueProp props)
    {
        if (dealer?.Player == null || target?.IsEnemy != true || results == null) return;
        try
        {
            if (!ReferenceEquals(target, results.Receiver) || !ReferenceEquals(target, CombatApi.OriginalTarget(results)) ||
                !ReferenceEquals(target.CombatState, combatState) || !ReferenceEquals(dealer.CombatState, combatState) ||
                !props.IsPoweredAttack() || NCombatRoom.Instance is not { } room) return;
            foreach (var power in target.Powers)
            {
                if (power is not FlankingPower { Amount: > 1, Applier: { } actor } || actor.Player == null ||
                    ReferenceEquals(actor.Player, dealer.Player) || !ReferenceEquals(actor.CombatState, combatState) ||
                    GetStage(actor) is not { } stage || !stage.HasMethod("flank_closed") ||
                    room.GetCreatureNode(target) is not { } enemy || room.GetCreatureNode(dealer) is not { } ally) continue;
                stage.Call("flank_closed", enemy.VfxSpawnPosition, ally.VfxSpawnPosition);
                break;
            }
        }
        catch (Exception) { }
    }
}
