using System;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Models.Powers;

namespace GeminiSilent.Patches;

[HarmonyPatch(typeof(NShivThrowVfx), nameof(NShivThrowVfx.Create),
    new[] { typeof(Creature), typeof(Creature), typeof(Color) })]
internal static class ShivFlightPatch
{
    [HarmonyPostfix]
    private static void Resolve(Creature __0, Creature? __1, NShivThrowVfx? __result)
    {
        try
        {
            if (__result == null || !GodotObject.IsInstanceValid(__result) ||
                __result.SceneFilePath != "res://scenes/vfx/vfx_shiv_throw.tscn" ||
                __0 == null || __1 == null || !GeminiSilentConfig.PresentationEnabled ||
                !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnableCardDirector ||
                !CreatureVisualsPatch.IsLocalSilentOwner(__0.Player)) return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(__0);
            if (director == null || !director.HasMethod("is_shiv_pose_locked") ||
                !director.Call("is_shiv_pose_locked").AsBool()) return;

            if (director.Get("_spine_sprite").AsGodotObject() is not Node sprite ||
                !GodotObject.IsInstanceValid(sprite) || !sprite.GetMeta("hakimi_shiv_single", false).AsBool()) return;
            var room = NCombatRoom.Instance;
            var source = room?.GetCreatureNode(__0);
            if (source == null || !GodotObject.IsInstanceValid(source)) return;
            float range = source.VfxSpawnPosition.DistanceTo(__result.Position);
            if (!float.IsFinite(range) || range < 1) return;

            // Only replace the two lists on this newly created instance. Never
            // clear a shared material or interfere with the native lifetime,
            // shake, completion task, damage or the visual for anyone else.
            var trail = __result.Get("_throwParticles");
            if (trail.VariantType != Variant.Type.Array || trail.AsGodotArray().Count != 2) return;
            var impact = __result.Get("_impactParticles");
            if (impact.VariantType != Variant.Type.Array || impact.AsGodotArray().Count != 4) return;
            bool venom = GeminiSilentConfig.EnablePersistentStatusAuras &&
                __0.GetPower<EnvenomPower>() is { Amount: > 0 };
            var token = MakeTrail(range, venom);
            var empty = new Godot.Collections.Array<GpuParticles2D>();
            __result.AddChild(token);
            __result.Set("_impactParticles", empty);
            __result.Set("_throwParticles", empty);
            sprite.SetMeta("hakimi_shiv_flight", true);
            PoisonImpactPatch.Log("flight", "shiv");
        }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Shiv art skipped: {ex.Message}"); }
    }

    // The throw scene's local origin is the victim and its +X axis is
    // the direction of travel. Carry the highlights of the wrist blade
    // into a short tapered edge. Keep the flash below the damage text.
    private static Node2D MakeTrail(float range, bool venom)
    {
        var token = new Node2D { Name = "HakimiShivEdge" };
        var run = Mathf.Clamp(range - 134f, range * .35f, range * .94f);
        float unit = Mathf.Clamp(range / 520f, .49f, 1f);
        float width = Mathf.Min(234, run * .80f);
        var blade = new Node2D { Position = new Vector2(-run, 0), Scale = new Vector2(1, unit) };
        var flash = new Node2D { Scale = Vector2.One * .04f, Visible = false };
        token.AddChild(blade);
        token.AddChild(flash);
        var ice = new Color(venom ? "8ff4df" : "aceaff");
        var violet = new Color(venom ? "458baf" : "8862d7");
        var pearl = new Color("fff5fa");
        var rose = new Color("f1afe7");
        Facet(blade, new Color(violet, .42f), new(-width, -3), new(-37, -12), new(6, 0), new(-37, 12));
        Facet(blade, new Color(rose, .70f), new(-width * .84f, 9), new(-22, 5), new(-16, 7));
        Facet(blade, new Color(ice, .85f), new(-width, -6), new(-39, -9), new(-17, -5));
        Facet(blade, ice, new(-width * .81f, 0), new(-41, -7), new(14, 0), new(-41, 6));
        Facet(blade, pearl, new(-width * .76f, 0), new(-41, -5), new(14, 0));
        Facet(blade, violet, new(-75, 1), new(-42, 6), new(14, 0));
        Star(blade, new Vector2(-49, 0), 12, pearl);
        Facet(flash, violet, new(-46, 22), new(-7, -11), new(49, -22), new(4, 10));
        Facet(flash, ice, new(-45, 20), new(-4, -6), new(60, -27), new(0, 6));
        Star(flash, Vector2.Zero, 22, pearl);
        Star(flash, new Vector2(-28, -11), 7, rose);
        Star(flash, new Vector2(31, 9), 6, ice);

        token.Ready += () =>
        {
            var tw = token.CreateTween().SetParallel();
            tw.TweenProperty(blade, "position:x", 0f, .134);
            tw.TweenProperty(blade, "scale:x", .14f, .046).SetDelay(.102);
            tw.TweenProperty(blade, "modulate:a", 0f, .045).SetDelay(.109);
            tw.TweenCallback(Callable.From(flash.Show)).SetDelay(.117);
            tw.TweenProperty(flash, "scale", Vector2.One * unit, .066).SetDelay(.117)
                .SetTrans(Tween.TransitionType.Quad).SetEase(Tween.EaseType.Out);
            tw.TweenProperty(flash, "modulate:a", 0f, .128).SetDelay(.17);
            tw.Chain().TweenCallback(Callable.From(token.QueueFree));
        };
        return token;
    }

    private static void Star(Node2D parent, Vector2 center, float r, Color color)
    {
        var shape = new Vector2[8];
        for (int i = 0; i < shape.Length; i++)
            shape[i] = center + Vector2.Right.Rotated(.26f + i * Mathf.Pi / 4) * (r * (i % 2 == 0 ? 1 : .29f));
        Facet(parent, color, shape);
    }

    private static void Facet(Node2D parent, Color color, params Vector2[] points) =>
        parent.AddChild(new Polygon2D { Polygon = points, Color = color });
}
