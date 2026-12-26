using System;
using System.Reflection;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Cards.Holders;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Nodes.Vfx.Ui;

namespace GeminiSilent.Patches;

/// <summary>
/// Skin the local Silent's newly instantiated flying card effect when it enters
/// the tree. The game still owns motion, timing, particle count, fading and cleanup.
/// </summary>
[HarmonyPatch]
public static class CardTrailPatch
{
    private const string SilentTrail = "res://scenes/vfx/card_trail_silent.tscn";

    // The shuffle Control has no card model. v0.115 stores the destination pile
    // before _Ready calls Create. If this field disappears, keep the vanilla effect.
    private static readonly FieldInfo? ShuffleTarget =
        AccessTools.Field(typeof(NCardFlyShuffleVfx), "_targetPile");

    private static bool IsLocalShufflePile(CardPile target, Player? player)
    {
        if (!CreatureVisualsPatch.IsLocalSilentOwner(player) || player?.PlayerCombatState is not { } state)
            return false;
        return ReferenceEquals(target, state.DrawPile) || ReferenceEquals(target, state.DiscardPile);
    }

    private static bool IsLocalSource(Control card)
    {
        if (card is NCard node)
            return node.Model is { IsCanonical: false } model && CreatureVisualsPatch.IsLocalSilentOwner(model.Owner);

        if (card is not NCardFlyShuffleVfx || ShuffleTarget?.GetValue(card) is not CardPile pile)
            return false;
        var room = NCombatRoom.Instance;
        if (!Live(room)) return false;
        foreach (var creature in room!.CreatureNodes)
            if (Live(creature) && IsLocalShufflePile(pile, creature.Entity?.Player)) return true;
        return false;
    }

    private static bool Live(Node? node) =>
        node != null && GodotObject.IsInstanceValid(node) && !node.IsQueuedForDeletion();

    // A third-party generic prefix on Create can no longer be rebound when
    // Harmony rebuilds that factory. Style the live instance instead. A
    // suppressed trail has no node and stays suppressed.
    private static readonly FieldInfo? FollowedControl =
        AccessTools.Field(typeof(NCardTrailVfx), "_nodeToFollow");

    [HarmonyPostfix]
    [HarmonyPatch(typeof(NCardTrailVfx), nameof(NCardTrailVfx._Ready))]
    public static void AfterTrailReady(NCardTrailVfx __instance)
    {
        if (!GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableCardFrame) return;
        try
        {
            if (!Live(__instance) ||
                !string.Equals(__instance.SceneFilePath, SilentTrail, StringComparison.Ordinal) ||
                FollowedControl?.GetValue(__instance) is not Control card ||
                !Live(card) || !IsLocalSource(card)) return;
            if (ApplyPalette(__instance) && TraceTrail)
                GD.Print($"[{ModEntry.ModId}] Styled local Silent trail after Ready.");
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Card trail styling skipped: {ex.Message}");
        }
    }

    private static readonly bool TraceTrail =
        System.Environment.GetEnvironmentVariable("GS_TRAIL_TRACE") == "1";

    // The additive material is shared by many unrelated effects. It has no tint.
    // Only modify node-local colors and private gradients, preserving source alpha.
    // Masks are local to one short-lived combat trail. Use visible intent ink
    // and each target's number lane, never a fixed resolution or player index.
    // The card, pile tween and shared materials remain under game control.
    private const string TrailMask = """
        shader_type canvas_item;
        render_mode blend_add;
        uniform int region_count;
        uniform vec4 regions[8];
        void fragment() {
            float fade = 1.0;
            for (int i = 0; i < region_count; ++i) {
                vec4 box = regions[i];
                vec2 d = max(box.xy - SCREEN_UV, SCREEN_UV - box.zw);
                fade = min(fade, smoothstep(0.0, 0.022, max(d.x, d.y)));
            }
            COLOR.a *= fade;
        }
        """;

    private static Shader? _trailShader;

    private static ShaderMaterial NewMask()
    {
        if (_trailShader == null || !GodotObject.IsInstanceValid(_trailShader))
            _trailShader = new Shader { Code = TrailMask };
        return new ShaderMaterial { Shader = _trailShader };
    }

