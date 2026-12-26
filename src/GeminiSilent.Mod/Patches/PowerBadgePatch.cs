using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Nodes.Vfx;

namespace GeminiSilent.Patches;

/// <summary>Keep the transient power icon off Hakimi's eyes. Never touch the status bar.</summary>
[HarmonyPatch(typeof(NPowerAppliedVfx), nameof(NPowerAppliedVfx._Ready))]
public static class PowerBadgePatch
{
    // Optional field access keeps Harmony discovery independent of private field names.
    private static readonly System.Reflection.FieldInfo? Source = AccessTools.Field(typeof(NPowerAppliedVfx), "_power");
    private static readonly System.Reflection.FieldInfo? Count = AccessTools.Field(typeof(NPowerAppliedVfx), "_amount");
    private static readonly System.Reflection.FieldInfo? Positive = AccessTools.Field(typeof(NPowerAppliedVfx), "_isBuff");

    internal static bool TryRead(NPowerAppliedVfx instance, out PowerModel power, out int amount, out bool isBuff)
    {
        power = null!;
        amount = 0;
        isBuff = false;
        if (Source?.GetValue(instance) is not PowerModel source || Count?.GetValue(instance) is not int count ||
            Positive?.GetValue(instance) is not bool buff) return false;
        power = source;
        amount = count;
        isBuff = buff;
        return true;
    }

    [HarmonyPostfix]
    public static void PlaceBadge(NPowerAppliedVfx __instance)
    {
        try
        {
            if (!GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableSkeleton ||
                !GodotObject.IsInstanceValid(__instance)
                || __instance.IsQueuedForDeletion() || !__instance.IsInsideTree()
                || !TryRead(__instance, out var power, out var amount, out var isBuff) || !isBuff) return;
            // Predator's native draw icon would otherwise cover the follow-through
            // when the player hides the wardrobe. Never turn any aura back on.
            bool bodyOnly = !GeminiSilentConfig.EnablePersistentStatusAuras;
            if (bodyOnly && (!GeminiSilentConfig.EnableCardDirector || power is not DrawCardsNextTurnPower ||
                amount <= 0 || power.Owner is not { IsAlive: true, CombatState.Players.Count: 1 } ||
                !ReferenceEquals(power.Owner, power.Applier))) return;
            // Distinct positions stop successive icons obscuring each other. The game
            // owns the label, animation curve, echo opacity, lifetime and VFX parent.
            if (!CreatureVisualsPatch.IsLocalSilentOwner(power.Owner?.Player)) return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(power.Owner);
            if (director == null) return;
            if (bodyOnly)
            {
                if (PredatorOnTrack(director))
                    Layout(__instance, new Vector2(-164, -198));
                return;
            }
            var wardrobe = director.Get("_persistent_auras").AsGodotObject();
            if (wardrobe == null || !GodotObject.IsInstanceValid(wardrobe) ||
                !wardrobe.HasMethod("normalize_power_key_to_aura_id") ||
                wardrobe.Call("normalize_power_key_to_aura_id", power.Id.Entry).AsString().Length == 0) return;
            Vector2 offset = power.Id.Entry switch
            {
                "TRACKING_POWER" => new(164, -198),
                "WELL_LAID_PLANS_POWER" => new(-164, -198),
                "BLUR_POWER" => new(-207, -111),
                "BURST_POWER" => new(207, -111),
                "DEXTERITY_POWER" or "INTANGIBLE_POWER" or "DRAW_CARDS_NEXT_TURN_POWER" => new(-164, -198),
                "ANTICIPATE_POWER" or "WRAITH_FORM_POWER" or "ENERGY_NEXT_TURN_POWER" => new(164, -198),
                "STRENGTH_POWER" or "THORNS_POWER" => new(-207, -111),
                _ => new(207, -111)
            };
            Layout(__instance, offset);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Power badge skipped: {ex.Message}");
        }
    }

