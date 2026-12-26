using System;
using System.Threading;
using System.Runtime.CompilerServices;
using MegaCrit.Sts2.Core.Models.Powers;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.ValueProps;

namespace GeminiSilent.Patches;

// Only the original temporary shield sprite is adjusted. The game still
// controls its lifetime, hit feedback, block amount, sounds and HUD.
[HarmonyPatch]
internal static class CloakBlockVfxPatch
{
    private const string BlockPath = "vfx/vfx_block";
    private const string BlockScene = "res://scenes/vfx/vfx_block.tscn";
    private sealed record Cast(Creature Owner, Node Director, long Serial, CardModel? Source, string Key,
        LivingEffectScope.Stamp? Passive = null)
    {
        public int ShieldSeen;
    }

    // Each power calls one fast, unpowered, cardless GainBlock per invocation.
    // Borrow the existing async stamp without consuming its independent HUD notification.
    private static readonly ConditionalWeakTable<LivingEffectScope.Stamp, object> Claimed = new();
    private static readonly object Marker = new();
    private static readonly AsyncLocal<Cast?> Active = new();
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_CLOAK_TRACE") == "1";

    private static bool Live(Node? node) => node != null && GodotObject.IsInstanceValid(node)
        && node.IsInsideTree() && !node.IsQueuedForDeletion();

    private static bool Enabled() =>
        GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton &&
        GeminiSilentConfig.EnableCardDirector && GeminiSilentConfig.EnableExtendedCombatVfx &&
        GeminiSilentConfig.EffectQuality is QualityPreset.Medium or QualityPreset.High;

    private static bool Matches(Cast cast)
    {
        if (cast.Passive is not { } stamp)
            return cast.Director.Call("ink_serial", cast.Key).AsInt64() == cast.Serial;
        return ReferenceEquals(LivingEffectScope.Current, stamp) && !stamp.Fired &&
            stamp.Source is AfterimagePower or SneakyPower && ReferenceEquals(stamp.Source.Owner, cast.Owner) &&
            PrismProcPatch.IsWatching(stamp.Source) && CreatureVisualsPatch.IsLocalSilentOwner(cast.Owner.Player) &&
            ReferenceEquals(cast.Director, CreatureVisualsPatch.TryFindLocalSilentDirector(cast.Owner));
    }

    // Scope the inner overload that actually creates the sprite. Mask every
    // nested gain, including passive powers while this card is resolving.
    [HarmonyPrefix, HarmonyPatch(typeof(CreatureCmd), nameof(CreatureCmd.GainBlock),
        typeof(Creature), typeof(decimal), typeof(ValueProp), typeof(CardPlay), typeof(bool))]
    private static void Begin(Creature creature, decimal amount, ValueProp props,
        CardPlay? cardPlay, bool fast, out Cast? __state)
    {
        __state = Active.Value;
        if (__state != null) { Active.Value = null; return; }
        try
        {
            if (cardPlay == null)
            {
                if (!fast || amount <= 0 || props != ValueProp.Unpowered ||
                    LivingEffectScope.Current is not { Fired: false, Source: { } power } stamp ||
                    power is not (AfterimagePower or SneakyPower) ||
                    !ReferenceEquals(power.Owner, creature) || !Enabled() || !PrismProcPatch.IsWatching(power) ||
                    !CreatureVisualsPatch.IsLocalSilentOwner(creature.Player) ||
                    CreatureVisualsPatch.TryFindLocalSilentDirector(creature) is not { } local ||
                    !Live(local) || !Claimed.TryAdd(stamp, Marker)) return;
                Active.Value = new Cast(creature, local, 0, null, power is SneakyPower ? "sneaky" : "afterimage", stamp);
                return;
            }
            if (cardPlay.Card is not { } card || !Enabled()) return;
            string? key = card.Id.Entry switch
            {
                "CLOAK_AND_DAGGER" => "cloak_and_dagger",
                "DEFLECT" => "deflect",
                "SURVIVOR" => "survivor",
                "DODGE_AND_ROLL" => "dodge_and_roll",
                "BLUR" => "blur",
                "MIRAGE" => "mirage",
                _ => null
            };
            if (key == null || (fast && key != "mirage") ||
                !ReferenceEquals(card.Owner, cardPlay.Player) || !ReferenceEquals(cardPlay.Player.Creature, creature) ||
                !CreatureVisualsPatch.IsLocalSilentOwner(cardPlay.Player) ||
                CreatureVisualsPatch.TryFindLocalSilentDirector(creature) is not { } director ||
                !Live(director) || !director.HasMethod("ink_serial")) return;
            long serial = director.Call("ink_serial", key).AsInt64();
            if (serial > 0) Active.Value = new Cast(creature, director, serial, card, key);
        }
        catch (Exception) { /* Native gain and visual remain unchanged. */ }
    }

