using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Screens.GameOverScreen;
using MegaCrit.Sts2.Core.Nodes.Screens.Shops;
using MegaCrit.Sts2.Core.Runs;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-2 (v0.9.3)：哈基米炫彩星辉消散死亡动画 + 败北界面双星晶匕首交错插地与双星落地渐逝（"affects_gameplay": false）。
/// 覆盖游戏全部 4 条死亡/败北路径，彻底杜绝原版绿衣静默尸体残留：
/// 1. 战斗中阵亡（NCreature.StartDeathAnim Postfix）：驱动战斗 Spine 在炫彩星辉中消散 -> 双星晶匕首交错插地 + 双四芒星落地微光渐逝；
/// 2. 战斗中复活（NCreature.StartReviveAnim / AnimTempRevive Postfix，如蜥蜴尾巴/瓶中精灵/联机复活）：即时清理死亡演出并 100% 还原 Spine 材质与可见性；
/// 3. 败北（Game Over）界面（NGameOverScreen.MoveCreaturesToDifferentLayerAndDisableUi Postfix）：
///    - 战斗死亡：直接复用已 Reparent 进 _creatureContainer 的 HakimiDeathVisual；
///    - 商店死亡：隐藏原版与商店立绘并在原位播放星辉消散与双刃双星；
///    - 营火 / 事件 / 放弃本次爬塔（不经过 NCreature._Ready）：将新生成的静默 NCreatureVisuals 替换为哈基米骨骼并即刻播放炫彩星辉消散 -> 双刃交错插地 + 双星落地渐逝！
/// 严守 LocalPlayerOnly、EnableMod && EnableSkeleton、try/catch 与 GodotObject.IsInstanceValid 铁律。
/// </summary>
public static class DeathVisualPatch
{
    public const string DeathVisualScriptPath = "res://gemini_silent_icons/scripts/hakimi_death_visual.gd";
    public const string DeathVisualNodeName = "HakimiDeathVisual";
    private const string OwnedDeathMeta = "_gs_owned_death_visual";

    // A reparented combat actor and a fresh game-over visual follow different
    // paths. Neither may appropriate another skin's node, even with our name.
    private static bool CanPresentDeath(Node host, Node? spine)
    {
        var director = host.GetNodeOrNull<Node>("HakimiDirector");
        if (director != null && !CreatureVisualsPatch.OwnsDirector(director)) return false;
        var death = host.GetNodeOrNull<Node>(DeathVisualNodeName);
        if (death != null && !death.HasMeta(OwnedDeathMeta)) return false;
        return spine != null ? !SkinCompatGuard.ShouldYield(spine, inShop: host is NMerchantCharacter)
            : !SkinCompatGuard.HasExplicitForeignSelection();
    }

    private static readonly FieldInfo? GameOverRunStateField =
        AccessTools.Field(typeof(NGameOverScreen), "_runState");

    private static readonly FieldInfo? GameOverCreatureContainerField =
        AccessTools.Field(typeof(NGameOverScreen), "_creatureContainer");

    private static readonly FieldInfo? MerchantRoomPlayersField =
        AccessTools.Field(typeof(NMerchantRoom), "_players");

    private static bool IsEnabled()
    {
        return GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton;
    }

    private static Node? TryFindSpineChild(Node parent)
    {
        if (parent == null || !GodotObject.IsInstanceValid(parent)) return null;
        var direct = parent.GetNodeOrNull<Node>("Visuals");
        if (direct != null && GodotObject.IsInstanceValid(direct) && direct.GetClass() == "SpineSprite")
        {
            return direct;
        }
        foreach (var ch in parent.GetChildren())
        {
            if (ch != null && GodotObject.IsInstanceValid(ch) && ch.GetClass() == "SpineSprite")
            {
                return ch;
            }
        }
        return null;
    }

    private static bool IsHealthyDeathVisual(Node? visual)
    {
        if (visual == null || !GodotObject.IsInstanceValid(visual) || visual.IsQueuedForDeletion())
            return false;
        try
        {
            if (visual.HasMethod("is_healthy"))
                return visual.Call("is_healthy").AsBool();
            if (visual.GetChildCount() < 4)
                return false;
            if (visual.HasMethod("get_debug_state"))
            {
                var st = visual.Call("get_debug_state").AsGodotDictionary();
                return st != null && st.TryGetValue("active", out var act) && act.AsBool();
            }
            return true;
        }
        catch
        {
            return false;
        }
    }

