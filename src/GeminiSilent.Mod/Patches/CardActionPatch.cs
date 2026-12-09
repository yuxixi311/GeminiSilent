using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

/// <summary>
/// 零玩法侵入的卡牌专属视觉演出 Hook（"affects_gameplay": false）：
/// - 仅在本地玩家打出已实现的 10 张 Phase 1 静默卡牌时，通过只读 Postfix 通知
///   HakimiDirector.trigger_card_action(card_id) 播放对应 Spine 4.2 动作与 360° 边缘光；
/// - 严守 EnableMod &amp;&amp; EnableCardDirector &amp;&amp; LocalPlayerOnly 联机隔离、try/catch 与
///   GodotObject.IsInstanceValid 铁律，绝不触碰任何数值、费用、效果、抽牌或随机数。
/// </summary>
public static class CardActionPatch
{
    private static readonly Dictionary<string, string> Phase1CardMap = new(StringComparer.OrdinalIgnoreCase)
    {
        ["STRIKE_SILENT"] = "strike",
        ["STRIKESILENT"] = "strike",
        ["STRIKE"] = "strike",
        ["DEFEND_SILENT"] = "defend",
        ["DEFENDSILENT"] = "defend",
        ["DEFEND"] = "defend",
        ["NEUTRALIZE"] = "neutralize",
        ["SURVIVOR"] = "survivor",
        ["SHIV"] = "shiv",
        ["BLADE_DANCE"] = "blade_dance",
        ["BLADEDANCE"] = "blade_dance",
        ["DEADLY_POISON"] = "deadly_poison",
        ["DEADLYPOISON"] = "deadly_poison",
        ["ACROBATICS"] = "acrobatics",
        ["BACKFLIP"] = "backflip",
        ["AFTER_IMAGE"] = "after_image",
        ["AFTERIMAGE"] = "after_image",
    };

    private static string? ResolvePhase1CardKey(CardPlay cardPlay)
    {
        var card = cardPlay.Card;
        if (card == null) return null;

        try
        {
            string? entry = card.Id?.Entry;
            if (!string.IsNullOrEmpty(entry) && Phase1CardMap.TryGetValue(entry, out var mapped))
            {
                return mapped;
            }
        }
        catch
        {
            // Fallback to CLR card class name
        }

        string typeName = card.GetType().Name;
        return Phase1CardMap.TryGetValue(typeName, out var byType) ? byType : null;
    }

    private static Node? TryFindDirector(NCreature? creatureNode)
    {
        if (creatureNode == null || !GodotObject.IsInstanceValid(creatureNode)) return null;
        var visuals = creatureNode.Visuals;
        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return null;
        var dir = visuals.GetNodeOrNull<Node>("HakimiDirector");
        return (dir != null && GodotObject.IsInstanceValid(dir)) ? dir : null;
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.BeforeCardPlayed))]
    [HarmonyPostfix]
    public static void BeforeCardPlayedPostfix(CardPlay cardPlay)
    {
        try
        {
            var cfg = GeminiSilentConfig.Instance;
            if (!cfg.EnableMod || !cfg.EnableSkeleton || !cfg.EnableCardDirector) return;
            if (cardPlay?.Player == null || cardPlay.Card == null) return;
            if (cardPlay.Player.Character is not Silent) return;
            if (cfg.LocalPlayerOnly && !LocalContext.IsMe(cardPlay.Player)) return;

            string? cardKey = ResolvePhase1CardKey(cardPlay);
            if (cardKey == null) return;

            var combatRoom = NCombatRoom.Instance;
            if (combatRoom == null || !GodotObject.IsInstanceValid(combatRoom)) return;

            var creature = cardPlay.Player.Creature;
            if (creature == null) return;

            var creatureNode = combatRoom.GetCreatureNode(creature);
            var director = TryFindDirector(creatureNode);
            if (director == null) return;

            director.Call("trigger_card_action", cardKey);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe card action trigger skipped: {ex.Message}");
        }
    }

    /// <summary>
    /// 防止 STS2 在打出卡牌后紧随其后的通用 "Attack"/"Cast" 触发器在 0.30s 窗口内立刻覆盖专属 card_&lt;id&gt; 动作；
    /// 绝不拦截 "Hit" / "Die" / "Idle" 等受击与战败状态，100% 纯视觉。
    /// </summary>
    [HarmonyPatch(typeof(NCreature), nameof(NCreature.SetAnimationTrigger))]
    [HarmonyPrefix]
    public static bool SetAnimationTriggerPrefix(NCreature __instance, string trigger)
    {
        try
        {
            var cfg = GeminiSilentConfig.Instance;
            if (!cfg.EnableMod || !cfg.EnableSkeleton || !cfg.EnableCardDirector) return true;
            if (string.IsNullOrEmpty(trigger)) return true;

            bool isGenericCardAnim = trigger.Equals("Attack", StringComparison.OrdinalIgnoreCase)
                                  || trigger.Equals("Cast", StringComparison.OrdinalIgnoreCase);
            if (!isGenericCardAnim) return true;

            var director = TryFindDirector(__instance);
            if (director == null) return true;

            bool locked = director.Call("is_card_action_locked").AsBool();
            return !locked;
        }
        catch
        {
            return true;
        }
    }
}
