using System;
using System.Collections.Generic;
using System.Reflection;
using OpCodes = System.Reflection.Emit.OpCodes;
using System.Runtime.CompilerServices;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;

namespace GeminiSilent.Patches;

// Follow the actual Apply/ModifyAmount call across awaits. Any nested
// application masks its caller, even if both powers have the same ID.
[HarmonyPatch]
internal static class BulletTimeSource
{
    internal sealed record Stamp(NoDrawPower Power, Creature Owner, long Serial);
    private static readonly AsyncLocal<Stamp?> Active = new();
    internal static Stamp? Current => Active.Value;

    [HarmonyTargetMethods]
    private static IEnumerable<MethodBase> Targets()
    {
        yield return AccessTools.DeclaredMethod(typeof(PowerCmd), nameof(PowerCmd.Apply),
            new[] { typeof(PlayerChoiceContext), typeof(PowerModel), typeof(Creature), typeof(decimal),
                    typeof(Creature), typeof(CardModel), typeof(bool) });
        yield return AccessTools.DeclaredMethod(typeof(PowerCmd), nameof(PowerCmd.ModifyAmount),
            new[] { typeof(PlayerChoiceContext), typeof(PowerModel), typeof(decimal),
                    typeof(Creature), typeof(CardModel), typeof(bool) });
    }

    internal static long Serial(Creature who)
    {
        if (!CastReadability.HasArt(who) || CreatureVisualsPatch.TryFindLocalSilentDirector(who) is not { } d ||
            !d.HasMethod("ink_serial")) return 0;
        return d.Call("ink_serial", "bullet_time").AsInt64();
    }

    [HarmonyPrefix]
    private static void Begin(PowerModel power, Creature? applier, CardModel? cardSource,
        bool silent, out Stamp? __state)
    {
        __state = Active.Value;
        if (__state != null) Active.Value = null;
        try
        {
            if (silent || power is not NoDrawPower denied || cardSource is not BulletTime card ||
                applier is not { IsAlive: true } actor || !ReferenceEquals(card.Owner, actor.Player) ||
                !ReferenceEquals(card.Owner?.Creature, actor)) return;
            long serial = Serial(actor);
            if (serial > 0) Active.Value = new(denied, actor, serial);
        }
        catch (Exception) { /* Missing or incompatible director leaves the native presentation. */ }
    }

    [HarmonyFinalizer]
    private static void End(Stamp? __state)
    {
        if (!ReferenceEquals(Active.Value, __state)) Active.Value = __state;
    }
}

[HarmonyPatch]
internal static class BulletTimeBadge
{
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_READABILITY_TRACE") == "1";
    // NCreature queues AddChild via CallDeferred. Only the exact object returned
    // by the factory can claim its stamp later. No global "next effect" latch.
    private static readonly ConditionalWeakTable<NPowerAppliedVfx, BulletTimeSource.Stamp> Tags = new();

    // Observe only the badge created by this creature's presentation call.
    // Repatching Create itself can invalidate a third-party closed generic prefix.
    [HarmonyTranspiler]
    [HarmonyPatch(typeof(NCreature), "OnPowerIncreased", typeof(PowerModel), typeof(int), typeof(bool))]
    private static IEnumerable<CodeInstruction> ObserveBadge(IEnumerable<CodeInstruction> instructions)
    {
        var code = new List<CodeInstruction>(instructions);
        var create = AccessTools.DeclaredMethod(typeof(NPowerAppliedVfx), nameof(NPowerAppliedVfx.Create),
            new[] { typeof(PowerModel), typeof(int), typeof(bool) });
        if (create == null || create.ReturnType != typeof(NPowerAppliedVfx) || !create.IsStatic) return code;
        int index = code.FindIndex(i => i.Calls(create));
        if (index < 0 || code.FindIndex(index + 1, i => i.Calls(create)) >= 0 ||
            code[index].blocks.Count != 0) return code;
        // Leave the original return value, including null from a suppression mod,
        // untouched on the stack. Never synthesize, delay, or re-enable an effect.
        code.Insert(index + 1, new CodeInstruction(OpCodes.Dup));
        code.Insert(index + 2, new CodeInstruction(OpCodes.Call,
            AccessTools.DeclaredMethod(typeof(BulletTimeBadge), nameof(Tag))));
        return code;
    }