    // The first local discard needs three Canvas primitive types. Draw only
    // small synthetic shapes in the isolated preload viewport.
    internal static void PrepareMask(SubViewport view, int pass)
    {
        if (!GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableCardFrame) return;
        var mask = NewMask();
        if (pass == 0)
            view.AddChild(new Line2D {
                Points = new Vector2[] { new(4, 4), new(20, 20) }, Width = 3, Material = mask
            });
        else if (pass == 1)
            view.AddChild(new Sprite2D {
                Texture = new GradientTexture2D { Width = 8, Height = 8 },
                Position = new Vector2(24, 24), Material = mask
            });
        else
            view.AddChild(new CpuParticles2D {
                Amount = 2, Lifetime = .15, UseFixedSeed = true, Seed = 17, OneShot = true,
                Explosiveness = 1, Position = new Vector2(24, 24), Gravity = Vector2.Zero,
                Texture = new GradientTexture2D { Width = 8, Height = 8 }, Material = mask, Emitting = true
            });
    }

    private static void ProtectReadout(Node root, params CanvasItem[] items)
    {
        var room = NCombatRoom.Instance;
        if (!Live(room) || !root.IsInsideTree()) return;
        var viewport = root.GetViewport();
        var size = viewport.GetVisibleRect().Size;
        if (size.X <= 0 || size.Y <= 0) return;
        int used = 0;
        var regions = new Vector4[8];
        foreach (var enemy in room!.CreatureNodes)
        {
            if (used == regions.Length) break;
            if (!Live(enemy) || !enemy.IsVisibleInTree() || enemy.Entity is not { IsEnemy: true, IsAlive: true } ||
                enemy.GetViewport() != viewport) continue;
            var layer = room.CombatVfxContainer;
            if (!Live(layer)) continue;
            var transform = layer.GetGlobalTransformWithCanvas();
            var scale = transform.X.Length();
            var center = transform * enemy.VfxSpawnPosition;
            var rect = new Rect2(center - new Vector2(100, 300) * scale, new Vector2(200, 330) * scale);
            var group = enemy.IntentContainer;
            if (Live(group) && group.IsVisibleInTree())
            {
                for (int i = 0; i < group.GetChildCount(); i++)
                {
                    if (group.GetChild(i) is not NIntent intent || !Live(intent) || !intent.IsVisibleInTree()) continue;
                    var text = intent.GetNodeOrNull<RichTextLabel>("%Value");
                    var icon = intent.GetNodeOrNull<Sprite2D>("%Intent");
                    if (Live(text) && text!.IsVisibleInTree())
                        rect = rect.Merge(text.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero, text.Size));
                    if (Live(icon) && icon!.IsVisibleInTree())
                        rect = rect.Merge(icon.GetGlobalTransformWithCanvas() * icon.GetRect());
                }
            }
            rect = rect.Grow(18 * scale);
            if (!rect.IsFinite() || rect.Size.X > size.X * 0.55f || rect.Size.Y > size.Y * 0.76f) continue;
            var min = rect.Position / size;
            var max = rect.End / size;
            regions[used++] = new Vector4(min.X, min.Y, max.X, max.Y);
        }
        if (used == 0) return;
        var veil = NewMask();
        veil.SetShaderParameter("regions", regions);
        veil.SetShaderParameter("region_count", used);
        int masked = 0;
        foreach (var item in items)
        {
            if (!Live(item) || item.Material is not CanvasItemMaterial { BlendMode: CanvasItemMaterial.BlendModeEnum.Add }) continue;
            item.Material = veil;
            masked++;
        }
        if (TraceTrail) GD.Print($"[{ModEntry.ModId}] Readout protection regions={used} masked={masked} first={regions[0]}.");
    }


    private static bool ApplyPalette(Node root)
    {
        var outer = root.GetNodeOrNull<Line2D>("Trails/OuterTrail");
        var inner = root.GetNodeOrNull<Line2D>("Trails/InnerTrail");
        var halo = root.GetNodeOrNull<Sprite2D>("Sprites/Sprite2D2");
        var core = root.GetNodeOrNull<Sprite2D>("Sprites/Sprite2D3");
        var dust = root.GetNodeOrNull<CpuParticles2D>("Sprites/BigSparks");
        var stars = root.GetNodeOrNull<CpuParticles2D>("Sprites/LittleSparks");
        if (!Live(outer) || !Live(inner) || !Live(halo) || !Live(core) || !Live(dust) || !Live(stars)) return false;

        var violet = TintRamp(dust!.ColorRamp, new Color(0.88f, 0.48f, 1f), new Color(0.32f, 0.23f, 0.92f));
        var white = TintRamp(stars!.ColorRamp, Colors.White, new Color(0.84f, 0.79f, 1f));
        if (violet == null || white == null) return false;

        // Both lines already carry neutral opacity gradients. The wider violet
        // edge and narrower lilac core blend as the two widths change along the path.
        outer!.Modulate = new Color(0.40f, 0.14f, 0.92f, outer.Modulate.A);
        inner!.Modulate = new Color(0.88f, 0.53f, 1f, inner.Modulate.A);
        halo!.Modulate = new Color(0.46f, 0.15f, 0.96f, halo.Modulate.A);
        core!.Modulate = new Color(0.86f, 0.59f, 1f, core.Modulate.A);
        dust.ColorRamp = violet;
        stars.ColorRamp = white;
        ProtectReadout(root, outer, inner, halo, core, dust, stars);

        // Enlarge only the existing white starbursts. Low and effects-off keep
        // the native footprint. Never create emitters or reset a particle system.
        if (GeminiSilentConfig.EnableExtendedCombatVfx && GeminiSilentConfig.EffectQuality != QualityPreset.Low)
        {
            var gain = GeminiSilentConfig.EffectQuality == QualityPreset.High ? 2.3f : 1.65f;
            stars.ScaleAmountMax *= gain;
            stars.ScaleAmountMin *= gain;
        }
        return true;
    }

    // Ordinary draws do not use NCardTrailVfx. Pair the draw-pile transition
    // with the real Add callback, excluding re-selection and cancelled plays.
    // A cancelled tween cannot keep the card alive or dispatch another trail.
    private static readonly ConditionalWeakTable<NCard, Tween> Drawing = new();

    // A cancelled draw may skip NPlayerHand.Add. The pool keeps the key alive.
    internal static void ForgetPooledDraw(NCard card) => Drawing.Remove(card);

    private static bool DrawEnabled => GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableCardFrame &&
        GeminiSilentConfig.EnableExtendedCombatVfx && GeminiSilentConfig.EffectQuality != QualityPreset.Low;

    [HarmonyPostfix]
    [HarmonyPatch(typeof(CardPileCmd), "AppendPileLerpTween", typeof(Tween), typeof(NCard), typeof(PileType), typeof(PileType?))]
    private static void TrackDraw(Tween? tween, NCard cardNode, PileType typePile, PileType? oldPile)
    {
        if (typePile != PileType.Hand || oldPile != PileType.Draw || tween == null || !DrawEnabled) return;
        try
        {
            if (Live(cardNode) && IsLocalSource(cardNode)) Drawing.AddOrUpdate(cardNode, tween);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Draw tracking skipped: {ex.Message}");
        }
    }

    [HarmonyPostfix]
    [HarmonyPatch(typeof(NPlayerHand), nameof(NPlayerHand.Add), typeof(NCard), typeof(int))]
    private static void AfterDraw(NPlayerHand __instance, NCard card, NHandCardHolder? __result)
    {
        if (card == null || !Drawing.TryGetValue(card, out var motion)) return;
        Drawing.Remove(card);
        try
        {
            if (!DrawEnabled || !GodotObject.IsInstanceValid(motion) || !motion.IsRunning() ||
                !Live(card) || !IsLocalSource(card) || !Live(__result) || __result!.CardNode != card ||
                __instance.IsInCardSelection || __result.GetParent() != __instance.CardHolderContainer ||
                !__result.IsVisibleInTree()) return;
            StartRibbon(__instance.CardHolderContainer, __result);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Draw ribbon skipped: {ex.Message}");
        }
    }

    // A single non-interactive canvas behind all holders. Internal children are
    // invisible to the hand's holder enumeration and layout. This tween never
    // touches the game tween, the card, its hitbox or its playable highlights.
    private static void StartRibbon(Control container, NHandCardHolder holder)
    {
        var origin = holder.Position;
        var high = GeminiSilentConfig.EffectQuality == QualityPreset.High;
        var seed = (int)(holder.GetInstanceId() % 7);
        var ribbon = new Node2D
        {
            Name = $"HakimiDrawTrail{holder.GetInstanceId()}",
            ShowBehindParent = true,
            Material = new CanvasItemMaterial { BlendMode = CanvasItemMaterial.BlendModeEnum.Add }
        };
        float elapsed = 0;
        void Paint()
        {
            if (!Live(holder) || holder.GetParent() != container || !holder.IsVisibleInTree()) return;
            var delta = holder.Position - origin;
            var distance = delta.Length();
            if (distance < 48f) return;
            var direction = delta / distance;
            var side = direction.Orthogonal();
            var head = holder.Position - direction * 32f;
            var tail = head - direction * Mathf.Min(distance - 32f, high ? 290f : 220f);
            var fade = Mathf.Min(1f, (1f - elapsed) * 2.4f);
            // Several draws can follow the same path during the opening deal.
            var glow = fade / Mathf.Sqrt(Mathf.Max(1, container.GetChildCount()));
            Beam(ribbon, tail, head, side * 33f, new Color(0.43f, 0.14f, 1f, glow * 0.40f));
            Beam(ribbon, tail.Lerp(head, 0.09f), head, side * 16f, new Color(0.65f, 0.30f, 1f, glow * 0.68f));
            Beam(ribbon, tail.Lerp(head, 0.18f), head, side * 5f, new Color(0.91f, 0.56f, 1f, glow * 0.92f));

            for (int i = 0; i < (high ? 3 : 2); i++)
            {
                float phase = (seed + 3 * i) * 1.8f + 7f * elapsed;
                var point = tail.Lerp(head, 0.14f + 0.22f * i) + side * (23f * Mathf.Sin(phase * 0.55f));
                float radius = 4.5f + 2.5f * Mathf.Sin(phase);
                var white = new Color(1f, 1f, 1f, fade * 0.92f);
                var x = Vector2.Right * radius;
                var y = Vector2.Down * radius * 1.35f;
                ribbon.DrawCircle(point, radius * 0.8f, new Color(0.76f, 0.42f, 1f, fade * 0.27f));
                Glint(ribbon, point, x, y * 0.19f, white);
                Glint(ribbon, point, y, x * 0.26f, white);
            }
        }
        void Tick(float t)
        {
            if (!DrawEnabled || !Live(holder) || holder.GetParent() != container ||
                holder.Position.DistanceSquaredTo(holder.TargetPosition) < 36f * 36f)
            {
                ribbon.QueueFree();
                return;
            }
            elapsed = t;
            ribbon.QueueRedraw();
        }
        void Disconnect()
        {
            ribbon.Draw -= Paint;
            ribbon.TreeExiting -= Disconnect;
        }
        try
        {
            container.AddChild(ribbon, false, Node.InternalMode.Front);
            ribbon.Draw += Paint;
            ribbon.TreeExiting += Disconnect;
            var tween = ribbon.CreateTween();
            tween.TweenMethod(Callable.From<float>(Tick), 0f, 1f, high ? 0.28 : 0.22);
            tween.TweenCallback(Callable.From(ribbon.QueueFree));
        }
        catch
        {
            ribbon.QueueFree();
            throw;
        }
    }

    // Stack spans keep the dynamic vertices off the managed heap.
    private static void Beam(Node2D node, Vector2 tail, Vector2 head, Vector2 edge, Color tint) =>
        node.DrawPrimitive(stackalloc Vector2[] { tail, head + edge, head - edge },
            stackalloc Color[] { new Color(tint, 0f), tint, tint }, ReadOnlySpan<Vector2>.Empty, null);

    private static void Glint(Node2D node, Vector2 center, Vector2 axis, Vector2 edge, Color tint) =>
        node.DrawPrimitive(stackalloc Vector2[] { center - axis, center + edge, center + axis, center - edge },
            stackalloc Color[] { tint, tint, tint, tint }, ReadOnlySpan<Vector2>.Empty, null);

    private static Gradient? TintRamp(Gradient? source, Color start, Color end)
    {
        if (source == null || !GodotObject.IsInstanceValid(source) ||
            source.Duplicate() is not Gradient copy) return null;
        for (var i = 0; i < copy.GetPointCount(); i++)
        {
            var tint = start.Lerp(end, copy.GetOffset(i));
            tint.A = copy.GetColor(i).A;
            copy.SetColor(i, tint);
        }
        return copy;
    }
}
