using System.Runtime.CompilerServices;
using Godot;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;

namespace GeminiSilent.Patches;

// Only called by PassiveDosePatch. The stamp identifies one real AfterCardDrawn;
// its Fired flag belongs to the single caster response, not the victim list.
internal static class TideImpact
{
    private const string Script = "res://gemini_silent/scripts/hakimi_tide.gd";
    private const string Setup = "setup_tide";
    private sealed class Draw
    {
        // One resource lookup per genuine draw; no static script across packs or fights.
        internal GDScript? Script;
        internal bool LookedUp;
        internal readonly HashSet<Creature> Seen = new(ReferenceEqualityComparer.Instance);
    }
    private static readonly ConditionalWeakTable<LivingEffectScope.Stamp, Draw> Draws = new();
    private static bool Live(Node? n) => GodotObject.IsInstanceValid(n) && !n!.IsQueuedForDeletion() && n.IsInsideTree();

    internal static bool Eligible(PowerModel source, Creature target)
    {
        if (source is not (CorrosiveWavePower or NoxiousFumesPower) || !NGame.IsMainThread() || !CombatManager.Instance.IsInProgress ||
            !target.IsEnemy || !target.IsAlive || target.CombatState is not {} state || source.Amount < 1 ||
            source.Owner is not { IsAlive: true, Player: {} player } owner || !ReferenceEquals(owner, player.Creature) ||
            !ReferenceEquals(owner.CombatState, state) || !state.Enemies.Any(c => ReferenceEquals(c, target)) ||
            !owner.Powers.Any(p => ReferenceEquals(p, source))) return false;
        return GeminiSilentConfig.EnablePersistentStatusAuras &&
            PoisonImpactPatch.CanArrange(GeminiSilentConfig.PresentationEnabled, GeminiSilentConfig.EnableSkeleton,
                GeminiSilentConfig.EnableCardDirector, GeminiSilentConfig.EnableExtendedCombatVfx,
                CreatureVisualsPatch.IsLocalSilentOwner(player), (int)GeminiSilentConfig.EffectQuality) &&
            Live(CreatureVisualsPatch.TryFindLocalSilentDirector(owner));
    }

    // Both original ambient clouds are emitted before PowerCmd. Size their
    // own emitters before Restart. Never use a cloud to infer a successful dose.
    internal static void WatchCrowdCloud(NGaseousImpactVfx cloud)
    {
        if (LivingEffectScope.CloudOwner is not {} source ||
            source is not (CorrosiveWavePower or NoxiousFumesPower) || !NGame.IsMainThread() || source.Owner.CombatState is not {} state ||
            (state.Enemies.Count == 1 && state.Players.Count == 1) ||
            NCombatRoom.Instance is not {} room || !Live(cloud) || cloud.GetParent() != room.CombatVfxContainer ||
            !cloud.Scale.IsEqualApprox(Vector2.One) || !Mathf.IsZeroApprox(cloud.Rotation) ||
            !cloud.Modulate.IsEqualApprox(new Color("83eb85"))) return;
        Creature? match = null;
        foreach (var enemy in state.HittableEnemies)
        {
            if (room.GetCreatureNode(enemy) is not {} other || !Live(other) || !ReferenceEquals(other.Entity, enemy)) return;
            if (!cloud.Position.IsEqualApprox(other.VfxSpawnPosition)) continue;
            if (match != null) return;
            match = enemy;
        }
        if (match == null) return;
        bool remote = !Eligible(source, match);
        if (remote && (source.Amount <= 0 || !source.Owner.Powers.Any(p => ReferenceEquals(p,source)) ||
            !PassiveDosePatch.RemoteEligible(source.Owner,match))) return;
        var layer=room.CombatVfxContainer;
        if(!Live(layer)||!layer.IsNodeReady()||room.GetCreatureNode(match) is not {} model||
           !Live(model.Hitbox)||model.Hitbox.GetViewport()!=layer.GetViewport())return;
        var canvas=layer.GetGlobalTransformWithCanvas();
        if(!Upright(canvas)||!PoisonImpactPatch.Bounds(canvas.AffineInverse()*model.Hitbox.GetGlobalTransformWithCanvas(),
             model.Hitbox.Size,out _,out var size))return;
        float factor=Mathf.Min(.26f,Mathf.Min(size.X/900f,size.Y/1050f));
        if(factor<.04f)return;
        cloud.Scale*=factor;
        cloud.Modulate=new Color(cloud.Modulate,cloud.Modulate.A*.3f);
        PoisonImpactPatch.Log(remote ? "remote_gas" : "passive_gas",source is CorrosiveWavePower?"corrosive_wave":"noxious_fumes",
           FormattableString.Invariant($"x={cloud.Position.X:F1} y={cloud.Position.Y:F1} factor={factor:F3} crowded=True"));
    }

    private static bool Upright(Transform2D t) => t.IsFinite() && t.X.X > 0 && t.Y.Y > 0 &&
        Mathf.IsZeroApprox(t.X.Y) && Mathf.IsZeroApprox(t.Y.X) && t.Determinant() > .000001f;

