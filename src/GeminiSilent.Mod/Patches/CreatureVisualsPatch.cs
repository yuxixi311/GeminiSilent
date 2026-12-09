using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;

namespace GeminiSilent.Patches;

/// <summary>
/// 战斗角色视觉替换与联机归属隔离：
/// 1. 在 NCreature._Ready 的 [HarmonyPrefix] 中，赶在 STS2 构建 _spineAnimator 之前优先替换 Silent 的 skeleton_data_res；
/// 2. 在 [HarmonyPostfix] 中兜底补替（若 Prefix 时 Visuals 尚未就绪）并安全尝试通过 Visuals.SpineBody 刷新 idle_loop；
/// 3. 严格校验 EnableMod、EnableSkeleton、_isRemotePlayerOrPet（LocalPlayerOnly 联机隔离）与 GodotObject.IsInstanceValid，
///    仅对本地玩家挂载严格遵守 is_instance_valid 铁律的 GDScript 演出控制器 hakimi_director.gd，并支持 EffectQuality 热刷新。
/// </summary>
[HarmonyPatch(typeof(NCreature), nameof(NCreature._Ready))]
public static class CreatureVisualsPatch
{
    public const string SkelDataResPath = "res://gemini_silent/skeleton/hakimi_skel_data.tres";
    public const string DirectorScriptPath = "res://gemini_silent/scripts/hakimi_director.gd";

    private static readonly List<WeakReference<Node>> ActiveDirectors = new();

    private static readonly FieldInfo? RemotePlayerField =
        AccessTools.Field(typeof(NCreature), "_isRemotePlayerOrPet");

    public static void RegisterDirector(Node director)
    {
        if (!GodotObject.IsInstanceValid(director)) return;
        PruneDirectors();
        foreach (var wr in ActiveDirectors)
        {
            if (wr.TryGetTarget(out var existing) && ReferenceEquals(existing, director))
            {
                return;
            }
        }
        ActiveDirectors.Add(new WeakReference<Node>(director));
    }

    public static void RefreshQualityTier()
    {
        int tier = (int)GeminiSilentConfig.Instance.EffectQuality;
        PruneDirectors();
        foreach (var wr in ActiveDirectors)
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

    private static void PruneDirectors()
    {
        for (int i = ActiveDirectors.Count - 1; i >= 0; i--)
        {
            if (!ActiveDirectors[i].TryGetTarget(out var dir) || !GodotObject.IsInstanceValid(dir))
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

    private static bool TryApplyHakimiSkeleton(NCreature creature, bool isRemote, string stage, out bool alreadyApplied)
    {
        alreadyApplied = false;
        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod || !cfg.EnableSkeleton) return false;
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
                alreadyApplied = true;
                return true;
            }

            spineNode.Set("skeleton_data_res", skelData);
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
        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod || !cfg.EnableSkeleton) return;
        if (!GodotObject.IsInstanceValid(__instance)) return;
        if (!IsSilentCreature(__instance)) return;

        bool isRemote = IsRemoteTeammate(__instance);
        if (cfg.LocalPlayerOnly && isRemote) return;

        __state = TryApplyHakimiSkeleton(__instance, isRemote, "Prefix", out _);
    }

    [HarmonyPostfix]
    public static void ReadyPostfix(NCreature __instance, bool __state)
    {
        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod) return;
        if (!GodotObject.IsInstanceValid(__instance)) return;
        if (!IsSilentCreature(__instance)) return;

        bool isRemote = IsRemoteTeammate(__instance);
        if (cfg.LocalPlayerOnly && isRemote) return;

        var visuals = __instance.Visuals;
        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return;

        // Postfix fallback if Visuals was not yet ready during Prefix
        if (cfg.EnableSkeleton && !__state)
        {
            bool appliedInPostfix = TryApplyHakimiSkeleton(__instance, isRemote, "PostfixFallback", out bool alreadyApplied);
            if (appliedInPostfix && !alreadyApplied)
            {
                TryRefreshIdleAnimation(visuals);
            }
        }

        // Attach GDScript director only for local player (drives 360-deg rim shader & card actions safely)
        if (cfg.EnableSkeleton && !isRemote && ResourceLoader.Exists(DirectorScriptPath))
        {
            try
            {
                var existing = visuals.GetNodeOrNull<Node>("HakimiDirector");
                if (existing == null || !GodotObject.IsInstanceValid(existing))
                {
                    var script = ResourceLoader.Load<GDScript>(DirectorScriptPath);
                    if (script != null && GodotObject.IsInstanceValid(script))
                    {
                        var director = new Node { Name = "HakimiDirector" };
                        director.SetScript(script);
                        visuals.AddChild(director);
                        director.Call("setup_director", visuals, (int)cfg.EffectQuality);
                        RegisterDirector(director);
                    }
                }
                else
                {
                    RegisterDirector(existing);
                }
            }
            catch (Exception ex)
            {
                GD.PushError($"[{ModEntry.ModId}] Failed attaching HakimiDirector: {ex}");
            }
        }
    }
}
