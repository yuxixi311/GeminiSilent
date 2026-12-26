using System;
using System.Linq;
using System.Runtime.CompilerServices;
using Godot;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Combat.History.Entries;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Runs;

namespace GeminiSilent.Patches;

// The game records the actual DamageResult immediately before making its
// floating number. Never infer a hit from a timer, a digit or a previous play.
internal static class RicochetNumber
{
    private sealed class Lane { public int Count; }
    private static readonly ConditionalWeakTable<CardModel, Lane> Lanes = new();
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_POISON_TRACE") == "1";

    private static bool Enabled => GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton &&
        GeminiSilentConfig.EnableCardDirector && GeminiSilentConfig.EnableExtendedCombatVfx &&
        RunManager.Instance.NetService?.Type is NetGameType.Host or NetGameType.Client;

    private static bool Live(Node? n) => n != null && GodotObject.IsInstanceValid(n) &&
        n.IsInsideTree() && !n.IsQueuedForDeletion();

    internal static void Observe(DamageResult result, NDamageNumVfx? number)
    {
        try
        {
            if (number == null || !NGame.IsMainThread() || !Enabled || !CombatManager.Instance.IsInProgress ||
                CombatManager.Instance.History.Entries.LastOrDefault() is not DamageReceivedEntry hit ||
                hit.CardSource is not { } card || card is not (Ricochet or Flechettes or Shiv) ||
                !ReferenceEquals(hit.Result, result) ||
                !ReferenceEquals(hit.Dealer, card.Owner.Creature) || !ReferenceEquals(hit.Receiver, result.Receiver) ||
                !ReferenceEquals(CombatApi.OriginalTarget(result), hit.Receiver) || result.UnblockedDamage <= 0 ||
                !GodotObject.IsInstanceValid(number) || number.IsInsideTree() || number.IsQueuedForDeletion()) return;

            // _Ready supplies the text, spawn position, rotation and random
            // velocity. Do not overwrite its placement before it has run.
            number.Connect(Node.SignalName.Ready, Callable.From(() =>
            {
                try { Arrange(number, card, hit.Receiver); }
                catch (Exception ex) { Report(ex); }
            }), (uint)GodotObject.ConnectFlags.OneShot);
        }
        catch (Exception ex) { Report(ex); }
    }

    private static void Report(Exception ex)
    {
        if (Trace) GD.Print($"[GeminiSilent] Multi-hit number retained: {ex.GetType().Name}");
    }

