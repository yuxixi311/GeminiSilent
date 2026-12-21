using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

/// <summary>
/// 战斗角色视觉替换、联机归属隔离与 HakimiDirector 生命周期管理（"affects_gameplay": false）：
/// 1. 在 NCreature._Ready 的 [HarmonyPrefix] 中，赶在 STS2 构建 _spineAnimator 之前优先替换 Silent 的 skeleton_data_res；
/// 2. 在 [HarmonyPostfix] 中兜底补替、挂载 HakimiDirector、同步画质档位与 Module B-3 演出选项，并对已有初始能力立即执行一次持久光环同步；
/// 3. 提供共享只读辅助方法（IsEligibleLocalSilent / TryFindDirector / TryFindLocalSilentDirector / RefreshCinemaOptions），
///    供 CardActionPatch 与 PowerStatusSyncPatch 复用，严守 LocalPlayerOnly、try/catch 与 GodotObject.IsInstanceValid 铁律。
/// </summary>
[HarmonyPatch(typeof(NCreature), nameof(NCreature._Ready))]
public static class CreatureVisualsPatch
{
    public const string SkelDataResPath = "res://gemini_silent/skeleton/hakimi_skel_data.tres";
    public const string DirectorScriptPath = "res://gemini_silent/scripts/hakimi_director.gd";

    // Vanilla silent.skel height=980.38 * 0.29 = 284.3px; Hakimi height=840.0 * (0.29 * 1.16) = 282.6px (~0.6% match).
    public const float CombatVisualScaleMultiplier = 1.16f;
    private static readonly StringName OriginalVisualScaleMeta = new("_gemini_silent_orig_scale");
    internal static readonly StringName HakimiVisualAppliedMeta = new("_gemini_silent_hakimi_applied");

    private static readonly List<(WeakReference<Node> DirectorRef, bool IsRemote)> ActiveDirectors = new();

    private static readonly FieldInfo? RemotePlayerField =
        AccessTools.Field(typeof(NCreature), "_isRemotePlayerOrPet");

    public static void RegisterDirector(Node director, bool isRemote = false)
    {
        if (!GodotObject.IsInstanceValid(director)) return;
        PruneDirectors();
        for (int i = 0; i < ActiveDirectors.Count; i++)
        {
            if (ActiveDirectors[i].DirectorRef.TryGetTarget(out var existing) && ReferenceEquals(existing, director))
            {
                ActiveDirectors[i] = (ActiveDirectors[i].DirectorRef, isRemote);
                return;
            }
        }
        ActiveDirectors.Add((new WeakReference<Node>(director), isRemote));
    }

    // Teammate skins may be enabled, but the local finisher / cut-in must never use their card plays.
    internal static bool IsLocalSilentOwner(Player? player) =>
        player?.Character is Silent && LocalContext.NetId.HasValue && LocalContext.IsMe(player);

    internal static bool IsEligibleSilentPlayer(Player? player)
    {
        try
        {
            if (player?.Character is not Silent) return false;
            if (!GeminiSilentConfig.ReplaceTeammateSilent && !LocalContext.IsMe(player)) return false;
            return true;
        }
        catch
        {
            return false;
        }
    }

    public static bool IsEligibleLocalSilent(Creature? creature)
    {
        try
        {
            return creature?.Player != null && IsEligibleSilentPlayer(creature.Player);
        }
        catch
        {
            return false;
        }
    }

    public static Node? TryFindDirector(NCreature? creatureNode)
    {
        try
        {
            if (creatureNode == null || !GodotObject.IsInstanceValid(creatureNode)) return null;
            var visuals = creatureNode.Visuals;
            if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return null;
            var dir = visuals.GetNodeOrNull<Node>("HakimiDirector");
            return (dir != null && GodotObject.IsInstanceValid(dir)) ? dir : null;
        }
        catch
        {
            return null;
        }
    }

    public static Node? TryFindLocalSilentDirector(Creature? creature)
    {
        try
        {
            if (!IsEligibleLocalSilent(creature)) return null;
            var combatRoom = NCombatRoom.Instance;
            if (combatRoom == null || !GodotObject.IsInstanceValid(combatRoom)) return null;
            var creatureNode = combatRoom.GetCreatureNode(creature!);
            return TryFindDirector(creatureNode);
        }
        catch
        {
            return null;
        }
    }

