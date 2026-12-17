using System;
using System.Collections.Generic;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

/// <summary>
/// One opening per committed local play, independent of the action route and proc observers.
/// Layout is measured from real player centers. Never move a creature or modify a game task.
/// </summary>
[HarmonyPatch]
internal static class PowerOpeningPatch
{
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_PRISM_TRACE") == "1";
    private static readonly ConditionalWeakTable<CardPlay, object> Sent = new();
    private static readonly object Marker = new();

    // Card IDs, not power IDs. In particular Prowess is a single play, not two grants.
    private static readonly HashSet<string> Cards = new(StringComparer.Ordinal)
    {
        "ABRASIVE", "ACCELERANT", "ACCURACY", "AFTERIMAGE", "ENVENOM", "FAN_OF_KNIVES",
        "FOOTWORK", "INFINITE_BLADES", "MASTER_PLANNER", "NOXIOUS_FUMES", "PHANTOM_BLADES",
        "SERPENT_FORM", "SNEAKY", "SPEEDSTER", "TOOLS_OF_THE_TRADE", "TRACKING",
        "WELL_LAID_PLANS", "WRAITH_FORM",
        "AUTOMATION", "BEACON_OF_HOPE", "CALAMITY", "ENTROPY", "ETERNAL_ARMOR", "FASTEN",
        "MAYHEM", "NOSTALGIA", "PANACHE", "PREP_TIME", "PROWESS", "ROLLING_BOULDER", "STRATAGEM"
    };

    private static bool Enabled => GeminiSilentConfig.EnableMod && GeminiSilentConfig.EnableSkeleton
        && GeminiSilentConfig.EnablePersistentStatusAuras && GeminiSilentConfig.EffectQuality > QualityPreset.Low;

    // OnPlayWrapper has validated the play, flown the power card and built CardPlay here.
    // Repeat effects create another CardPlay for each repetition of the same physical play.
    [HarmonyPatch(typeof(Hook), nameof(Hook.BeforeCardPlayed))]
    [HarmonyPostfix, HarmonyPriority(Priority.Last)]
    private static void Played(ICombatState? combatState, CardPlay? cardPlay)
    {
        try
        {
            if (!Enabled || !GeminiSilentConfig.EnableCardDirector || combatState == null
                || cardPlay?.Card == null || !cardPlay.IsFirstInSeries || cardPlay.Card.Type != CardType.Power
                || !CreatureVisualsPatch.IsLocalSilentOwner(cardPlay.Player)
                || !ReferenceEquals(cardPlay.Card.Owner, cardPlay.Player)) return;
            var id = cardPlay.Card.Id?.Entry;
            if (id == null || !Cards.Contains(id)) return;
            var owner = cardPlay.Player.Creature;
            if (owner == null || !ReferenceEquals(owner.CombatState, combatState)) return;
            var room = NCombatRoom.Instance;
            if (room == null || !GodotObject.IsInstanceValid(room)) return;
            var local = room.GetCreatureNode(owner);
            if (local == null || !ReferenceEquals(local.Entity, owner)) return;
            var director = CreatureVisualsPatch.TryFindDirector(local);
            if (director == null || !director.IsInsideTree() || director.IsQueuedForDeletion()
                || !director.HasMethod("notify_power_cast") || !Sent.TryAdd(cardPlay, Marker)) return;
            Layout(local, director, room.CreatureNodes);
            if (Trace) GD.Print($"[LivingCast] ms={Time.GetTicksMsec()} card={id} auto={cardPlay.IsAutoPlay} count={cardPlay.PlayCount}");
            director.Call("notify_power_cast", id);
        }
        catch (Exception e) { Skipped(e); }
    }

    // Re-measure after the game's own seating pass, and after all directors are available.
    [HarmonyPatch(typeof(NCombatRoom), nameof(NCombatRoom.PositionPlayersAndPets))]
    [HarmonyPostfix]
    private static void Seated(List<NCreature>? creatureNodes) => Refresh(creatureNodes);

    [HarmonyPatch(typeof(Hook), nameof(Hook.BeforeCombatStart))]
    [HarmonyPostfix]
    private static void Starting()
    {
        try
        {
            var room = NCombatRoom.Instance;
            if (room != null && GodotObject.IsInstanceValid(room)) Refresh(room.CreatureNodes);
        }
        catch (Exception e) { Skipped(e); }
    }

    private static void Refresh(IEnumerable<NCreature>? nodes)
    {
        try
        {
            if (!Enabled || nodes == null) return;
            foreach (var local in nodes)
            {
                if (!PlayerNode(local) || !CreatureVisualsPatch.IsLocalSilentOwner(local.Entity.Player)) continue;
                var director = CreatureVisualsPatch.TryFindDirector(local);
                if (director != null && director.IsInsideTree() && !director.IsQueuedForDeletion())
                    Layout(local, director, nodes);
                return;
            }
        }
        catch (Exception e) { Skipped(e); }
    }

    private static bool PlayerNode(NCreature node) =>
        node != null && GodotObject.IsInstanceValid(node) && node.IsInsideTree()
        && !node.IsQueuedForDeletion() && node.Entity?.IsPlayer == true;

    private static void Layout(NCreature local, Node director, IEnumerable<NCreature> nodes)
    {
        try
        {
            if (!director.HasMethod("set_party_layout")) return;
            // 840 rig units = 280 design pixels. Both origins and scale use viewport space.
            // PositionPlayersAndPets seats each player at its center, even on a staggered row.
            // Remote bounds can be hidden by the game, so use the actual seat, not bounds.
            var spine = local.Visuals.GetNodeOrNull<Node2D>("Visuals");
            float factor = spine != null && GodotObject.IsInstanceValid(spine)
                ? spine.GetGlobalTransformWithCanvas().X.Length() * 3f : 0f;
            if (!float.IsFinite(factor) || factor <= .001f)
                factor = Math.Max(1f, local.GetViewportRect().Size.X) / 1920f;
            float x = local.GetGlobalTransformWithCanvas().Origin.X;
            float rear = 0f, front = 0f;
            int teammates = 0;
            foreach (var other in nodes)
            {
                if (!PlayerNode(other) || ReferenceEquals(other.Entity, local.Entity)
                    || !ReferenceEquals(other.Entity.CombatState, local.Entity.CombatState)) continue;
                var dx = (other.GetGlobalTransformWithCanvas().Origin.X - x) / factor;
                if (!float.IsFinite(dx)) continue;
                teammates++;
                // 0 is reserved for an empty side. Overlapping columns constrain both sides.
                float gap = Math.Max(1f, Math.Abs(dx));
                if (dx <= 0f && (rear == 0f || gap < rear)) rear = gap;
                if (dx >= 0f && (front == 0f || gap < front)) front = gap;
            }
            director.Call("set_party_layout", rear, front);
            if (Trace) GD.Print(FormattableString.Invariant(
                $"[LivingParty] ms={Time.GetTicksMsec()} teammates={teammates} rear={rear:0.0} front={front:0.0} scale={factor:0.000}"));
        }
        catch (Exception e) { Skipped(e); }
    }

    private static void Skipped(Exception e)
    {
        if (Trace) GD.Print($"[LivingCast] skipped {e.GetType().Name}: {e.Message}");
    }
}
