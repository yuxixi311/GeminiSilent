using System;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands.Builders;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Vfx;

namespace GeminiSilent.Patches;

// Dagger Spray creates the attacker flurry BEFORE calling TriggerAnim.
// Keep the native factory and its lifetime. Hide just this instance, before
// drawing, once the same attack has actually started a custom rain.
[HarmonyPatch]
internal static class DaggerFlurryPatch
{
    private const string Key = "dagger_spray";
    private sealed record Scope(Creature Owner, Node Director, long Serial)
    {
        public NDaggerSprayFlurryVfx? Layer;
        public int Beat;
        public ulong Frame;
    }

    private static readonly AsyncLocal<Scope?> Current = new();
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_FLURRY_TRACE") == "1";

    private static void Note(string reason, int beat = -1)
    {
        if (Trace) GD.Print($"GS_FLURRY result={reason} beat={beat}");
    }

    private static bool Enabled() =>
        GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton &&
        GeminiSilentConfig.EnableCardDirector && GeminiSilentConfig.EnableExtendedCombatVfx &&
        GeminiSilentConfig.EffectQuality is QualityPreset.Medium or QualityPreset.High;

    private static bool Live(Node? node) => node != null && GodotObject.IsInstanceValid(node)
        && node.IsInsideTree() && !node.IsQueuedForDeletion();

    [HarmonyPrefix, HarmonyPatch(typeof(AttackCommand), nameof(AttackCommand.Execute))]
    private static void Begin(AttackCommand __instance, out Scope? __state)
    {
        __state = Current.Value;
        if (__state != null) Current.Value = null; // isolate nested attacks
        try
        {
            if (__instance.CardPlay is not { Card: DaggerSpray } play) return;
            if (!Enabled()) { Note("native_settings"); return; }
            var owner = play.Player.Creature;
            if (!CreatureVisualsPatch.IsLocalSilentOwner(play.Player) ||
                !ReferenceEquals(__instance.ModelSource, play.Card) || !ReferenceEquals(__instance.Attacker, owner) ||
                CreatureVisualsPatch.TryFindLocalSilentDirector(owner) is not { } director ||
                !Live(director) || !director.HasMethod("sky_serial"))
            {
                Note("native_scope");
                return;
            }

            long serial = director.Call("sky_serial", Key).AsInt64();
            if (serial <= 0) { Note("native_route"); return; }
            Current.Value = new Scope(owner, director, serial);
        }
        catch (Exception) { Note("native_scope"); }
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(AttackCommand), nameof(AttackCommand.Execute))]
    private static void End(Scope? __state)
    {
        if (!ReferenceEquals(Current.Value, __state)) Current.Value = __state;
    }

    private static int? ReadBeat(Node director, long serial)
    {
        // sky_serial checks the current card, live route, tier and target list.
        if (!Live(director) || director.Call("sky_serial", Key).AsInt64() != serial ||
            director.Get("_stage_vfx").AsGodotObject() is not Node stage || !Live(stage) ||
            stage.Get("_front_canvas").AsGodotObject() is not CanvasItem canvas ||
            !Live(canvas) || !canvas.IsVisibleInTree()) return null;
        using var beat = stage.Get("_sky_beat");
        return beat.VariantType == Variant.Type.Int ? beat.AsInt32() : null;
    }

    [HarmonyPostfix]
    [HarmonyPatch(typeof(NDaggerSprayFlurryVfx), nameof(NDaggerSprayFlurryVfx.Create),
        typeof(Creature), typeof(Color), typeof(bool))]
    private static void Capture(Creature creature, NDaggerSprayFlurryVfx? __result)
    {
        if (Current.Value is not { } scope || !ReferenceEquals(scope.Owner, creature)) return;
        scope.Layer = null;
        try
        {
            if (__result == null || !GodotObject.IsInstanceValid(__result) || __result.IsInsideTree() ||
                !__result.Visible || ReadBeat(scope.Director, scope.Serial) is not int previous)
            {
                Note("native_capture");
                return;
            }
            scope.Beat = previous + 1;
            scope.Frame = Engine.GetProcessFrames();
            scope.Layer = __result;
            Note("armed", scope.Beat);
        }
        catch (Exception) { Note("native_capture"); }
    }

    [HarmonyPostfix, HarmonyPriority(Priority.Last)]
    [HarmonyPatch(typeof(NCreature), nameof(NCreature.SetAnimationTrigger))]
    private static void Confirm(NCreature __instance, string trigger, bool __runOriginal)
    {
        if (trigger != "Attack" || Current.Value is not { Layer: { } layer } scope) return;
        scope.Layer = null;
        try
        {
            if (__runOriginal || !Enabled() || scope.Frame != Engine.GetProcessFrames() ||
                !Live(__instance) || !ReferenceEquals(scope.Owner, __instance.Entity) ||
                !CreatureVisualsPatch.IsLocalSilentOwner(scope.Owner.Player) ||
                !ReferenceEquals(scope.Director, CreatureVisualsPatch.TryFindDirector(__instance)) ||
                ReadBeat(scope.Director, scope.Serial) != scope.Beat ||
                !Live(layer) || layer.GetParent() != scope.Owner.GetVfxContainer() || !layer.Visible)
            {
                Note("native_trigger", scope.Beat);
                return;
            }

            layer.Visible = false;
            Note("hidden", scope.Beat);
        }
        catch (Exception) { Note("native_guard", scope.Beat); }
    }
}
