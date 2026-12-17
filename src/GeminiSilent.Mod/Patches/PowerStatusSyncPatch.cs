using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Powers;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx.Forms;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;

namespace GeminiSilent.Patches;

/// <summary>
/// 零玩法侵入的持久状态光环同步与原版 NSerpentFormVfx 视觉防叠层桥接（"affects_gameplay": false，Module B-3）：
/// 1. 同步 void Postfix 监听 IL 实证的 Creature.ApplyPowerInternal / RemovePowerInternal / InvokePowerModified，
///    彻底弥补 PowerCmd.Remove 不触发 Hook.AfterPowerAmountChanged 的空窗，实现 23 种持续状态光环零竞态实时同步；
/// 2. 监听 Hook.BeforeCombatStart / AfterCombatEnd / AfterCombatVictory / AfterSideTurnEnd，在战前/战后与回合结束时
///    立即清理过期状态（如 NO_DRAW_POWER / BulletTime、Blur、Burst、Shadowmeld 等）；
/// 3. IL 实证空安全的 NSerpentFormVfx.Create Prefix：仅当本地静默猎手启用持久状态光环时跳过原版静止绿色蛇 VFX 生成
///    （SerpentFormPower.get_Vfx / AfterRemoved / AfterCardPlayed 均做 ?. 空检查，远程队友与原版开关 100% 不受影响）。
/// </summary>
[HarmonyPatch]
public static class PowerStatusSyncPatch
{
    public static void SyncCreaturePowers(Creature? creature, Node? preResolvedDirector = null)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton) return;
            if (!CreatureVisualsPatch.IsEligibleLocalSilent(creature)) return;

            var director = (preResolvedDirector != null && GodotObject.IsInstanceValid(preResolvedDirector))
                ? preResolvedDirector
                : CreatureVisualsPatch.TryFindLocalSilentDirector(creature);
            if (director == null || !GodotObject.IsInstanceValid(director)) return;

            if (!GeminiSilentConfig.EnablePersistentStatusAuras)
            {
                ClearDirectorPowers(director);
                return;
            }

            var activePowers = new Godot.Collections.Dictionary();
            var powers = creature!.Powers;
            if (powers != null)
            {
                foreach (var p in powers)
                {
                    if (p == null || p.Amount <= 0 || !ReferenceEquals(p.Owner, creature)) continue;
                    string? entry = null;
                    try
                    {
                        entry = p.Id?.Entry;
                    }
                    catch
                    {
                        continue;
                    }

                    if (string.IsNullOrWhiteSpace(entry)) continue;
                    string key = entry.Trim().ToUpperInvariant();
                    // Declare eligibility for an unlisted positive power separately. Known
                    // timed restrictions retain their power IDs even when marked Debuff.
                    try
                    {
                        if (p.IsVisible && !p.ShouldRemoveDueToAmount() &&
                            p.TypeForCurrentAmount == PowerType.Buff)
                            key = "visible." + key;
                    }
                    catch (Exception)
                    {
                        // Third-party presentation metadata is optional.
                    }
                    if (activePowers.TryGetValue(key, out Variant existing))
                    {
                        activePowers[key] = existing.AsInt32() + p.Amount;
                    }
                    else
                    {
                        activePowers[key] = p.Amount;
                    }
                }
            }

            if (director.HasMethod("sync_active_powers"))
            {
                director.Call("sync_active_powers", activePowers);
            }
            else if (director.HasMethod("sync_persistent_auras"))
            {
                director.Call("sync_persistent_auras", activePowers);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe power aura sync skipped: {ex.Message}");
        }
    }

    public static void ClearCreaturePowers(Creature? creature)
    {
        try
        {
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(creature);
            if (director != null)
            {
                ClearDirectorPowers(director);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe power aura clear skipped: {ex.Message}");
        }
    }

    public static void RefreshActiveCombatLocalSilentPowers()
    {
        try
        {
            var combatRoom = NCombatRoom.Instance;
            if (combatRoom == null || !GodotObject.IsInstanceValid(combatRoom)) return;

            foreach (var creatureNode in combatRoom.CreatureNodes)
            {
                if (creatureNode == null || !GodotObject.IsInstanceValid(creatureNode)) continue;
                var entity = creatureNode.Entity;
                if (!CreatureVisualsPatch.IsEligibleLocalSilent(entity)) continue;

                var director = CreatureVisualsPatch.TryFindDirector(creatureNode);
                if (director == null) continue;

                if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnablePersistentStatusAuras)
                {
                    ClearDirectorPowers(director);
                }
                else
                {
                    SyncCreaturePowers(entity, director);
                }
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe live combat aura refresh skipped: {ex.Message}");
        }
    }

    private static void ClearDirectorPowers(Node director)
    {
        if (!GodotObject.IsInstanceValid(director)) return;
        try
        {
            if (director.HasMethod("clear_active_powers"))
            {
                director.Call("clear_active_powers");
            }
            else if (director.HasMethod("sync_active_powers"))
            {
                director.Call("sync_active_powers", new Godot.Collections.Dictionary());
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Director clear_active_powers skipped: {ex.Message}");
        }
    }

    private static void SyncLocalSilentFromCombatState(ICombatState? combatState, bool clearOnly)
    {
        if (combatState == null) return;
        try
        {
            var players = combatState.PlayerCreatures;
            if (players == null) return;
            foreach (var creature in players)
            {
                if (!CreatureVisualsPatch.IsEligibleLocalSilent(creature)) continue;
                if (clearOnly)
                {
                    ClearCreaturePowers(creature);
                }
                else
                {
                    ClearCreaturePowers(creature);
                    SyncCreaturePowers(creature);
                }
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe combat-boundary power sync skipped: {ex.Message}");
        }
    }

    // -------------------------------------------------------------------------
    // 1. Synchronous zero-race power hooks (Apply / Remove / Modify)
    // -------------------------------------------------------------------------

    [HarmonyPatch(typeof(Creature), nameof(Creature.ApplyPowerInternal))]
    [HarmonyPostfix]
    public static void ApplyPowerInternalPostfix(Creature __instance, PowerModel power)
    {
        _ = power;
        SyncCreaturePowers(__instance);
    }

    [HarmonyPatch(typeof(Creature), nameof(Creature.RemovePowerInternal))]
    [HarmonyPostfix]
    public static void RemovePowerInternalPostfix(Creature __instance, PowerModel power)
    {
        _ = power;
        SyncCreaturePowers(__instance);
    }

    [HarmonyPatch(typeof(Creature), nameof(Creature.InvokePowerModified))]
    [HarmonyPostfix]
    public static void InvokePowerModifiedPostfix(Creature __instance, PowerModel power, int change, bool silent)
    {
        _ = power;
        _ = change;
        _ = silent;
        SyncCreaturePowers(__instance);
    }

    // -------------------------------------------------------------------------
    // 2. Combat & Turn Lifecycle Sync
    // -------------------------------------------------------------------------

    [HarmonyPatch(typeof(Hook), nameof(Hook.BeforeCombatStart))]
    [HarmonyPostfix]
    public static void BeforeCombatStartPostfix(IRunState runState, ICombatState combatState)
    {
        _ = runState;
        SyncLocalSilentFromCombatState(combatState, clearOnly: false);
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterCombatEnd))]
    [HarmonyPostfix]
    public static void AfterCombatEndPostfix(IRunState runState, ICombatState combatState, CombatRoom room)
    {
        _ = runState;
        _ = room;
        SyncLocalSilentFromCombatState(combatState, clearOnly: true);
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterCombatVictory))]
    [HarmonyPostfix]
    public static void AfterCombatVictoryPostfix(IRunState runState, ICombatState combatState, CombatRoom room)
    {
        _ = runState;
        _ = room;
        SyncLocalSilentFromCombatState(combatState, clearOnly: true);
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.AfterSideTurnEnd))]
    [HarmonyPostfix]
    public static void AfterSideTurnEndPostfix(ICombatState combatState, CombatSide side, IEnumerable<Creature> participants)
    {
        void Refresh(Creature creature)
        {
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(creature);
            if (director == null || !GodotObject.IsInstanceValid(director)) return;
            if (side == creature.Side && director.HasMethod("notify_turn_end"))
                director.Call("notify_turn_end");
            SyncCreaturePowers(creature, director);
        }
        try
        {
            if (participants != null)
            {
                bool syncedAny = false;
                foreach (var creature in participants)
                {
                    if (CreatureVisualsPatch.IsEligibleLocalSilent(creature))
                    {
                        Refresh(creature);
                        syncedAny = true;
                    }
                }
                if (syncedAny) return;
            }

            if (combatState?.PlayerCreatures != null)
            {
                foreach (var creature in combatState.PlayerCreatures)
                {
                    if (CreatureVisualsPatch.IsEligibleLocalSilent(creature))
                    {
                        Refresh(creature);
                    }
                }
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe turn-end power sync skipped: {ex.Message}");
        }
    }

    // -------------------------------------------------------------------------
    // 3. IL-verified null-safe vanilla NSerpentFormVfx suppression (local Hakimi only)
    // -------------------------------------------------------------------------

    [HarmonyPatch(typeof(NSerpentFormVfx), nameof(NSerpentFormVfx.Create))]
    [HarmonyPrefix]
    public static bool SuppressVanillaSerpentFormVfxPrefix(Creature target, ref NSerpentFormVfx? __result)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnablePersistentStatusAuras) return true;
            // The local replacement is off at Low. Keep the game's original visible.
            if (GeminiSilentConfig.EffectQuality <= QualityPreset.Low) return true;
            // Remote skins have no local aura director. Never take away a
            // teammate's native response, or hide it during scene setup.
            if (!CreatureVisualsPatch.IsLocalSilentOwner(target?.Player)) return true;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(target);
            if (director == null || !GodotObject.IsInstanceValid(director) ||
                !director.IsInsideTree() || director.IsQueuedForDeletion()) return true;
            var auras = director.GetNodeOrNull<Node>("HakimiCinemaAuras");
            if (auras == null || !GodotObject.IsInstanceValid(auras) || !auras.IsNodeReady() ||
                !auras.IsInsideTree() || auras.IsQueuedForDeletion() || !auras.HasMethod("sync_auras")) return true;

            __result = null;
            return false;
        }
        catch
        {
            return true;
        }
    }
}
