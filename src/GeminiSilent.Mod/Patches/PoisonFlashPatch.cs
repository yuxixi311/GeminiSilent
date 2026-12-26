using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;

namespace GeminiSilent.Patches;

// The native proc flash (including No Draw) is independent of the status icon, the
// acquisition badge and the enemy debuff. Keep its original sprite and tween.
[HarmonyPatch(typeof(NPowerFlashVfx), nameof(NPowerFlashVfx._Ready))]
internal static class PoisonFlashPatch
{
    private static readonly System.Reflection.FieldInfo? Source = AccessTools.Field(typeof(NPowerFlashVfx), "_power");
    // Rear of the local model, outside the hands, flask and backflip.
    // Check living siblings because two consecutive draws can overlap in time.
    private static readonly Vector2[] Seats =
    {
        new(-222, -102), new(-222, -23), new(-301, -102), new(-301, -23)
    };

    // Party formations can put a teammate behind us. Prefer open space
    // above the local shoulders if neither rear seat is available.
    private static readonly Vector2[] PartySeats =
    {
        new(-180, -104), new(-180, -31), new(-102, -239), new(-27, -239), new(48, -239)
    };

    private static bool Live(Node? node) => node != null && GodotObject.IsInstanceValid(node)
        && node.IsInsideTree() && !node.IsQueuedForDeletion();

    [HarmonyPostfix]
    private static void Settle(NPowerFlashVfx __instance)
    {
        try
        {
            if (!Live(__instance) || Source?.GetValue(__instance) is not PowerModel power ||
                power is not (CorrosiveWavePower or NoxiousFumesPower or NoDrawPower) || power.Amount <= 0 ||
                !GeminiSilentConfig.EnablePersistentStatusAuras || !PoisonImpactPatch.CanArrange(
                    GeminiSilentConfig.PresentationEnabled, GeminiSilentConfig.EnableSkeleton,
                    GeminiSilentConfig.EnableCardDirector, GeminiSilentConfig.EnableExtendedCombatVfx,
                    CreatureVisualsPatch.IsLocalSilentOwner(power.Owner?.Player), (int)GeminiSilentConfig.EffectQuality) ||
                !NGame.IsMainThread() || !CombatManager.Instance.IsInProgress ||
                power.Owner is not { IsAlive: true, CombatState: { } state } owner ||
                state.Players.Count < 1 || state.Enemies.Count < 1 ||
                NCombatRoom.Instance is not { } room || room.GetCreatureNode(owner) is not { } model ||
                !Live(model) || !ReferenceEquals(model.Entity, owner) ||
                !Live(CreatureVisualsPatch.TryFindLocalSilentDirector(owner))) return;

            var layer = room.CombatVfxContainer;
            if (!Live(layer) || __instance.GetParent() != layer ||
                !__instance.GlobalPosition.IsEqualApprox(model.VfxSpawnPosition) ||
                !__instance.Scale.IsEqualApprox(Vector2.One) || !Mathf.IsZeroApprox(__instance.Rotation) ||
                __instance.GetNodeOrNull<Sprite2D>("Sprite2D") is not { Texture: { } texture } sprite ||
                !Live(sprite) || !sprite.IsVisibleInTree()) return;

            var canvas = layer.GetGlobalTransformWithCanvas();
            if (!Mathf.IsZeroApprox(canvas.X.Y) || !Mathf.IsZeroApprox(canvas.Y.X) ||
                canvas.X.X <= 0 || canvas.Y.Y <= 0) return;
            float width = Mathf.Max(texture.GetWidth(), texture.GetHeight());
            if (width < 1 || width > 2048) return;
            // The stock child grows from 0.40 to 0.45. Cap the full footprint
            // at 64 design pixels, even if a texture replacement is installed.
            float scale = Mathf.Min(0.58f, 64f / (0.45f * width));
            var safe = layer.GetViewport().GetVisibleRect().Grow(-72f * canvas.X.X);
            var seats = state.Players.Count > 1 ? PartySeats : Seats;
            for (int i = 0; i < seats.Length; i++)
            {
                var spot = __instance.Position + seats[i];
                var box = new Rect2(spot - new Vector2(33, 33), new Vector2(66, 66));
                if (!safe.Encloses(canvas * box)) continue;
                bool free = true;
                foreach (var other in room.CreatureNodes)
                {
                    if (other == model || !Live(other) || !other.IsVisibleInTree()) continue;
                    var bounds = other.Hitbox;
                    if (!Live(bounds) || bounds.GetViewport()!=layer.GetViewport()) return;
                    var localArea = bounds.GetGlobalTransformWithCanvas() * new Rect2(Vector2.Zero,bounds.Size);
                    if (localArea.Grow(40f * canvas.X.X).Intersects(canvas * box)) { free = false; break; }
                }
                if (!free) continue;
                for (int j = 0; j < layer.GetChildCount(); j++)
                {
                    if (layer.GetChild(j) is not NPowerFlashVfx other || other == __instance ||
                        !Live(other) || !other.IsVisibleInTree()) continue;
                    if (other.Position.DistanceSquaredTo(spot) < 72f * 72f) { free = false; break; }
                }
                if (!free) continue;
                __instance.Scale = Vector2.One * scale;
                __instance.Position = spot;
                PoisonImpactPatch.Log("proc_flash", power switch
                {
                    CorrosiveWavePower => "corrosive_wave",
                    NoDrawPower => "no_draw",
                    _ => "noxious_fumes"
                },
                    FormattableString.Invariant($"slot={i} dx={seats[i].X:F0} dy={seats[i].Y:F0} scale={scale:F3}"));
                return;
            }
        }
        catch (Exception ex) { PoisonImpactPatch.Fail(ex); }
    }
}