    private static void Arrange(NDamageNumVfx number, CardModel card, Creature target)
    {
        if (!Enabled || !Live(number) || !number.IsVisibleInTree() || !target.IsEnemy ||
            target.CombatState is not { } state || state.Players.Count < 2 || state.Enemies.Count != 1 ||
            !ReferenceEquals(state.Enemies[0], target) || !ReferenceEquals(card.Owner.Creature.CombatState, state))
            return;
        // The same visual obstruction can occur on either screen. Only
        // inspect the viewer's own director, never call a teammate's director.
        var viewer = state.Players.FirstOrDefault(CreatureVisualsPatch.IsLocalSilentOwner);
        if (viewer == null || !Live(CreatureVisualsPatch.TryFindLocalSilentDirector(viewer.Creature))) return;
        var room = NCombatRoom.Instance;
        if (!Live(room) || number.GetParent() != room!.CombatVfxContainer) return;
        var enemy = room.GetCreatureNode(target);
        if (!Live(enemy)) return;
        var group = enemy!.IntentContainer;
        if (!Live(group) || !group.IsVisibleInTree() || group.Modulate.A <= 0 || group.GetChildCount() != 1 ||
            group.GetChild(0) is not NIntent intent || !intent.IsVisibleInTree() || intent.Modulate.A <= 0) return;
        var value = intent.GetNodeOrNull<RichTextLabel>("%Value");
        var icon = intent.GetNodeOrNull<Sprite2D>("%Intent");
        var text = number.GetNodeOrNull<Label>("Label");
        if (!Live(text) || !text!.IsVisibleInTree() || string.IsNullOrWhiteSpace(text.Text) ||
            text.GetLineCount() != 1 || !Live(value) || !value!.IsVisibleInTree() || value.Modulate.A <= 0 ||
            string.IsNullOrWhiteSpace(value.Text) || value.GetViewport() != number.GetViewport()) return;
        var obstacle = value.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero, value.Size);
        if (Live(icon) && icon!.IsVisibleInTree() && icon.Modulate.A > 0)
            obstacle = obstacle.Merge(icon.GetGlobalTransformWithCanvas() * icon.GetRect());
        var tx = room.CombatVfxContainer.GetGlobalTransformWithCanvas();
        if (Math.Abs(tx.X.Y) > .001f || Math.Abs(tx.Y.X) > .001f || Math.Abs(tx.X.X - tx.Y.Y) > .001f) return;
        var font = text.GetThemeFont("font");
        int size = text.GetThemeFontSize("font_size");
        if (font == null || size <= 0 || text.GetParent() != number) return;
        var ink = font.GetStringSize(text.Text, HorizontalAlignment.Left, -1, size);
        // Native AnimVfx starts at 2.5x on the first tween tick. Project
        // that first glyph (including the label's scale and rotation) only.
        var first = new Transform2D(number.Rotation, Vector2.One * 2.5f, 0, number.Position);
        var glyph = tx * first * text.GetTransform() * new Rect2((text.Size - ink) * .5f, ink);
        // Neighbouring hits cross at the apex. Alternate sides first.
        // When the third hit arrives the first digit is descending, so
        // reserve an inner lane on both sides for hits three and four.
        int index = Lanes.GetOrCreateValue(card).Count++;
        bool outer = card is not Shiv && (index & 2) == 0;
        float dx = Offset(glyph, obstacle, number.GetViewport().GetVisibleRect(), tx.X.X,
            (index & 1) == 0, outer);
        if (dx != 0) number.Position += new Vector2(dx, 0);
        if (Trace) GD.Print(FormattableString.Invariant(
            $"[GeminiSilent] {card.GetType().Name} number dx={dx:F1} glyph={glyph.GetCenter().X:F1},{glyph.GetCenter().Y:F1},{glyph.Size.X:F1},{glyph.Size.Y:F1} intent={obstacle.GetCenter().X:F1},{obstacle.GetCenter().Y:F1},{obstacle.Size.X:F1},{obstacle.Size.Y:F1}"));
    }

    internal static float Offset(Rect2 glyph, Rect2 intent, Rect2 viewport, float scale, bool right, bool outer = false)
    {
        if (!float.IsFinite(scale) || scale <= 0 || !glyph.Position.IsFinite() || !glyph.Size.IsFinite() ||
            !intent.Position.IsFinite() || !intent.Size.IsFinite() || !viewport.Position.IsFinite() ||
            !viewport.Size.IsFinite() || !glyph.HasArea() || !intent.HasArea() || !viewport.HasArea() ||
            !glyph.Intersects(intent)) return 0;
        // Preserve the game's velocity, tween, lifetime, colours and all
        // random draws. Leave space for horizontal drift during the rise.
        float positive = intent.End.X - glyph.Position.X + 56 * scale;
        float negative = intent.Position.X - glyph.End.X - 56 * scale;
        bool Fits(float delta, float limit) => Math.Abs(delta) <= limit * scale &&
            viewport.Grow(-10 * scale).Encloses(new Rect2(glyph.Position + new Vector2(delta, 0), glyph.Size));
        if (outer)
        {
            float wider = intent.GetCenter().X - glyph.GetCenter().X + (right ? 260 : -260) * scale;
            if ((right ? wider >= positive : wider <= negative) && Fits(wider, 280))
                return wider / scale;
        }
        float a = right ? positive : negative, b = right ? negative : positive;
        return Fits(a, 240) ? a / scale : Fits(b, 240) ? b / scale : 0;
    }
}
