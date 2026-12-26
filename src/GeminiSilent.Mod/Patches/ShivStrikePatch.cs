using System;
using System.Runtime.CompilerServices;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Nodes.Vfx.Ui;
using MegaCrit.Sts2.Core.ValueProps;
using Play = GeminiSilent.Patches.PoisonCardScope.Play;

namespace GeminiSilent.Patches;

// An Envenom hit travels through two different model callbacks. The poison command has
// no source card, and the serpent rolls its own victim. Never join these by a clock,
// an enemy's last applier or the most recently played card.
[HarmonyPatch]
internal static class ShivStrikePatch
{
    private sealed record Dose(Play Play, EnvenomPower Source, PlayerChoiceContext Context, Creature Enemy);
    private sealed record Bite(CardPlay Card, SerpentFormPower Source, PlayerChoiceContext Context)
    {
        internal bool Consumed;
    }

    private static readonly AsyncLocal<Dose?> ActiveDose = new();
    private static readonly AsyncLocal<Bite?> ActiveBite = new();
    private static readonly ConditionalWeakTable<CardPlay, Play> Dosed = new();

    private static bool Live(Node? n) => n != null && GodotObject.IsInstanceValid(n)
        && !n.IsQueuedForDeletion() && n.IsInsideTree();
    private static bool Eligible(CardPlay c) => c.Card is Shiv && ReferenceEquals(c.Card.Owner, c.Player)
        && GeminiSilentConfig.EnablePersistentStatusAuras && PoisonImpactPatch.Local(c);
    internal static bool Watching(CardPlay card) => GeminiSilentConfig.EnablePersistentStatusAuras
        && card.Player.Creature.GetPower<EnvenomPower>() is { Amount: > 0 };

    private static bool Enemy(CardPlay c, Creature? target) =>
        target is { IsAlive: true, IsEnemy: true, CombatState: not null }
        && ReferenceEquals(c.Player.Creature.CombatState, target.CombatState);

    private static bool Victim(CardPlay c, Creature target) =>
        Enemy(c, target) && (ReferenceEquals(c.Target, target) ||
        (c.Card.TargetType == TargetType.AllEnemies && c.Player.Creature.CombatState!.HittableEnemies.Contains(target)));

