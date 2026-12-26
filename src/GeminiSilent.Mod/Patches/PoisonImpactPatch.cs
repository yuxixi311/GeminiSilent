using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Threading;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Nodes.Vfx.Ui;

namespace GeminiSilent.Patches;

// A stamp follows only this invocation of the card, including its awaits. Never
// infer ownership from elapsed time, global last-card state or a creature's color.
[HarmonyPatch]
internal static class PoisonCardScope
{
    internal sealed class Play(CardPlay card, string kind)
    {
        internal readonly CardPlay Card = card;
        internal readonly string Kind = kind;
        internal readonly HashSet<Creature> Replaced = new(ReferenceEqualityComparer.Instance);
    }

    private static readonly AsyncLocal<Play?> Here = new();
    internal static Play? Current => Here.Value;

    [HarmonyTargetMethods]
    private static IEnumerable<MethodBase> Targets()
    {
        foreach (var type in new[] { typeof(DeadlyPoison), typeof(Haze), typeof(Snakebite), typeof(Shiv) })
            yield return AccessTools.DeclaredMethod(type, "OnPlay", new[] { typeof(PlayerChoiceContext), typeof(CardPlay) });
    }

    [HarmonyPrefix]
    private static void Enter(CardModel __instance, CardPlay cardPlay, out Play? __state)
    {
        __state = Here.Value;
        Here.Value = null;
        try
        {
            if (cardPlay == null || !ReferenceEquals(cardPlay.Card, __instance)
                || !ReferenceEquals(cardPlay.Player, __instance.Owner) || !PoisonImpactPatch.Local(cardPlay)) return;
            string? kind = __instance switch { DeadlyPoison => "deadly_poison", Haze => "haze", Snakebite => "snakebite",
                Shiv when ShivStrikePatch.Watching(cardPlay) => "envenom_shiv", _ => null };
            if (kind == null) return;
            Here.Value = new Play(cardPlay, kind);
            PoisonImpactPatch.Log("scope", kind);
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    [HarmonyFinalizer]
    private static void Leave(Play? __state) => Here.Value = __state;
}

// A power can be added or stacked and may have a different historical applier.
// Inspect only the current call's arguments. Never change its inputs, result or Task.
[HarmonyPatch]
internal static class PoisonApplicationScope
{
    private static readonly AsyncLocal<PowerModel?> Here = new();
    internal static PowerModel? Current => Here.Value;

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

    [HarmonyPrefix]
    private static void Enter(PowerModel power, Creature? applier, CardModel? cardSource, bool silent,
        PlayerChoiceContext choiceContext, out PowerModel? __state)
    {
        __state = Here.Value;
        if (__state != null) Here.Value = null;
        try
        {
            if (silent || PoisonCardScope.Current is not { } play
                || (power is not PoisonPower && !(power is WeakPower && play.Card.Card is Haze))
                || !ReferenceEquals(applier, play.Card.Player.Creature)) return;
            if (play.Card.Card is Shiv)
            {
                // Envenom omits cardSource. Require the exact nested OnPlay and
                // AfterDamageGiven invocations, context, creature and power instead.
                if (cardSource != null || !ShivStrikePatch.DoseMatches(play, choiceContext)) return;
            }
            else if (!ReferenceEquals(cardSource, play.Card.Card)
                     || (play.Replaced.Count == 0 && !PoisonImpactPatch.NativeTitle(play.Card))) return;
            Here.Value = power;
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }

    [HarmonyFinalizer]
    private static void Leave(PowerModel? __state)
    {
        if (!ReferenceEquals(Here.Value, __state)) Here.Value = __state;
    }
}

[HarmonyPatch]
internal static class PoisonImpactPatch
{
    private const string Script = "res://gemini_silent/scripts/hakimi_poison_impact.gd";
    private const string Setup = "setup_poison_impact";
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_POISON_TRACE") == "1"
                                     || System.Environment.GetEnvironmentVariable("GS_PRISM_TRACE") == "1";

    internal static void Log(string stage, string kind, string details = "")
    {
        if (Trace) GD.Print($"GS_POISON stage={stage} kind={kind} {details}");
    }
    internal static void Fail(Exception ex) =>
        Log("fallback", PoisonCardScope.Current?.Kind ?? "none", ex.GetType().Name);

    internal static bool Allows(bool mod, bool skeleton, bool director, bool vfx, bool local, int tier)
        => mod && skeleton && director && vfx && local && tier is 1 or 2;

    // Low retains the original artwork. Move pre-existing indicators out
    // of the way without opting into custom hits or persistent body effects.
    internal static bool CanArrange(bool mod, bool skeleton, bool director, bool vfx, bool local, int tier)
        => Allows(mod, skeleton, director, vfx, local, tier)
           || (tier == 0 && mod && skeleton && director && vfx && local &&
               GeminiSilentConfig.EnablePersistentStatusAuras);

    internal static bool NativeTitle(CardPlay play) =>
        (int)GeminiSilentConfig.EffectQuality == 0 && play.Card is DeadlyPoison &&
        RunManager.Instance.NetService?.Type == NetGameType.Singleplayer &&
        play.Target?.CombatState is { Players.Count: 1, Enemies.Count: 1 } state &&
        ReferenceEquals(state.Enemies[0], play.Target) && ReferenceEquals(state.Players[0],play.Player);

    internal static bool Local(CardPlay play)
    {
        if (((int)GeminiSilentConfig.EffectQuality == 0 && !NativeTitle(play)) ||
            !CanArrange(GeminiSilentConfig.PresentationEnabled, GeminiSilentConfig.EnableSkeleton, GeminiSilentConfig.EnableCardDirector,
                GeminiSilentConfig.EnableExtendedCombatVfx, CreatureVisualsPatch.IsLocalSilentOwner(play.Player),
                (int)GeminiSilentConfig.EffectQuality) || !NGame.IsMainThread() || !CombatManager.Instance.IsInProgress) return false;
        var director = CreatureVisualsPatch.TryFindLocalSilentDirector(play.Player.Creature);
        return Live(director) && director!.IsInsideTree() && director.HasMethod("trigger_card_action_ex");
    }

    private static bool Live(Node? n) => n != null && GodotObject.IsInstanceValid(n) && !n.IsQueuedForDeletion();
    private static bool Match(PoisonCardScope.Play play, Creature? enemy)
        => enemy != null && enemy.IsEnemy && enemy.IsAlive && enemy.CombatState != null &&
           ReferenceEquals(enemy.CombatState, play.Card.Player.Creature.CombatState) &&
           (play.Card.Card is Haze || ReferenceEquals(play.Card.Target, enemy));

    // Convert both sides through the viewport. Size and origin use the same local units.
    internal static bool Bounds(Transform2D toLayer, Vector2 box, out Vector2 origin, out Vector2 size)
    {
        origin = toLayer * (box * new Vector2(0.50f, 0.58f));
        size = new Vector2(toLayer.X.Length() * box.X, toLayer.Y.Length() * box.Y);
        return origin.IsFinite() && size.IsFinite() && size.X > 1 && size.Y > 1 &&
               Math.Abs(toLayer.Determinant()) > 0.000001f;
    }

    // Compile one local helper at a time. Do not invoke it or synthesize
    // damage, cards, target nodes, random draws or gameplay callbacks.
    internal static void PrepareVisual(int pass)
    {
        if (!System.Runtime.CompilerServices.RuntimeFeature.IsDynamicCodeCompiled) return;
        Delegate? visual = pass switch
        {
            0 => (Delegate)Replace,
            1 => (Delegate)Anchor,
            2 => (Delegate)Match,
            3 => (Delegate)Local,
            4 => (Delegate)OffsetTitle,
            _ => null
        };
        if (visual != null)
            System.Runtime.CompilerServices.RuntimeHelpers.PrepareMethod(visual.Method.MethodHandle);
    }

    private static bool Anchor(Control layer, Creature enemy, out Vector2 origin, out Vector2 size)
    {
        origin = size = default;
        var model = NCombatRoom.Instance?.GetCreatureNode(enemy);
        if (!Live(model) || !ReferenceEquals(model!.Entity, enemy) || !model.IsInsideTree()) return false;
        var box = model.Hitbox;
        if (!Live(box) || !box.IsInsideTree() || box.GetViewport() != layer.GetViewport()) return false;
        var canvas = layer.GetGlobalTransformWithCanvas();
        if (Math.Abs(canvas.Determinant()) < 0.000001f) return false;
        return Bounds(canvas.AffineInverse() * box.GetGlobalTransformWithCanvas(), box.Size, out origin, out size);
    }

    private static void Drop(Node2D node)
    {
        if (!Live(node)) return;
        node.Visible = false;
        if (node.IsInsideTree()) node.QueueFree();
        else node.Free();
    }

    // All Haze targets commit together. A failed script, target or ownership check
    // leaves the native pictures visible. No native node is removed or freed.
    private static void Replace(PoisonCardScope.Play play, Control layer, Creature[] enemies, CanvasItem[] native)
    {
        if (!Local(play.Card) || enemies.Length == 0 || play.Replaced.Count != 0 || !Live(layer)
            || layer != NCombatRoom.Instance?.CombatVfxContainer || !layer.IsNodeReady() || !layer.IsVisibleInTree()
            || native.Any(n => !Live(n) || !n.Visible) || !ResourceLoader.Exists(Script))
        {
            Log("fallback", play.Kind, "guard");
            return;
        }

        var script = ResourceLoader.Load<GDScript>(Script);
        if (script == null || !GodotObject.IsInstanceValid(script) || !script.CanInstantiate())
        {
            Log("fallback", play.Kind, "script");
            return;
        }
        var spawned = new List<Node2D>(enemies.Length);
        int hidden = 0;
        bool done = false;
        try
        {
            int q = (int)GeminiSilentConfig.EffectQuality;
            foreach (var target in enemies)
            {
                if (!Match(play, target) || !Anchor(layer, target, out var pos, out var extent)) return;
                var effect = new Node2D { Name = "HakimiPoisonImpact", Position = pos };
                spawned.Add(effect);
                effect.SetScript(script);
                if (!effect.HasMethod(Setup)) return;
                layer.AddChild(effect);
                if (!Live(effect) || effect.GetParent() != layer || !effect.IsInsideTree()) return;
                using var ready = effect.Call(Setup, play.Kind, extent, q);
                if (ready.VariantType != Variant.Type.Bool || !ready.AsBool() || !Live(effect) ||
                    effect.GetParent() != layer || !effect.IsVisibleInTree()) return;
                if (Trace) Log("anchor", play.Kind, FormattableString.Invariant(
                    $"x={pos.X:F2} y={pos.Y:F2} w={extent.X:F2} h={extent.Y:F2} q={q}"));
            }
            if (!Local(play.Card) || native.Any(n => !Live(n) || !n.Visible)) return;
            foreach (var n in native) { n.Visible = false; hidden++; }
            foreach (var target in enemies) play.Replaced.Add(target);
            done = true;
            if (Trace) Log("impact", play.Kind, $"targets={enemies.Length} native={hidden} q={q}");
        }
        finally
        {
            if (!done)
            {
                play.Replaced.Clear();
                for (int i = 0; i < hidden; ++i) if (Live(native[i])) native[i].Visible = true;
                foreach (var n in spawned) Drop(n);
                Log("fallback", play.Kind, "rollback");
            }
        }
    }

    [HarmonyPatch(typeof(NPoisonImpactVfx), nameof(NPoisonImpactVfx.Create), typeof(Creature))]
    [HarmonyPostfix]
    private static void Poison(Creature creature, NPoisonImpactVfx? __result)
    {
        try
        {
            if (PoisonCardScope.Current is not { Kind: "deadly_poison" } play || !Match(play, creature)
                || !Live(__result) || NCombatRoom.Instance?.CombatVfxContainer is not { } layer) return;
            // Keep the native NPoisonImpactVfx and its materials on Low.
            if (NativeTitle(play.Card))
            {
                // This node places its skull above the hit point. Contain the
                // full rise inside the body, including on smaller creatures.
                if (__result is Node2D body && Live(layer) && layer.IsInsideTree() &&
                    body.Scale.IsEqualApprox(Vector2.One) && Mathf.IsZeroApprox(body.Rotation) &&
                    Anchor(layer, creature, out var center, out var size))
                {
                    float factor = Mathf.Min(.35f, Mathf.Min(size.X / 690f, size.Y / 890f));
                    if (factor > .035f)
                    {
                        body.Position = center;
                        body.Scale *= factor;
                        body.Modulate = new Color(body.Modulate, body.Modulate.A * .76f);
                        Log("native_low",play.Kind,FormattableString.Invariant($"x={center.X:F2} y={center.Y:F2} scale={factor:F3}"));
                    }
                }
                return;
            }
            Replace(play, layer, new[] { creature }, new CanvasItem[] { __result! });
        }
        catch (Exception ex) { Fail(ex); }
    }

    private sealed record Batch(PoisonCardScope.Play Play, Control Layer, int First, Creature[] Enemies);

    [HarmonyPatch(typeof(Haze), "SpawnVfx")]
    [HarmonyPrefix]
    private static void BeforeMist(Haze __instance, out Batch? __state)
    {
        __state = null;
        try
        {
            if (PoisonCardScope.Current is not { Kind: "haze" } play || !ReferenceEquals(play.Card.Card, __instance)
                || !Local(play.Card) || NCombatRoom.Instance?.CombatVfxContainer is not { } layer || !Live(layer)) return;
            var enemies = play.Card.Player.Creature.CombatState?.HittableEnemies;
            if (enemies is { Count: > 0 }) __state = new Batch(play, layer, layer.GetChildCount(), enemies.ToArray());
        }
        catch (Exception ex) { Fail(ex); }
    }

    [HarmonyPatch(typeof(Haze), "SpawnVfx")]
    [HarmonyPostfix]
    private static void AfterMist(Batch? __state)
    {
        try
        {
            if (__state is not { } b || !Live(b.Layer) || b.Layer.GetChildCount() != b.First + 1 + b.Enemies.Length
                || b.Layer.GetChild(b.First) is not NSmokyVignetteVfx vignette) return;
            var native = new CanvasItem[b.Enemies.Length + 1];
            native[0] = vignette;
            for (int i = 1; i < native.Length; ++i)
            {
                if (b.Layer.GetChild(b.First + i) is not NSmokePuffVfx puff) return;
                native[i] = puff;
            }
            Replace(b.Play, b.Layer, b.Enemies, native);
        }
        catch (Exception ex) { Fail(ex); }
    }

    [HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayOnCreatureCenter))]
    [HarmonyPrefix]
    private static void BeforeBite(Creature target, string path, out Batch? __state)
    {
        __state = null;
        try
        {
            if (path != "vfx/vfx_bite" || PoisonCardScope.Current is not { Kind: "snakebite" } play
                || !Match(play, target) || !Local(play.Card) || target.GetVfxContainer() is not { } layer
                || !Live(layer) || layer != NCombatRoom.Instance?.CombatVfxContainer) return;
            __state = new Batch(play, layer, layer.GetChildCount(), new[] { target });
        }
        catch (Exception ex) { Fail(ex); }
    }

    [HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayOnCreatureCenter))]
    [HarmonyPostfix]
    private static void AfterBite(Batch? __state)
    {
        try
        {
            if (__state is not { } b || !Live(b.Layer) || b.Layer.GetChildCount() != b.First + 1 ||
                b.Layer.GetChild(b.First) is not Node2D bite || bite.SceneFilePath != "res://scenes/vfx/vfx_bite.tscn") return;
            Replace(b.Play, b.Layer, b.Enemies, new CanvasItem[] { bite });
        }
        catch (Exception ex) { Fail(ex); }
    }


    // The native label animates only position:y and alpha. Inspect its laid-out
    // horizontal extent once, in the same viewport coordinates as the intent.
    internal static bool CanOffset(Rect2 text, Rect2 intent, Rect2 viewport, float scale, float dx)
    {
        if (!text.Position.IsFinite() || !text.Size.IsFinite() || !intent.Position.IsFinite()
            || !intent.Size.IsFinite() || !text.HasArea() || !intent.HasArea() ||
            !float.IsFinite(scale) || scale <= 0) return false;
        var travel = new Rect2(text.Position, text.Size + new Vector2(0, 100 * scale));
        var protectedArea = intent.Grow(10 * scale);
        var shifted = new Rect2(travel.Position + new Vector2(dx * scale, 0), travel.Size);
        return travel.Intersects(protectedArea) && !shifted.Intersects(protectedArea)
               && viewport.Grow(-8 * scale).Encloses(shifted);
    }

    private static void OffsetTitle(NPowerAppliedVfx effect, PoisonCardScope.Play play, Creature target, bool weak)
    {
        try
        {
            if (!Live(effect) || !effect.IsInsideTree() || !Local(play.Card) || !Match(play, target)
                || RunManager.Instance.NetService?.Type != NetGameType.Singleplayer ||
                target.CombatState is not { } state || state.Players.Count != 1 ||
                state.Enemies.Count != 1 || !ReferenceEquals(state.Enemies[0], target)) return;
            var room = NCombatRoom.Instance;
            var enemy = room?.GetCreatureNode(target);
            if (!Live(enemy) || effect.GetParent() != room!.CombatVfxContainer) return;
            var group = enemy!.IntentContainer;
            if (!Live(group) || !group.IsVisibleInTree() || group.Modulate.A <= 0 ||
                group.GetChildCount() != 1 || group.GetChild(0) is not NIntent intent || !intent.IsVisibleInTree()) return;
            var number = intent.GetNodeOrNull<RichTextLabel>("%Value");
            var symbol = intent.GetNodeOrNull<Sprite2D>("%Intent");
            var text = effect.GetNodeOrNull<Label>("Label");
            if (!Live(number) || !number!.IsVisibleInTree() || number.Modulate.A <= 0 ||
                string.IsNullOrWhiteSpace(number.Text) || !Live(text) || !text!.IsVisibleInTree() ||
                string.IsNullOrWhiteSpace(text.Text) || text.GetLineCount() > 1 ||
                number.GetViewport() != text.GetViewport()) return;
            var obstacle = number.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero, number.Size);
            if (Live(symbol) && symbol!.IsVisibleInTree())
                obstacle = obstacle.Merge(symbol.GetGlobalTransformWithCanvas() * symbol.GetRect());
            var tx = effect.GetGlobalTransformWithCanvas();
            if (Math.Abs(tx.X.Y) > 0.001f || Math.Abs(tx.X.X - tx.Y.Y) > 0.001f) return;
            var font = text.GetThemeFont("font");
            int fontSize = text.GetThemeFontSize("font_size");
            if (font == null || fontSize <= 0) return;
            var ink = font.GetStringSize(text.Text, HorizontalAlignment.Left, -1, fontSize);
            var center = (text.GetGlobalTransformWithCanvas() * (text.Size * 0.5f));
            var glyphs = new Rect2(center - ink * (tx.X.X * 0.5f), ink * tx.X.X);
            int dx = weak ? 126 : -126;
            bool move = CanOffset(glyphs, obstacle, text.GetViewport().GetVisibleRect(), tx.X.X, dx);
            if (move)
            {
                text.Position += new Vector2(dx, 0);
                // Follow the matching title, leaving the center clear. The
                // label, intent, shared particle material and other hits keep
                // their native color, playback and lifetime.
                if (current is { Debuff: { } flash } token && ReferenceEquals(token.Play, play)
                    && Live(flash) && flash.GetParent() == effect.GetParent()
                    && flash.GetNodeOrNull<GpuParticles2D>("panning_noise") is { } plume
                    && Live(plume) && plume.LocalCoords && flash.Scale.IsEqualApprox(Vector2.One)
                    && Mathf.IsZeroApprox(flash.Rotation))
                {
                    plume.Position += new Vector2(dx, 0);
                    plume.SelfModulate = new Color(plume.SelfModulate, plume.SelfModulate.A * 0.48f);
                    // The six native sparks are a separate emitter. They can
                    // linger on a changing intent even after the plume moves.
                    // Only the matched, instantaneous debuff is moved. Never
                    // restart particles or alter a shared resource.
                    var specks = flash.GetNodeOrNull<GpuParticles2D>("vfx_common_specks");
                    if (Live(specks))
                    {
                        specks!.Position += new Vector2(dx, 0);
                        specks.SelfModulate = new Color(specks.SelfModulate, specks.SelfModulate.A * 0.23f);
                        if (Trace) Log("specks", play.Kind, $"dx={dx}");
                    }
                    if (Trace) Log("plume", play.Kind, $"dx={dx}");
                }
            }
            if (Trace) Log("title", play.Kind, FormattableString.Invariant(
                $"dx={(move ? dx : 0)} center={center.X:F1},{center.Y:F1} w={glyphs.Size.X:F1} intent={obstacle.GetCenter().X:F1},{obstacle.GetCenter().Y:F1} label={(weak ? "weak" : "poison")}"));
        }
        catch (Exception ex) { Fail(ex); }
    }

    // The game queues AddChild via Callable.CallDeferred. A scope on the same
    // queue brackets just this application, including the no-node case. Do
    // not infer ownership from the last card, elapsed time or a title string.
    private sealed class Pending(PoisonCardScope.Play play, PowerModel power, Creature target, int amount)
    {
        internal readonly PoisonCardScope.Play Play = play;
        internal readonly PowerModel Power = power;
        internal readonly Creature Target = target;
        internal readonly int Amount = amount;
        internal bool Armed;
        internal bool Used;
        internal Vector2 DebuffOrigin;
        internal NPowerAppliedDebuffVfx? Debuff;
        private Pending? previous;
        internal void Open()
        {
            if (!Armed) return;
            previous = current;
            current = this;
        }
        internal void Close()
        {
            if (ReferenceEquals(current, this)) current = previous;
            previous = null;
            Armed = false;
        }
    }

    [ThreadStatic] private static Pending? current;

    [HarmonyPatch(typeof(NCreature), "OnPowerIncreased", typeof(PowerModel), typeof(int), typeof(bool))]
    [HarmonyPrefix]
    private static void BeforePower(NCreature __instance, PowerModel power, int amount, bool silent, out Pending? __state)
    {
        __state = null;
        try
        {
            if (silent || amount < 1 || !ReferenceEquals(power, PoisonApplicationScope.Current)
                || PoisonCardScope.Current is not { } play || !ReferenceEquals(__instance.Entity, power.Owner)
                || !Local(play.Card) || !(power is PoisonPower || (power is WeakPower && play.Card.Card is Haze))) return;
            if (play.Card.Card is Shiv)
            {
                if (!ShivStrikePatch.ConfirmDose(play, power.Owner)) return;
            }
            else if ((!play.Replaced.Contains(power.Owner) && !NativeTitle(play.Card)) || !Match(play, power.Owner)) return;
            var token = new Pending(play, power, power.Owner, amount)
            {
                DebuffOrigin = __instance.PowerAppliedVfxSpawnPosition
            };
            Callable.From(token.Open).CallDeferred();
            __state = token;
        }
        catch (Exception ex) { Fail(ex); }
    }

    [HarmonyPatch(typeof(NCreature), "OnPowerIncreased", typeof(PowerModel), typeof(int), typeof(bool))]
    [HarmonyPostfix]
    private static void AfterPower(Pending? __state)
    {
        if (__state == null) return;
        try
        {
            Callable.From(__state.Close).CallDeferred();
            __state.Armed = true; // If scheduling failed, Open remains inert.
        }
        catch (Exception ex) { Fail(ex); }
    }

    // A one-shot debuff plume enters the tree just before its matching icon.
    // Keep a reference only within this application. Wait for the icon to
    // supply the power identity and the real single-target intent bounds.
    [HarmonyPatch(typeof(NPowerAppliedDebuffVfx), nameof(NPowerAppliedDebuffVfx._Ready))]
    [HarmonyPostfix]
    private static void ObserveDebuff(NPowerAppliedDebuffVfx __instance)
    {
        try
        {
            if (current is not { Armed: true, Used: false, Debuff: null } token ||
                token.Play.Card.Card is not (DeadlyPoison or Haze or Snakebite or Shiv) || !Live(__instance) ||
                __instance.GetParent() != NCombatRoom.Instance?.CombatVfxContainer ||
                !__instance.Position.IsEqualApprox(token.DebuffOrigin)) return;
            token.Debuff = __instance;
        }
        catch (Exception ex) { Fail(ex); }
    }

    [HarmonyPatch(typeof(NPowerAppliedVfx), nameof(NPowerAppliedVfx._Ready))]
    [HarmonyPostfix]
    private static void Icon(NPowerAppliedVfx __instance)
    {
        try
        {
            if (current is not { Armed: true, Used: false } token || !Live(__instance)
                || !__instance.IsInsideTree() || __instance.GetParent() != NCombatRoom.Instance?.CombatVfxContainer
                || !PowerBadgePatch.TryRead(__instance, out var power, out var amount, out var isBuff)
                || isBuff || amount != token.Amount || !ReferenceEquals(power, token.Power)
                || !ReferenceEquals(power.Owner, token.Target)) return;
            var play = token.Play;
            var target = token.Target;
            token.Used = true;
            if (play.Card.Card is Shiv)
            {
                if (power is PoisonPower) ShivStrikePatch.PlaceDose(play, target, __instance, token.Debuff);
                return;
            }
            if ((!play.Replaced.Contains(target) && !NativeTitle(play.Card)) || !Match(play, target) || !Local(play.Card)) return;
            if (power is WeakPower && play.Card.Card is Haze)
            {
                OffsetTitle(__instance, play, target, true);
                return;
            }
            if (power is not PoisonPower) return;
            var icon = __instance.GetNodeOrNull<TextureRect>("Icon");
            if (!Live(icon) || !Live(icon!.GetNodeOrNull<TextureRect>("IconEcho")) ||
                !Live(__instance.GetNodeOrNull<Control>("Label"))) return;
            icon.Visible = false;
            Log("icon", play.Kind, "temporary=poison");
            OffsetTitle(__instance, play, target, false);
        }
        catch (Exception ex) { Fail(ex); }
    }
}
