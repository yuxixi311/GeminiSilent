using System;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;

namespace GeminiSilent.Patches;

/// <summary>
/// 战斗角色视觉替换与联机归属隔离：
/// 1. 在 NCreature._Ready 中校验 _isRemotePlayerOrPet，确保多人联机时队友静默猎手不受本地专属演出干扰；
/// 2. 仅在 EnableSkeleton 开启且自定义 Spine 4.2.43 资源有效时替换 Silent 的 SpineSprite；
/// 3. 挂载严格遵守 is_instance_valid 铁律的 GDScript 演出控制器 hakimi_director.gd。
/// </summary>
[HarmonyPatch(typeof(NCreature), nameof(NCreature._Ready))]
public static class CreatureVisualsPatch
{
    public const string SkelDataResPath = "res://gemini_silent/skeleton/hakimi_skel_data.tres";
    public const string DirectorScriptPath = "res://gemini_silent/scripts/hakimi_director.gd";

    private static readonly FieldInfo? RemotePlayerField =
        AccessTools.Field(typeof(NCreature), "_isRemotePlayerOrPet");

    private static bool IsRemoteTeammate(NCreature creature)
    {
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
        return creature.Visuals != null
               && GodotObject.IsInstanceValid(creature.Visuals)
               && creature.Visuals.Name.ToString().Equals("Silent", StringComparison.OrdinalIgnoreCase);
    }

    [HarmonyPostfix]
    public static void ReadyPostfix(NCreature __instance)
    {
        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod) return;
        if (!GodotObject.IsInstanceValid(__instance)) return;
        if (!IsSilentCreature(__instance)) return;

        bool isRemote = IsRemoteTeammate(__instance);
        if (cfg.LocalPlayerOnly && isRemote) return;

        var visuals = __instance.Visuals;
        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return;

        if (cfg.EnableSkeleton && ResourceLoader.Exists(SkelDataResPath))
        {
            try
            {
                var spineNode = visuals.GetNodeOrNull<Node>("Visuals");
                if (spineNode != null && GodotObject.IsInstanceValid(spineNode))
                {
                    var skelData = ResourceLoader.Load<Resource>(SkelDataResPath);
                    if (skelData != null && GodotObject.IsInstanceValid(skelData))
                    {
                        spineNode.Set("skeleton_data_res", skelData);
                        GD.Print($"[{ModEntry.ModId}] Applied Hakimi Spine 4.2.43 skeleton to Silent creature (remote={isRemote}).");
                    }
                }
            }
            catch (Exception ex)
            {
                GD.PushError($"[{ModEntry.ModId}] Failed applying Hakimi skeleton: {ex}");
            }
        }

        // Attach GDScript director only for local player (or when explicitly enabled)
        if (cfg.EnableCardDirector && !isRemote && ResourceLoader.Exists(DirectorScriptPath))
        {
            try
            {
                if (visuals.GetNodeOrNull("HakimiDirector") == null)
                {
                    var script = ResourceLoader.Load<GDScript>(DirectorScriptPath);
                    if (script != null && GodotObject.IsInstanceValid(script))
                    {
                        var director = new Node { Name = "HakimiDirector" };
                        director.SetScript(script);
                        visuals.AddChild(director);
                        director.Call("setup_director", visuals, (int)cfg.EffectQuality);
                    }
                }
            }
            catch (Exception ex)
            {
                GD.PushError($"[{ModEntry.ModId}] Failed attaching HakimiDirector: {ex}");
            }
        }
    }
}
