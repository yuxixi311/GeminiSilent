using System;
using System.Text;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

/// <summary>
/// 零玩法侵入的全量 92 张静默卡牌视觉演出 Hook（"affects_gameplay": false，Module B-1）：
/// - 仅在本地静默猎手打出 SilentCardPool 卡牌或衍生小刀（Shiv）时，通过只读 Postfix 将规范化
///   cardKey（优先 card.Id.Entry，兜底 CLR 类型名 snake_case）传给 HakimiDirector.trigger_card_action(cardKey)，
///   由数据驱动路由表 res://gemini_silent/data/card_action_routes.json 零改骨路由到已封版 17 组动画与流派边缘光；
/// - 非静默/无色/诅咒/状态卡自动跳过或由 Director 安全返回 false，保持原版 Attack/Cast 演出不受干扰；
/// - 严守 EnableMod &amp;&amp; EnableSkeleton &amp;&amp; EnableCardDirector &amp;&amp; LocalPlayerOnly 联机隔离、try/catch 与
///   GodotObject.IsInstanceValid 铁律，绝不触碰任何数值、费用、效果、抽牌或随机数。
/// </summary>
public static class CardActionPatch
{
    private static string ToSnakeCase(string name)
    {
        if (string.IsNullOrEmpty(name)) return string.Empty;

        var sb = new StringBuilder(name.Length + 8);
        for (int i = 0; i < name.Length; i++)
        {
            char c = name[i];
            if (char.IsUpper(c))
            {
                if (i > 0 && name[i - 1] != '_' &&
                    (char.IsLower(name[i - 1]) || (i + 1 < name.Length && char.IsLower(name[i + 1]))))
                {
                    sb.Append('_');
                }
                sb.Append(char.ToLowerInvariant(c));
            }
            else
            {
                sb.Append(c);
            }
        }
        return sb.ToString();
    }

    private static bool IsSilentOrShivCard(CardModel card, string? idEntry)
    {
        try
        {
            if (card.VisualCardPool is SilentCardPool) return true;
        }
        catch
        {
            // Fall through to ID / CLR class checks
        }

        if (!string.IsNullOrEmpty(idEntry) && idEntry.Equals("SHIV", StringComparison.OrdinalIgnoreCase))
        {
            return true;
        }

        return card.GetType().Name.Equals("Shiv", StringComparison.OrdinalIgnoreCase);
    }

    private static string? ResolveCardKey(CardPlay cardPlay)
    {
        var card = cardPlay.Card;
        if (card == null) return null;

        string? entry = null;
        try
        {
            entry = card.Id?.Entry;
        }
        catch
        {
            // Fallback to CLR card class name below
        }

        if (!IsSilentOrShivCard(card, entry)) return null;

        if (!string.IsNullOrWhiteSpace(entry))
        {
            return entry.Trim().ToLowerInvariant();
        }

        string snake = ToSnakeCase(card.GetType().Name);
        return string.IsNullOrEmpty(snake) ? null : snake;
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

            string? cardKey = ResolveCardKey(cardPlay);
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