    // Shadowmeld can multiply a real gain. Never infer the outcome from a
    // count of poison stacks or from a preview. Keep the dry mirror on zero.
    [HarmonyPrefix, HarmonyPatch(typeof(Hook), nameof(Hook.AfterBlockGained))]
    private static void Confirm(Creature? creature, decimal amount, CardModel? cardSource)
    {
        if (amount <= 0 || Active.Value is not { Key: "mirage" } cast ||
            !ReferenceEquals(creature, cast.Owner) || !ReferenceEquals(cardSource, cast.Source)) return;
        try
        {
            if (!Enabled() || !Live(cast.Director) || !cast.Director.HasMethod("mirror_gain")) return;
            cast.Director.Call("mirror_gain", cast.Serial);
            if (Trace) GD.Print($"GS_MIRROR gained={amount} serial={cast.Serial}");
        }
        catch (Exception) { /* Original shield and status remain authoritative. */ }
    }

    [HarmonyFinalizer, HarmonyPatch(typeof(CreatureCmd), nameof(CreatureCmd.GainBlock),
        typeof(Creature), typeof(decimal), typeof(ValueProp), typeof(CardPlay), typeof(bool))]
    private static void End(Cast? __state)
    {
        if (!ReferenceEquals(Active.Value, __state)) Active.Value = __state;
    }

    [HarmonyPrefix, HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayOnCreatureCenter))]
    private static void Before(Creature target, string path, out (Node? Parent, int Index) __state)
    {
        __state = default;
        try
        {
            if (path != BlockPath || Active.Value is not { } cast || !ReferenceEquals(target, cast.Owner) ||
                !Enabled() || !Live(cast.Director) || !CreatureVisualsPatch.IsLocalSilentOwner(target.Player) ||
                !ReferenceEquals(cast.Director, CreatureVisualsPatch.TryFindLocalSilentDirector(target)) ||
                !Matches(cast)) return;
            if (cast.Passive != null && Interlocked.Exchange(ref cast.ShieldSeen, 1) != 0) return;
            var parent = target.GetVfxContainer();
            if (parent != null && Live(parent)) __state = (parent, parent.GetChildCount());
        }
        catch (Exception) { /* No reliable container, leave the sprite alone. */ }
    }

    [HarmonyPostfix, HarmonyPriority(Priority.Last)]
    [HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayOnCreatureCenter))]
    private static void After((Node? Parent, int Index) __state, bool __runOriginal)
    {
        if (!__runOriginal || __state.Parent is not { } parent) return;
        try
        {
            if (!Live(parent) || !Enabled() || parent.GetChildCount() != __state.Index + 1 ||
                parent.GetChild(__state.Index) is not Sprite2D shield || !Live(shield) ||
                shield.SceneFilePath != BlockScene || !shield.Visible || shield.GetParent() != parent ||
                Active.Value is not { } cast || !Live(cast.Director) ||
                !Matches(cast)) return;

            var scale = shield.Scale;
            var pos = shield.Position;
            var tint = shield.SelfModulate;
            var bounds = (shield.GetRect().Size * scale).Abs();
            if (!bounds.IsFinite() || bounds.X < 1f || bounds.Y < 1f) return;
            // Leave the forward side for the violet cloak. Keep the small
            // shield above the health bar on the opposite side of the face.
            var move = new Vector2(-Math.Clamp(bounds.X * .64f, 52f, 108f),
                Math.Clamp(bounds.Y * .13f, 10f, 26f));
            try
            {
                shield.Scale = scale * .42f;
                shield.Position = pos + move;
                shield.SelfModulate = tint * new Color(1.67f, 1.01f, 1.12f, .82f);
            }
            catch (Exception)
            {
                if (Live(shield)) { shield.Scale = scale; shield.Position = pos; shield.SelfModulate = tint; }
                return;
            }
            if (Trace) GD.Print($"GS_CLOAK shield serial={cast.Serial} w={bounds.X:F1} dx={move.X:F1} dy={move.Y:F1} source={cast.Key}");
        }
        catch (Exception) { /* Never block the original feedback. */ }
    }
}