    [HarmonyPrefix]
    [HarmonyPatch(typeof(EnvenomPower), nameof(EnvenomPower.AfterDamageGiven))]
    private static void DoseBegin(EnvenomPower __instance, PlayerChoiceContext choiceContext,
        Creature? dealer, DamageResult result, ValueProp props, Creature target, CardModel? cardSource, out Dose? __state)
    {
        __state = ActiveDose.Value;
        if (__state != null) ActiveDose.Value = null;
        try
        {
            if (cardSource is not Shiv || PoisonCardScope.Current is not { } play ||
                !ReferenceEquals(play.Card.Card, cardSource) || !ReferenceEquals(dealer, play.Card.Player.Creature) ||
                !ReferenceEquals(__instance.Owner, dealer) || __instance.Amount <= 0 ||
                !ReferenceEquals(choiceContext?.LastInvolvedModel, __instance) ||
                !props.IsPoweredAttack() || result.UnblockedDamage < 1 ||
                !Victim(play.Card, target) || !Eligible(play.Card)) return;
            ActiveDose.Value = new Dose(play, __instance, choiceContext!, target);
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    [HarmonyFinalizer]
    [HarmonyPatch(typeof(EnvenomPower), nameof(EnvenomPower.AfterDamageGiven))]
    private static void DoseEnd(Dose? __state)
    {
        if (!ReferenceEquals(ActiveDose.Value, __state)) ActiveDose.Value = __state;
    }

    internal static bool DoseMatches(Play play, PlayerChoiceContext context) =>
        ActiveDose.Value is { } dose && ReferenceEquals(dose.Play, play)
        && ReferenceEquals(context, dose.Context) && ReferenceEquals(context.LastInvolvedModel, dose.Source);

    // Called only for a positive change on the receiver of this exact PowerCmd.
    internal static bool ConfirmDose(Play play, Creature target)
    {
        if (ActiveDose.Value is not { } dose || !ReferenceEquals(dose.Play, play) ||
            !ReferenceEquals(dose.Enemy, target) || !Victim(play.Card, target) || !Eligible(play.Card)
            || !play.Replaced.Add(target)) return false;
        Dosed.TryAdd(play.Card, play);
        Mark(target, false);
        return true;
    }

    [HarmonyPrefix]
    [HarmonyPatch(typeof(SerpentFormPower), nameof(SerpentFormPower.AfterCardPlayed))]
    private static void BiteBegin(SerpentFormPower __instance, PlayerChoiceContext choiceContext,
        CardPlay cardPlay, out Bite? __state)
    {
        __state = ActiveBite.Value;
        if (__state != null) ActiveBite.Value = null;
        try
        {
            if (cardPlay.Card is not Shiv || !Dosed.TryGetValue(cardPlay, out var play) ||
                !ReferenceEquals(play.Card, cardPlay) || !ReferenceEquals(__instance.Owner, cardPlay.Player.Creature) ||
                !ReferenceEquals(choiceContext?.LastInvolvedModel, __instance) || __instance.Amount <= 0 ||
                !Eligible(cardPlay) || !Dosed.Remove(cardPlay)) return;
            ActiveBite.Value = new Bite(cardPlay, __instance, choiceContext!);
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    [HarmonyFinalizer]
    [HarmonyPatch(typeof(SerpentFormPower), nameof(SerpentFormPower.AfterCardPlayed))]
    private static void BiteEnd(Bite? __state)
    {
        if (!ReferenceEquals(ActiveBite.Value, __state)) ActiveBite.Value = __state;
    }

    [HarmonyPrefix]
    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterDamageGiven))]
    private static void Contact(PlayerChoiceContext? choiceContext, ICombatState combatState, Creature? dealer,
        DamageResult? results, ValueProp props, Creature? target, CardModel? cardSource)
    {
        try
        {
            if (ActiveBite.Value is not { Consumed: false } hit || cardSource != null ||
                props != ValueProp.Unpowered || results == null || results.UnblockedDamage < 1 ||
                !ReferenceEquals(choiceContext, hit.Context) || !ReferenceEquals(choiceContext?.LastInvolvedModel, hit.Source) ||
                !ReferenceEquals(dealer, hit.Source.Owner) || !ReferenceEquals(dealer, hit.Card.Player.Creature) ||
                target?.IsEnemy != true || !ReferenceEquals(target.CombatState, combatState) ||
                !ReferenceEquals(hit.Card.Player.Creature.CombatState, combatState) || !Eligible(hit.Card)) return;
            // On a killing blow the live receiver may already have zero HP. Accept
            // that exact lethal DamageResult only while its own view remains live.
            if (!target.IsAlive && (!results.WasTargetKilled || !ReferenceEquals(CombatApi.OriginalTarget(results), target))) return;
            hit.Consumed = true;
            Mark(target!, true);
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    // The native throw already duplicates its private particle materials in ApplyTint.
    // Only adjust that instance. Fan of Knives uses the final hittable opponent.
    [HarmonyPrefix]
    [HarmonyPatch(typeof(NShivThrowVfx), nameof(NShivThrowVfx._Ready))]
    private static void Thrown(NShivThrowVfx __instance)
    {
        try
        {
            if (PoisonCardScope.Current is not { Card: { Card: Shiv } c } || !Eligible(c) || !Watching(c)
                || !Live(__instance) || NCombatRoom.Instance is not { } room ||
                __instance.GetParent() != room.CombatVfxContainer) return;
            var victims = c.Player.Creature.CombatState?.HittableEnemies;
            var victim = c.Card.TargetType == TargetType.AllEnemies && victims is { Count: > 0 }
                ? victims[victims.Count - 1] : c.Target;
            if (victim == null || !Victim(c, victim) || room.GetCreatureNode(victim) is not { } visual ||
                !Live(visual) || !__instance.Position.IsEqualApprox(visual.VfxSpawnPosition)) return;
            __instance.ApplyTint(new Color(0.16f, 0.65f, 0.56f, 0.58f));
            PoisonImpactPatch.Log("throw", "envenom_shiv");
            // Four Fan throws can all burst at the last enemy. Leave throw_container
            // and the travel path alone. The impact emitters start 0.15 s later.
            if (__instance.SceneFilePath != "res://scenes/vfx/vfx_shiv_throw.tscn" ||
                __instance.GetNodeOrNull<Node2D>("impact_container") is not { } burst ||
                !Live(burst) || !burst.Scale.IsEqualApprox(Vector2.One) ||
                burst.GetNodeOrNull<GpuParticles2D>("vfx_dagger_impact_core") is not { LocalCoords: true } core ||
                !Live(core) || !CompactAnchor(visual, room.CombatVfxContainer, out var anchor, out var factor)) return;
            foreach (string name in ImpactEmitters)
            {
                var particle = burst.GetNodeOrNull<GpuParticles2D>(name);
                if (!Live(particle) || particle!.Emitting) return;
            }
            // The stock flare and specks use world coordinates. Bind just these two
            // idle instances to the stationary impact anchor before their first Restart.
            foreach (string name in ImpactEmitters)
                burst.GetNode<GpuParticles2D>(name).LocalCoords = true;
            burst.Scale *= factor;
            burst.GlobalPosition = anchor;
            burst.Modulate = new Color(burst.Modulate, burst.Modulate.A * (c.Card.TargetType == TargetType.AllEnemies ? 0.43f : 0.72f));
            PoisonImpactPatch.Log("compact", "envenom_shiv", FormattableString.Invariant($"factor={factor:F3}"));
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    private static readonly string[] ImpactEmitters = { "vfx_common_hit_flare", "vfx_common_specks_impact" };

    // Only on small targets. Keep the origin at 46% of the hitbox height,
    // with enough space below for a 160-unit radius and the health bar.
    private static bool CompactAnchor(NCreature model, Control layer, out Vector2 anchor, out float factor)
    {
        anchor = Vector2.Zero;
        factor = 1f;
        if (!Live(layer) || !Live(model) || !Live(model.Hitbox) ||
            model.Hitbox.GetViewport() != layer.GetViewport() ||
            !PoisonImpactPatch.Bounds(layer.GetGlobalTransformWithCanvas().AffineInverse() *
                model.Hitbox.GetGlobalTransformWithCanvas(), model.Hitbox.Size, out var body, out var size) ||
            (size.Y >= 185 && size.X >= 165)) return false;
        anchor = layer.GetGlobalTransform() * (body - new Vector2(0, size.Y * 0.12f));
        factor = Mathf.Min(0.44f, Mathf.Min(size.X / 420, size.Y / 400));
        return anchor.IsFinite() && factor > 0;
    }

    // SerpentFormPower.AfterCardPlayed calls PlayOnCreatureCenter synchronously
    // just before its own unpowered damage. Match exactly that scene, never a
    // global hit spark or the damage-number node.
    private sealed record Blunt(Bite Hit, Control Layer, NCreature Model, int First);

    [HarmonyPrefix]
    [HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayOnCreatureCenter))]
    private static void BeforeBlunt(Creature target, string path, out Blunt? __state)
    {
        __state = null;
        try
        {
            if (path != "vfx/vfx_attack_blunt" || ActiveBite.Value is not { Consumed: false } hit ||
                !ReferenceEquals(hit.Context.LastInvolvedModel, hit.Source) || !Eligible(hit.Card) ||
                !Enemy(hit.Card, target) || NCombatRoom.Instance is not { } room ||
                room.GetCreatureNode(target) is not { } model || !Live(model) ||
                !ReferenceEquals(model.Entity, target) || !Live(room.CombatVfxContainer)) return;
            var layer = room.CombatVfxContainer;
            __state = new Blunt(hit, layer, model, layer.GetChildCount());
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    [HarmonyPostfix]
    [HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayOnCreatureCenter))]
    private static void AfterBlunt(Blunt? __state)
    {
        try
        {
            if (__state is not { } b || !ReferenceEquals(ActiveBite.Value, b.Hit) || b.Hit.Consumed ||
                !Live(b.Layer) || b.Layer != NCombatRoom.Instance?.CombatVfxContainer ||
                b.Layer.GetChildCount() != b.First + 1 || b.Layer.GetChild(b.First) is not Node2D burst ||
                !Live(burst) || burst.SceneFilePath != "res://scenes/vfx/vfx_attack_blunt.tscn" ||
                !burst.Scale.IsEqualApprox(Vector2.One) || !Live(b.Model) ||
                !burst.GlobalPosition.IsEqualApprox(b.Model.VfxSpawnPosition) ||
                burst.GetNodeOrNull<GpuParticles2D>("vfx_common_blunt_impact_core") is not { LocalCoords: true } core ||
                !Live(core) || !CompactAnchor(b.Model, b.Layer, out var anchor, out var factor)) return;
            burst.GlobalPosition = anchor;
            burst.Scale *= factor;
            burst.Modulate = new Color(burst.Modulate, burst.Modulate.A * 0.74f);
            PoisonImpactPatch.Log("compact", "serpent_shiv", FormattableString.Invariant($"factor={factor:F3}"));
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    // The headroom around each target belongs to damage numbers and intents. Use
    // one of the two narrow side lanes, and keep native visuals when neither is free.
    internal static Rect2 Lane(Vector2 origin, float dx) =>
        new(origin + new Vector2(dx - 68, -236), new Vector2(136, 246));

    private static float Side(NCombatRoom room, NCreature source, Control layer, Vector2 origin, bool compact)
    {
        var canvas = layer.GetGlobalTransformWithCanvas();
        if (canvas.X.X <= 0 || canvas.Y.Y <= 0 || !Mathf.IsZeroApprox(canvas.X.Y) || !Mathf.IsZeroApprox(canvas.Y.X)) return 0;
        var screen = layer.GetViewport().GetVisibleRect().Grow(-12 * canvas.X.X);
        bool Clear(float shift)
        {
            var layout = compact ? new Rect2(origin + new Vector2(shift - 25, -225), new Vector2(50, 210)) : Lane(origin, shift);
            var lane = canvas * layout;
            if (!screen.Encloses(lane)) return false;
            // Do not put a tiny poison label under the card being played.
            if (compact && Mathf.Abs(screen.GetCenter().X - lane.GetCenter().X) < 165 * canvas.X.X) return false;
            foreach (var other in room.CreatureNodes)
            {
                if (!Live(other) || !other.IsVisibleInTree()) continue;
                if (other != source)
                {
                    var box = other.Hitbox;
                    if (!Live(box) || box.GetViewport() != layer.GetViewport() ||
                        lane.Intersects((box.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero, box.Size)).Grow(10 * canvas.X.X))) return false;
                    var c = canvas * other.VfxSpawnPosition;
                    if (Mathf.Abs(c.X - lane.GetCenter().X) < (compact ? 96 : 218) * canvas.X.X) return false;
                }
                var group = other.IntentContainer;
                if (!Live(group) || !group.IsVisibleInTree()) continue;
                for (int i = 0; i < group.GetChildCount(); i++)
                {
                    if (group.GetChild(i) is not NIntent intent || !intent.IsVisibleInTree()) continue;
                    var value = intent.GetNodeOrNull<RichTextLabel>("%Value");
                    var shape = intent.GetNodeOrNull<Sprite2D>("%Intent");
                    if (Live(value) && lane.Intersects((value!.GetGlobalTransformWithCanvas() *
                        new Rect2(Vector2.Zero, value.Size)).Grow(12 * canvas.X.X))) return false;
                    if (Live(shape) && lane.Intersects((shape!.GetGlobalTransformWithCanvas() *
                        shape.GetRect()).Grow(12 * canvas.X.X))) return false;
                }
            }
            return true;
        }
        if (compact) return Clear(-86) ? -86 : Clear(86) ? 86 : 0;
        return Clear(232) ? 232 : Clear(-232) ? -232 : 0;
    }

    internal static void PlaceDose(Play play, Creature target, NPowerAppliedVfx effect, NPowerAppliedDebuffVfx? flash)
    {
        if (!play.Replaced.Contains(target) || !Enemy(play.Card, target) || !Eligible(play.Card) ||
            NCombatRoom.Instance is not { } room || room.GetCreatureNode(target) is not { } model ||
            !Live(model) || !ReferenceEquals(model.Entity, target) ||
            effect.GetParent() != room.CombatVfxContainer || !effect.Scale.IsEqualApprox(Vector2.One)
            || !Mathf.IsZeroApprox(effect.Rotation)) return;
        var icon = effect.GetNodeOrNull<TextureRect>("Icon");
        var text = effect.GetNodeOrNull<Label>("Label");
        if (!Live(icon) || !Live(text) || text!.GetLineCount() > 1 || string.IsNullOrWhiteSpace(text.Text)
            || !text.Scale.IsEqualApprox(Vector2.One) || icon!.Size.X < 1) return;
        var size = text.GetThemeFont("font").GetStringSize(text.Text, HorizontalAlignment.Left, -1, text.GetThemeFontSize("font_size"));
        if (!size.IsFinite() || size.X <= 0 || size.Y <= 0) return;
        if (!Live(model.Hitbox) || !PoisonImpactPatch.Bounds(
            room.CombatVfxContainer.GetGlobalTransformWithCanvas().AffineInverse() *
            model.Hitbox.GetGlobalTransformWithCanvas(), model.Hitbox.Size, out _, out var box)) return;
        bool compact = box.Y < 185 || box.X < 165;
        float dx = Side(room, model, room.CombatVfxContainer, effect.Position, compact);
        if (dx == 0) { PoisonImpactPatch.Log("native", "envenom_shiv", "no_lane"); return; }
        // Only local properties: native tweens still control y, icon scale and lifetime.
        var center = icon.Position + icon.Size * 0.5f;
        icon.CustomMinimumSize = Vector2.Zero;
        icon.ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize;
        icon.Size = compact ? new Vector2(44, 44) : new Vector2(76, 76);
        icon.PivotOffset = icon.Size * 0.5f;
        icon.Position = center + new Vector2(dx, -46) - icon.PivotOffset;
        icon.SelfModulate = new Color(icon.SelfModulate, icon.SelfModulate.A * 0.75f);
        if (icon.GetNodeOrNull<TextureRect>("IconEcho") is { } echo) echo.Visible = false;
        text.PivotOffset = text.Size * 0.5f;
        text.Scale = Vector2.One * (compact ? Mathf.Min(0.46f, Mathf.Min(44 / size.X, 32 / size.Y))
            : Mathf.Min(0.68f, Mathf.Min(116 / size.X, 48 / size.Y)));
        text.Position += new Vector2(dx, 0);
        text.SelfModulate = new Color(text.SelfModulate, text.SelfModulate.A * 0.84f);
        if (Live(flash) && flash!.GetParent() == effect.GetParent() &&
            Mathf.Abs(flash.Position.X - effect.Position.X) < 24 && flash.Scale.IsEqualApprox(Vector2.One))
        {
            flash.Position += new Vector2(dx, 0);
            flash.Scale *= compact ? 0.22f : 0.44f;
            flash.Modulate = new Color(flash.Modulate, flash.Modulate.A * (compact ? 0.15f : 0.25f));
        }
        PoisonImpactPatch.Log("lane", "envenom_shiv", $"dx={dx}");
    }

    // Small low cuts below the damage origin: one jade slice, then amber fangs.
    // One node and its own tween. No callbacks into card or combat state.
    private static readonly Vector2[] Edge = { new(-66,35),new(-12,-7),new(44,-28),new(30,-15),new(-5,4) };
    private static readonly Vector2[] Facet = { new(-54,28),new(-12,-5),new(35,-23),new(-3,0) };
    private static readonly Vector2[] Tooth = { new(-52,-38),new(-30,-27),new(-22,-10),new(-16,7),new(0,22),new(-23,15),new(-40,-4),new(-50,-22) };
    private static readonly Vector2[] Glint = { new(-47,-32),new(-33,-22),new(-27,-6),new(-20,8),new(-40,-13) };
    private static void Mark(Creature target, bool bite)
    {
        var room = NCombatRoom.Instance;
        var model = room?.GetCreatureNode(target);
        var layer = room?.CombatVfxContainer;
        if (!Live(model) || !Live(layer) || !layer!.IsNodeReady() || !layer.IsVisibleInTree()
            || !ReferenceEquals(model!.Entity, target) || !Live(model.Hitbox)) return;
        var center = model.VfxSpawnPosition;
        if (!center.IsFinite() || !PoisonImpactPatch.Bounds(layer.GetGlobalTransformWithCanvas().AffineInverse() *
            model.Hitbox.GetGlobalTransformWithCanvas(), model.Hitbox.Size, out var body, out var size)) return;
        bool compact = size.Y < 185 || size.X < 165;
        var scale = compact ? Mathf.Min(0.75f, Mathf.Min(size.X / 230, size.Y / 192))
            : Mathf.Min(1f, Mathf.Min(size.X / 230, size.Y / 290));
        if (scale < 0.28f) return;
        var mark = new Node2D { Name = bite ? "HakimiEchoFangs" : "HakimiVenomCut" };
        try
        {
            layer.AddChild(mark);
            if (!Live(mark)) { mark.Free(); return; }
            int sides = bite ? 2 : 1;
            for (int i=0; i<sides; i++)
            {
                float dir = i == 0 ? 1 : -1;
                var p = new Vector2(bite ? -14*dir : -48, 0);
                var s = new Vector2(dir, 1);
                mark.AddChild(new Polygon2D { Polygon = bite ? Tooth : Edge, Position = p, Scale = s,
                    Color = bite ? new Color("d87824") : new Color("168b80") });
                mark.AddChild(new Polygon2D { Polygon = bite ? Glint : Facet, Position = p, Scale = s,
                    Color = bite ? new Color("ffeb9c") : new Color("b5ffe1") });
            }
            // Keep amber readable as the serpent leans forward through 0.17–0.24 s.
            float move = bite ? 0.16f : 0.10f;
            mark.GlobalPosition = center;
            var origin = mark.Position;
            var start = origin + (bite ? new Vector2(0, 49) : new Vector2(-24, 98)) * scale;
            var end = origin + (bite ? new Vector2(0, 91) : new Vector2(36, 63)) * scale;
            if (compact)
            {
                // body.y = 58% of the hitbox. Even the lowest vertex (+35) at
                // maximum scale reaches only 58% + 11% + 35/192 < 88% height.
                start = body + new Vector2(bite ? 0 : -16 * scale, size.Y * (bite ? 0.03f : 0.11f));
                end = body + new Vector2(bite ? 0 : 18 * scale, size.Y * (bite ? 0.11f : 0.02f));
            }
            mark.Position = start;
            mark.Scale = Vector2.One * scale;
            var tween = mark.CreateTween().SetParallel();
            tween.TweenProperty(mark,"position",end,move)
                .SetTrans(Tween.TransitionType.Cubic).SetEase(Tween.EaseType.Out);
            tween.TweenProperty(mark,"modulate:a",0f,bite ? 0.22f : 0.16f).SetDelay(move);
            tween.Chain().TweenCallback(Callable.From(mark.QueueFree));
            PoisonImpactPatch.Log("contact", bite ? "serpent_shiv" : "envenom_shiv",
                FormattableString.Invariant($"x={center.X:F1} y={center.Y:F1} scale={scale:F3} compact={compact}"));
        }
        catch
        {
            if (GodotObject.IsInstanceValid(mark)) mark.QueueFree();
            throw;
        }
    }
}