    internal static void TriggerDeathVisualOnHost(Node host, Node? spineNode, bool playDissolve)
    {
        if (!IsEnabled()) return;
        if (host == null || !GodotObject.IsInstanceValid(host)) return;
        if (!CanPresentDeath(host, spineNode)) return;
        if (!ResourceLoader.Exists(DeathVisualScriptPath)) return;

        // Avoid restarting ONLY if already mounted AND healthy (survives Node.Reparent cleanly);
        // if an older/broken shell exists with missing children, replace it cleanly.
        var existing = host.GetNodeOrNull<Node>(DeathVisualNodeName);
        if (existing != null && GodotObject.IsInstanceValid(existing))
        {
            if (IsHealthyDeathVisual(existing))
            {
                return;
            }
            try
            {
                host.RemoveChild(existing);
            }
            catch
            {
                // Ignore if already detached
            }
            existing.QueueFree();
        }

        // Cleanly clear persistent status auras / fullscreen ult if HakimiDirector is present
        var director = host.GetNodeOrNull<Node>("HakimiDirector");
        if (director != null && CreatureVisualsPatch.OwnsDirector(director))
        {
            try
            {
                if (director.HasMethod("clear_active_powers"))
                {
                    director.Call("clear_active_powers");
                }
                else if (director.HasMethod("sync_persistent_powers"))
                {
                    director.Call("sync_persistent_powers", new Godot.Collections.Dictionary());
                }
            }
            catch
            {
                // Non-fatal
            }
        }

        var script = ResourceLoader.Load<Script>(DeathVisualScriptPath);
        if (script == null || !GodotObject.IsInstanceValid(script)) return;

        var visual = new Node2D
        {
            Name = DeathVisualNodeName,
            ProcessMode = Node.ProcessModeEnum.Always,
        };
        visual.SetScript(script);
        visual.SetMeta(OwnedDeathMeta, true);
        host.AddChild(visual);
        visual.Call("start_death", spineNode ?? (Variant)default, playDissolve);
    }

    internal static void RestoreVisualForRevive(NCreature creature)
    {
        if (creature == null || !GodotObject.IsInstanceValid(creature)) return;
        var visuals = creature.Visuals;
        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return;

        var existing = visuals.GetNodeOrNull<Node>(DeathVisualNodeName);
        if (existing != null && GodotObject.IsInstanceValid(existing) && existing.HasMeta(OwnedDeathMeta))
        {
            try
            {
                if (existing.HasMethod("restore_for_revive"))
                {
                    existing.Call("restore_for_revive");
                }
            }
            catch
            {
                // Ignore
            }
            existing.QueueFree();
        }
    }

    internal static void HandleCombatDeath(NCreature creature, bool playDissolve = true)
    {
        if (!IsEnabled()) return;
        if (creature == null || !GodotObject.IsInstanceValid(creature)) return;
        if (!CreatureVisualsPatch.IsEligibleLocalSilent(creature.Entity)) return;

        var visuals = creature.Visuals;
        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return;

        var spineNode = TryFindSpineChild(visuals);
        TriggerDeathVisualOnHost(visuals, spineNode, playDissolve);
    }

    internal static HashSet<NCreatureVisuals>? CollectPreReparentCombatSilentVisuals()
    {
        if (!IsEnabled()) return null;
        var combatRoom = NCombatRoom.Instance;
        if (combatRoom == null || !GodotObject.IsInstanceValid(combatRoom)) return null;

        HashSet<NCreatureVisuals>? result = null;
        foreach (var node in combatRoom.CreatureNodes)
        {
            if (node == null || !GodotObject.IsInstanceValid(node)) continue;
            if (!CreatureVisualsPatch.IsEligibleLocalSilent(node.Entity)) continue;
            var visuals = node.Visuals;
            if (visuals == null || !GodotObject.IsInstanceValid(visuals)) continue;
            result ??= new HashSet<NCreatureVisuals>(ReferenceEqualityComparer.Instance);
            result.Add(visuals);
        }
        return result;
    }