    // The native buff arrives after the director's 300 ms attack lock. Read the
    // live track once. A stale last-action name cannot qualify a later buff.
    private static bool PredatorOnTrack(Node director)
    {
        var spine = director.Get("_spine_sprite").AsGodotObject();
        if (spine is not CanvasItem sprite || !GodotObject.IsInstanceValid(sprite) ||
            !sprite.IsVisibleInTree() || !sprite.HasMethod("get_animation_state")) return false;
        var state = sprite.Call("get_animation_state").AsGodotObject();
        if (state == null || !GodotObject.IsInstanceValid(state)) return false;
        var entry = state.Call("get_current", 0).AsGodotObject();
        if (entry == null || !GodotObject.IsInstanceValid(entry)) return false;
        var animation = entry.Call("get_animation").AsGodotObject();
        return animation != null && GodotObject.IsInstanceValid(animation) &&
            animation.Call("get_name").AsString() == "card_heavy_predator";
    }

    private static void Layout(NPowerAppliedVfx effect, Vector2 offset)
    {
        try
        {
            if (!GodotObject.IsInstanceValid(effect)) return;
            var icon = effect.GetNodeOrNull<TextureRect>("Icon");
            if (icon == null || icon.Size.X <= 0 || icon.Size.Y <= 0) return;
            var echo = icon.GetNodeOrNull<TextureRect>("IconEcho");
            // Resize the local drawing box, leaving the native scale tween intact.
            var center = icon.Position + icon.Size * 0.5f;
            var size = icon.Size * 0.385f;
            icon.CustomMinimumSize = Vector2.Zero;
            icon.ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize;
            icon.Size = size;
            icon.PivotOffset = size * 0.5f;
            icon.Position = center + offset - icon.PivotOffset;
            if (echo == null) return;
            echo.ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize;
            echo.Size = size;
            echo.PivotOffset = icon.PivotOffset;
            echo.Position = Vector2.Zero;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Power icon layout skipped: {ex.Message}");
        }
    }
}

/// <summary>Scope the transient native block picture to the active local card animation.</summary>
[HarmonyPatch(typeof(VfxCmd), nameof(VfxCmd.PlayOnCreatureCenter))]
public static class BlurBlockVfxPatch
{
    [HarmonyPrefix]
    public static void Before(Creature target, string path, out (Node? parent, int index, bool ownShield) __state)
    {
        __state = default;
        try
        {
            if (path != "vfx/vfx_block" || !GeminiSilentConfig.PresentationEnabled ||
                !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnableCardDirector ||
                !CreatureVisualsPatch.IsLocalSilentOwner(target.Player)) return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(target);
            if (director == null || !director.Call("is_card_action_locked").AsBool()) return;
            string animation = director.Get("_last_anim_name").AsString();
            bool ownShield = animation is "card_backflip_star" or "card_defend";
            if (!ownShield && animation != "card_deflect" &&
                (animation != "card_wear_blur" ||
                 !GeminiSilentConfig.EnablePersistentStatusAuras)) return;
            var parent = target.GetVfxContainer();
            if (parent != null && GodotObject.IsInstanceValid(parent))
                __state = (parent, parent.GetChildCount(), ownShield);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Block visual lookup skipped: {ex.Message}");
        }
    }

    [HarmonyPostfix]
    public static void After((Node? parent, int index, bool ownShield) __state)
    {
        try
        {
            var (parent, index, ownShield) = __state;
            if (parent == null || !GodotObject.IsInstanceValid(parent) ||
                parent.GetChildCount() != index + 1 || parent.GetChild(index) is not Sprite2D shield ||
                shield.SceneFilePath != "res://scenes/vfx/vfx_block.tscn") return;
            if (ownShield)
            {
                // Backflip and Defend provide their own barrier. Keep the
                // game's node, timers, block number and all combat effects intact.
                shield.Visible = false;
                return;
            }
            shield.Scale *= 0.46f;
            shield.Position += new Vector2(115, 35);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Block visual offset skipped: {ex.Message}");
        }
    }
}