    public static void ApplyCinemaOptions(Node director, bool isRemote = false)
    {
        if (!GodotObject.IsInstanceValid(director)) return;
        try
        {
            if (director.HasMethod("set_cinema_options"))
            {
                // Keep Space-3 fullscreen ultimate strictly local so a teammate's card play never hijacks our viewport.
                director.Call(
                    "set_cinema_options",
                    !isRemote && GeminiSilentConfig.EnableFullScreenFinisherEffects,
                    GeminiSilentConfig.EnablePersistentStatusAuras,
                    GeminiSilentConfig.EnableExtendedCombatVfx);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Director cinema options sync skipped: {ex.Message}");
        }
    }

    public static void RefreshQualityTier()
    {
        int tier = (int)GeminiSilentConfig.EffectQuality;
        PruneDirectors();
        foreach (var (wr, _) in ActiveDirectors)
        {
            if (wr.TryGetTarget(out var dir) && GodotObject.IsInstanceValid(dir))
            {
                try
                {
                    dir.Call("set_quality_tier", tier);
                }
                catch (Exception ex)
                {
                    GD.PushWarning($"[{ModEntry.ModId}] Director quality_tier hot-refresh skipped: {ex.Message}");
                }
            }
        }
    }

    public static void RefreshCinemaOptions()
    {
        PruneDirectors();
        foreach (var (wr, isRemote) in ActiveDirectors)
        {
            if (wr.TryGetTarget(out var dir) && GodotObject.IsInstanceValid(dir))
            {
                ApplyCinemaOptions(dir, isRemote);
            }
        }

        // Re-sync or clear active persistent status auras in live combat when toggles change
        PowerStatusSyncPatch.RefreshActiveCombatLocalSilentPowers();
    }

    private static void PruneDirectors()
    {
        for (int i = ActiveDirectors.Count - 1; i >= 0; i--)
        {
            if (!ActiveDirectors[i].DirectorRef.TryGetTarget(out var dir) || !GodotObject.IsInstanceValid(dir))
            {
                ActiveDirectors.RemoveAt(i);
            }
        }
    }

    private static bool IsRemoteTeammate(NCreature creature)
    {
        // Primary check: LocalContext.IsMe works reliably in ReadyPrefix BEFORE NCreature._Ready sets _isRemotePlayerOrPet
        try
        {
            var entity = creature.Entity;
            if (entity != null)
            {
                if (entity.IsPlayer)
                {
                    return !LocalContext.IsMe(entity);
                }
                if (entity.PetOwner != null)
                {
                    return !LocalContext.IsMe(entity.PetOwner);
                }
            }
        }
        catch
        {
            // Fall through to cached field fallback
        }

        try
        {
            if (RemotePlayerField != null && RemotePlayerField.GetValue(creature) is bool isRemote)
            {
                return isRemote;
            }
        }
        catch
        {
            // Safe fallback
        }
        return false;
    }

    private static bool IsSilentCreature(NCreature creature)
    {
        try
        {
            var entity = creature.Entity;
            if (entity?.Player?.Character is Silent) return true;
        }
        catch
        {
            // Fallback check by visuals scene name
        }

        try
        {
            var visuals = creature.Visuals;
            return visuals != null
                   && GodotObject.IsInstanceValid(visuals)
                   && visuals.Name.ToString().Equals("Silent", StringComparison.OrdinalIgnoreCase);
        }
        catch
        {
            return false;
        }
    }

    private static void ApplyCombatScaleCalibration(Node spineNode)
    {
        if (spineNode is not Node2D spine2D || !GodotObject.IsInstanceValid(spine2D)) return;

        // Snapshot original vanilla Visuals scale once so repeated Prefix/Postfix calls NEVER double-multiply!
        if (!spine2D.HasMeta(OriginalVisualScaleMeta))
        {
            spine2D.SetMeta(OriginalVisualScaleMeta, spine2D.Scale);
        }

        var origScale = spine2D.GetMeta(OriginalVisualScaleMeta).AsVector2();
        if (origScale != Vector2.Zero)
        {
            spine2D.Scale = origScale * CombatVisualScaleMultiplier;
        }
    }

    private static bool TryApplyHakimiSkeleton(NCreature creature, bool isRemote, string stage, out bool alreadyApplied)
    {
        alreadyApplied = false;
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton) return false;
        if (!ResourceLoader.Exists(SkelDataResPath)) return false;

        NCreatureVisuals? visuals = null;
        try
        {
            visuals = creature.Visuals;
        }
        catch
        {
            return false;
        }

        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return false;

        try
        {
            var spineNode = visuals.GetNodeOrNull<Node>("Visuals");
            if (spineNode == null || !GodotObject.IsInstanceValid(spineNode)) return false;

            var skelData = ResourceLoader.Load<Resource>(SkelDataResPath);
            if (skelData == null || !GodotObject.IsInstanceValid(skelData)) return false;

            var current = spineNode.Get("skeleton_data_res").AsGodotObject();
            if (current != null && GodotObject.IsInstanceValid(current) && ReferenceEquals(current, skelData))
            {
                ApplyCombatScaleCalibration(spineNode);
                visuals.SetMeta(HakimiVisualAppliedMeta, true);
                alreadyApplied = true;
                return true;
            }

            spineNode.Set("skeleton_data_res", skelData);
            ApplyCombatScaleCalibration(spineNode);
            visuals.SetMeta(HakimiVisualAppliedMeta, true);
            GD.Print($"[{ModEntry.ModId}] Applied Hakimi Spine 4.2.43 skeleton to Silent creature ({stage}, remote={isRemote}).");
            return true;
        }
        catch (Exception ex)
        {
            GD.PushError($"[{ModEntry.ModId}] Failed applying Hakimi skeleton ({stage}): {ex}");
            return false;
        }
    }