    internal static void HandleGameOverCreatures(NGameOverScreen screen, HashSet<NCreatureVisuals>? preCombatSilentVisuals = null)
    {
        if (!IsEnabled()) return;
        if (screen == null || !GodotObject.IsInstanceValid(screen)) return;

        var runState = GameOverRunStateField?.GetValue(screen) as RunState;
        var container = GameOverCreatureContainerField?.GetValue(screen) as Control;
        if (runState == null || container == null || !GodotObject.IsInstanceValid(container)) return;

        // Collect eligible Silent players in this run (local + co-op teammates when ReplaceTeammateSilent is on)
        var silentPlayers = new List<Player>();
        foreach (var p in runState.Players)
        {
            if (!CreatureVisualsPatch.IsEligibleSilentPlayer(p)) continue;
            silentPlayers.Add(p);
        }
        if (silentPlayers.Count == 0) return;

        // Case 1: Combat room (normal combat death, Architect defeat, or abandon-in-combat) —
        // NCreatureVisuals were just reparented into _creatureContainer.
        // Match via pre-reparent NCreature mapping + HakimiVisualAppliedMeta (immune to Godot duplicate node renames like Silent2!).
        if (NCombatRoom.Instance != null)
        {
            foreach (var child in container.GetChildren())
            {
                if (child is NCreatureVisuals cv && GodotObject.IsInstanceValid(cv))
                {
                    var isMatched = (preCombatSilentVisuals != null && preCombatSilentVisuals.Contains(cv))
                        || cv.HasMeta(CreatureVisualsPatch.HakimiVisualAppliedMeta)
                        || CreatureVisualsPatch.OwnsDirector(cv.GetNodeOrNull<Node>("HakimiDirector"))
                        || (preCombatSilentVisuals == null && cv.Name.ToString().StartsWith("Silent", StringComparison.OrdinalIgnoreCase));
                    if (isMatched)
                    {
                        var sp = TryFindSpineChild(cv);
                        TriggerDeathVisualOnHost(cv, sp, playDissolve: true);
                    }
                }
            }
            return;
        }

        // Case 2: Merchant room — hide HakimiMerchantVisual + vanilla Spine and mount HakimiDeathVisual
        if (NMerchantRoom.Instance != null)
        {
            var mPlayers = MerchantRoomPlayersField?.GetValue(NMerchantRoom.Instance) as List<Player>;
            var mVisuals = NMerchantRoom.Instance.PlayerVisuals;
            if (mPlayers != null && mVisuals != null)
            {
                var count = Math.Min(mPlayers.Count, mVisuals.Count);
                for (var i = 0; i < count; i++)
                {
                    var p = mPlayers[i];
                    var mv = mVisuals[i];
                    if (!CreatureVisualsPatch.IsEligibleSilentPlayer(p)) continue;
                    if (mv == null || !GodotObject.IsInstanceValid(mv)) continue;

                    var sp = TryFindSpineChild(mv);
                    if (!CanPresentDeath(mv, sp)) continue;
                    var merchVis = mv.GetNodeOrNull<CanvasItem>("HakimiMerchantVisual");
                    if (merchVis != null && GodotObject.IsInstanceValid(merchVis)) merchVis.Visible = false;
                    if (sp is CanvasItem sci && GodotObject.IsInstanceValid(sci)) sci.Visible = false;
                    TriggerDeathVisualOnHost(mv, sp, playDissolve: false);
                }
            }
            return;
        }

        // Case 3 & 4: Rest Site OR Event / Abandon Run — NGameOverScreen called player.Creature.CreateVisuals()
        // directly (bypassing NCreature._Ready!), so vanilla Silent NCreatureVisuals sits in _creatureContainer!
        // Swap its Spine to Hakimi (1.16x combat scale, idle_loop) and immediately run the iridescent starlight dissolve!
        var skelData = ResourceLoader.Exists(CreatureVisualsPatch.SkelDataResPath)
            ? ResourceLoader.Load<Resource>(CreatureVisualsPatch.SkelDataResPath)
            : null;

        var players = runState.Players;
        var containerVisuals = new List<NCreatureVisuals>();
        foreach (var ch in container.GetChildren())
        {
            if (ch is NCreatureVisuals cv && GodotObject.IsInstanceValid(cv))
            {
                containerVisuals.Add(cv);
            }
        }

        for (var i = 0; i < containerVisuals.Count; i++)
        {
            var cv = containerVisuals[i];
            var isTargetSilent = false;
            if (i < players.Count && players[i]?.Character is Silent)
            {
                isTargetSilent = CreatureVisualsPatch.IsEligibleSilentPlayer(players[i]);
            }
            else if (cv.Name.ToString().StartsWith("Silent", StringComparison.OrdinalIgnoreCase))
            {
                isTargetSilent = true;
            }

            if (!isTargetSilent) continue;

            var spineNode = TryFindSpineChild(cv);
            if (!CanPresentDeath(cv, spineNode)) continue;
            if (spineNode != null && GodotObject.IsInstanceValid(spineNode) && skelData != null && GodotObject.IsInstanceValid(skelData))
            {
                spineNode.Set("skeleton_data_res", skelData);
                if (spineNode is Node2D s2d)
                {
                    s2d.Scale = s2d.Scale * CreatureVisualsPatch.CombatVisualScaleMultiplier;
                }
                try
                {
                    if (spineNode.HasMethod("get_animation_state"))
                    {
                        var st = spineNode.Call("get_animation_state").AsGodotObject();
                        if (st != null && GodotObject.IsInstanceValid(st) && st.HasMethod("set_animation"))
                        {
                            st.Call("set_animation", "idle_loop", true, 0);
                        }
                    }
                }
                catch
                {
                    // Safe fallback
                }
            }

            TriggerDeathVisualOnHost(cv, spineNode, playDissolve: skelData != null);
        }
    }
}