    // Design pixels in CombatVfxContainer. Never stretch out of the viewport
    // or into a neighbour. Hitbox bottom also anchors the native health display.
    private static bool Footprint(NCombatRoom room, NCreature model, Control layer, bool crowded,
        out Rect2 box, out Vector2 foot, out Vector2 size)
    {
        box = default;
        foot = size = default;
        var canvas = layer.GetGlobalTransformWithCanvas();
        if (!Upright(canvas) || !Live(model.Hitbox) || model.Hitbox.GetViewport() != layer.GetViewport()) return false;
        var inverse = canvas.AffineInverse();
        var local = inverse * model.Hitbox.GetGlobalTransformWithCanvas();
        if (!Upright(local)) return false;
        box = local * new Rect2(Vector2.Zero, model.Hitbox.Size);
        if (!box.IsFinite() || !box.HasArea()) return false;
        var screen = (inverse * layer.GetViewport().GetVisibleRect()).Grow(-8);
        foot = new Vector2(box.GetCenter().X, box.End.Y - Mathf.Clamp(box.Size.Y * .06f, 12f, 20f));
        if (!screen.HasPoint(foot)) return false;
        float height = Mathf.Min(crowded ? 72 : 93, Mathf.Min(box.Size.Y * .38f, foot.Y - screen.Position.Y));
        float half = Mathf.Min(crowded ? 118 : 176, box.Size.X * .475f);
        half = Mathf.Min(half, Mathf.Min(foot.X - screen.Position.X, screen.End.X - foot.X));
        foreach (var other in room.CreatureNodes)
        {
            if (other == model || !Live(other) || !other.IsVisibleInTree()) continue;
            var hit = other.Hitbox;
            if (!Live(hit) || hit.GetViewport() != layer.GetViewport()) return false;
            var zone = (inverse * hit.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero, hit.Size)).Grow(10);
            if (!zone.IsFinite()) return false;
            if (zone.End.Y < foot.Y - height || zone.Position.Y > foot.Y) continue;
            half = Mathf.Min(half, Mathf.Max(foot.X - zone.End.X, zone.Position.X - foot.X));
        }
        if (half < 32 || height < 23) return false;
        size = new Vector2(half * 2, height);
        return true;
    }

    internal static bool Spawn(NCreature model, PassiveDoseScope.Claim dose, int delta)
    {
        if ((int)GeminiSilentConfig.EffectQuality is not (1 or 2) || dose.Source is not CorrosiveWavePower || delta <= 0 || dose.Power.Amount <= 0 ||
            !ReferenceEquals(dose.Power.Owner, model.Entity) || !Eligible(dose.Source, model.Entity) ||
            NCombatRoom.Instance is not {} room || !Live(model) || !model.IsVisibleInTree() ||
            room.GetCreatureNode(model.Entity) != model || room.CombatVfxContainer is not {} layer ||
            !Live(layer) || !layer.IsNodeReady() || !layer.IsVisibleInTree()) return false;
        var state = model.Entity.CombatState!;
        bool crowded = state.Enemies.Count > 1 || state.Players.Count > 1;
        var draw = Draws.GetValue(dose.Stamp, static _ => new Draw());
        if (!draw.Seen.Add(model.Entity)) return false;
        if (!Footprint(room, model, layer, crowded, out var box, out var foot, out var size))
        {
            PoisonImpactPatch.Log("fallback", "corrosive_wave", "footprint");
            return false;
        }
        if (!draw.LookedUp)
        {
            draw.LookedUp = true;
            if (ResourceLoader.Exists(Script)) draw.Script = ResourceLoader.Load<GDScript>(Script);
        }
        if (draw.Script is not {} script || !GodotObject.IsInstanceValid(script) || !script.CanInstantiate()) return false;
        int tier = (int)GeminiSilentConfig.EffectQuality;
        var node = new Node2D { Name = "HakimiTide", Position = foot };
        bool done = false;
        try
        {
            node.SetScript(script);
            if (!node.HasMethod(Setup)) return false;
            layer.AddChild(node);
            if (!Live(node) || node.GetParent() != layer) return false;
            using var ready = node.Call(Setup, size.X, size.Y, tier, delta, crowded);
            if (ready.VariantType != Variant.Type.Bool || !ready.AsBool() || !Live(node) ||
                node.GetParent() != layer || !node.IsVisibleInTree()) return false;
            done = true;
            PoisonImpactPatch.Log("tide", "corrosive_wave", FormattableString.Invariant(
                $"x={foot.X:F2} y={foot.Y:F2} w={size.X:F2} h={size.Y:F2} ground={box.End.Y:F2} lift={box.End.Y-foot.Y:F2} box_w={box.Size.X:F2} box_h={box.Size.Y:F2} delta={delta} q={tier} crowded={crowded}"));

            return true;
        }
        finally
        {
            if (!done && GodotObject.IsInstanceValid(node) && !node.IsQueuedForDeletion())
            {
                node.Visible = false;
                if (node.IsInsideTree()) node.QueueFree(); else node.Free();
            }
        }
    }
}