    private static void Tag(NPowerAppliedVfx? badge)
    {
        try
        {
            if (badge == null || BulletTimeSource.Current is not { } stamp ||
                !GodotObject.IsInstanceValid(badge) || badge.IsInsideTree() || badge.IsQueuedForDeletion() ||
                !PowerBadgePatch.TryRead(badge, out var power, out int amount, out bool isBuff) ||
                isBuff || amount <= 0 || !ReferenceEquals(power, stamp.Power) ||
                !ReferenceEquals(power.Owner, stamp.Owner)) return;
            Tags.TryAdd(badge, stamp);
        }
        catch (Exception) { /* Preserve native placement. */ }
    }
    [HarmonyPostfix, HarmonyPriority(Priority.Last)]
    [HarmonyPatch(typeof(NPowerAppliedVfx), nameof(NPowerAppliedVfx._Ready))]
    private static void Move(NPowerAppliedVfx __instance, bool __runOriginal)
    {
        try
        {
            if (!Tags.TryGetValue(__instance, out var stamp)) return;
            Tags.Remove(__instance);
            var v = __instance;
            if (!__runOriginal || !CastReadability.Live(v) || !v.IsVisibleInTree() ||
                !PowerBadgePatch.TryRead(v, out var power, out int amount, out bool buff) ||
                buff || amount <= 0 || !ReferenceEquals(power, stamp.Power) ||
                !ReferenceEquals(power.Owner, stamp.Owner) || BulletTimeSource.Serial(stamp.Owner) != stamp.Serial ||
                NCombatRoom.Instance is not { } room || v.GetParent() != room.CombatVfxContainer ||
                room.GetCreatureNode(stamp.Owner) is not { } model || !ReferenceEquals(model.Entity, stamp.Owner) ||
                !v.GlobalPosition.IsEqualApprox(model.VfxSpawnPosition) ||
                v.GetNodeOrNull<TextureRect>("Icon") is not { } icon ||
                icon.GetNodeOrNull<TextureRect>("IconEcho") == null ||
                v.GetNodeOrNull<Label>("Label") is not { } label || label.GetLineCount() != 1 ||
                string.IsNullOrWhiteSpace(label.Text) || !v.Scale.IsEqualApprox(Vector2.One) ||
                !Mathf.IsZeroApprox(v.Rotation)) return;

            var tx = v.GetGlobalTransformWithCanvas();
            if (tx.X.X <= 0 || !Mathf.IsEqualApprox(tx.X.X, tx.Y.Y) ||
                !Mathf.IsZeroApprox(tx.X.Y) || !Mathf.IsZeroApprox(tx.Y.X)) return;
            var font = label.GetThemeFont("font");
            if (font == null) return;
            var ink = font.GetStringSize(label.Text, HorizontalAlignment.Left, -1, label.GetThemeFontSize("font_size"));
            if (!ink.IsFinite() || ink.X <= 0 || ink.Y <= 0 || !icon.Size.IsFinite() || icon.Size.X <= 0) return;
            // Move the whole temporary badge, never the y-tweened label alone.
            // Reserve the full +100 label sweep and the icon's maximum 0.8 scale.
            const float fit = .76f;
            var textBox = new Rect2(label.Position + label.Size * .5f - ink * .5f, ink + new Vector2(0,100));
            var iconBox = new Rect2(icon.Position + icon.Size * .1f, icon.Size * .8f);
            var footprint = textBox.Merge(iconBox).Grow(16f);
            var safe = v.GetViewport().GetVisibleRect().Grow(-12f);
            var origin = v.Position;
            foreach (var delta in new[] { new Vector2(-244,-55), new Vector2(-205,-105), new Vector2(-148,-224) })
            {
                var box = tx * new Rect2(delta + footprint.Position * fit, footprint.Size * fit);
                if (!safe.Encloses(box)) continue;
                bool clear = true;
                foreach (var other in room.CreatureNodes)
                {
                    if (other == model || !CastReadability.Live(other) || !other.IsVisibleInTree()) continue;
                    var hit = other.Hitbox;
                    if (hit == null || !CastReadability.Live(hit) ||
                        (hit.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero,hit.Size)).Grow(30f*tx.X.X).Intersects(box))
                    { clear = false; break; }
                }
                if (!clear) continue;
                try
                {
                    v.Scale = Vector2.One * fit;
                    v.Position = origin + delta - v.PivotOffset * (1f-fit);
                }
                catch (Exception)
                {
                    if (CastReadability.Live(v)) { v.Scale = Vector2.One; v.Position = origin; }
                    return;
                }
                if (Trace) GD.Print($"GS_BULLET badge serial={stamp.Serial} dx={delta.X} dy={delta.Y} scale={fit}");
                return;
            }
        }
        catch (Exception) { /* No reliable geometry: preserve native presentation. */ }
    }
}