[HarmonyPatch(typeof(NCreature))]
public static class CreatureDeathVisualHarmonyPatch
{
    [HarmonyPatch(nameof(NCreature._Ready))]
    [HarmonyPostfix]
    [HarmonyPriority(Priority.Last)]
    public static void ReadyAlreadyDeadPostfix(NCreature __instance)
    {
        try
        {
            if (__instance?.Entity?.IsDead == true)
            {
                DeathVisualPatch.HandleCombatDeath(__instance, playDissolve: false);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] ReadyAlreadyDeadPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(NCreature.StartDeathAnim))]
    [HarmonyPostfix]
    public static void StartDeathAnimPostfix(NCreature __instance)
    {
        try
        {
            DeathVisualPatch.HandleCombatDeath(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] StartDeathAnimPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(NCreature.StartReviveAnim))]
    [HarmonyPostfix]
    public static void StartReviveAnimPostfix(NCreature __instance)
    {
        try
        {
            DeathVisualPatch.RestoreVisualForRevive(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] StartReviveAnimPostfix skipped: {ex.Message}");
        }
    }

    [HarmonyPatch("AnimTempRevive")]
    [HarmonyPostfix]
    public static void AnimTempRevivePostfix(NCreature __instance)
    {
        try
        {
            DeathVisualPatch.RestoreVisualForRevive(__instance);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] AnimTempRevivePostfix skipped: {ex.Message}");
        }
    }
}

[HarmonyPatch(typeof(NGameOverScreen), "MoveCreaturesToDifferentLayerAndDisableUi")]
public static class GameOverDeathVisualHarmonyPatch
{
    [HarmonyPrefix]
    public static void MoveCreaturesPrefix(out HashSet<NCreatureVisuals>? __state)
    {
        __state = null;
        try
        {
            __state = DeathVisualPatch.CollectPreReparentCombatSilentVisuals();
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] GameOverDeathVisualHarmonyPatch.Prefix skipped: {ex.Message}");
        }
    }

    [HarmonyPostfix]
    public static void MoveCreaturesPostfix(NGameOverScreen __instance, HashSet<NCreatureVisuals>? __state)
    {
        try
        {
            DeathVisualPatch.HandleGameOverCreatures(__instance, __state);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] GameOverDeathVisualHarmonyPatch skipped: {ex.Message}");
        }
    }
}