    private static void TryRefreshIdleAnimation(NCreatureVisuals visuals)
    {
        if (!GodotObject.IsInstanceValid(visuals)) return;
        try
        {
            var spineBody = visuals.SpineBody;
            if (spineBody == null) return;
            if (!spineBody.HasAnimation("idle_loop")) return;

            var animState = spineBody.TryGetAnimationState();
            if (animState != null)
            {
                animState.SetAnimation("idle_loop", true, 0);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe idle_loop refresh skipped: {ex.Message}");
        }
    }

    [HarmonyPrefix]
    public static void ReadyPrefix(NCreature __instance, out bool __state)
    {
        __state = false;
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton) return;
        if (!GodotObject.IsInstanceValid(__instance)) return;
        if (!IsSilentCreature(__instance)) return;

        bool isRemote = IsRemoteTeammate(__instance);
        if (GeminiSilentConfig.LocalPlayerOnly && isRemote) return;

        __state = TryApplyHakimiSkeleton(__instance, isRemote, "Prefix", out _);
    }

    [HarmonyPostfix]
    public static void ReadyPostfix(NCreature __instance, bool __state)
    {
        if (!GeminiSilentConfig.EnableMod) return;
        if (!GodotObject.IsInstanceValid(__instance)) return;
        if (!IsSilentCreature(__instance)) return;

        bool isRemote = IsRemoteTeammate(__instance);
        if (GeminiSilentConfig.LocalPlayerOnly && isRemote) return;

        var visuals = __instance.Visuals;
        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return;

        // Postfix fallback if Visuals was not yet ready during Prefix
        if (GeminiSilentConfig.EnableSkeleton && !__state)
        {
            bool appliedInPostfix = TryApplyHakimiSkeleton(__instance, isRemote, "PostfixFallback", out bool alreadyApplied);
            if (appliedInPostfix && !alreadyApplied)
            {
                TryRefreshIdleAnimation(visuals);
            }
        }

        // Attach GDScript director for every eligible Hakimi rig (local + co-op teammates when ReplaceTeammateSilent is on).
        // Remote teammates get rim-light, card animations, and status auras, with Space-3 fullscreen ultimate locked off.
        if (GeminiSilentConfig.EnableSkeleton && ResourceLoader.Exists(DirectorScriptPath))
        {
            try
            {
                Node? director = visuals.GetNodeOrNull<Node>("HakimiDirector");
                if (director == null || !GodotObject.IsInstanceValid(director))
                {
                    var script = ResourceLoader.Load<GDScript>(DirectorScriptPath);
                    if (script != null && GodotObject.IsInstanceValid(script))
                    {
                        director = new Node { Name = "HakimiDirector" };
                        director.SetScript(script);
                        visuals.AddChild(director);
                        director.Call("setup_director", visuals, (int)GeminiSilentConfig.EffectQuality);
                        ApplyCinemaOptions(director, isRemote);
                        RegisterDirector(director, isRemote);
                    }
                }
                else
                {
                    ApplyCinemaOptions(director, isRemote);
                    RegisterDirector(director, isRemote);
                }

                // Initial power sync for mid-combat reloads or start-of-combat relic powers
                var entity = __instance.Entity;
                if (director != null && GodotObject.IsInstanceValid(director) && entity != null && entity.Powers.Count > 0)
                {
                    PowerStatusSyncPatch.SyncCreaturePowers(entity, director);
                }
            }
            catch (Exception ex)
            {
                GD.PushError($"[{ModEntry.ModId}] Failed attaching HakimiDirector: {ex}");
            }
        }
    }
}
