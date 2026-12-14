using System;
using System.Collections.Generic;
using System.Text;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

/// <summary>
/// 零玩法侵入的全量 92 张静默卡牌视觉演出 Hook（"affects_gameplay": false，Module B-1 / B-2 / B-3）：
/// - 仅在本地静默猎手打出 SilentCardPool 卡牌或衍生小刀（Shiv）时，通过只读 Postfix 规范化 cardKey
///   （优先 card.Id.Entry，兜底 CLR 类型名 snake_case）并安全采集单体目标与全场上可命中敌人的世界坐标，
///   调用 HakimiDirector.trigger_card_action_ex(cardKey, targetPositions, allEnemyPositions)（向下兼容 trigger_card_action）；
/// - 非静默/无色/诅咒/状态卡自动跳过或由 Director 安全返回 false，保持原版 Attack/Cast 演出不受干扰；
/// - 严守 EnableMod &amp;&amp; EnableSkeleton &amp;&amp; EnableCardDirector &amp;&amp; LocalPlayerOnly 联机隔离、try/catch 与
///   GodotObject.IsInstanceValid 铁律，绝不触碰任何数值、费用、效果、抽牌或随机数。
/// </summary>
[HarmonyPatch]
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

    private static bool TryGetCreatureVfxPosition(NCombatRoom combatRoom, Creature? targetCreature, out Vector2 pos)
    {
        pos = Vector2.Zero;
        if (targetCreature == null) return false;
        try
        {
            var node = combatRoom.GetCreatureNode(targetCreature);
            if (node == null || !GodotObject.IsInstanceValid(node)) return false;

            try
            {
                var visuals = node.Visuals;
                if (visuals != null
                    && GodotObject.IsInstanceValid(visuals)
                    && visuals.VfxSpawnPosition != null
                    && GodotObject.IsInstanceValid(visuals.VfxSpawnPosition))
                {
                    pos = node.VfxSpawnPosition;
                    return true;
                }
            }
            catch
            {
                // Fall back to GlobalPosition below
            }

            pos = node.GlobalPosition;
            return true;
        }
        catch
        {
            return false;
        }
    }

    [HarmonyPatch(typeof(Hook), nameof(Hook.BeforeCardPlayed))]
    [HarmonyPostfix]
    public static void BeforeCardPlayedPostfix(CardPlay cardPlay)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnableCardDirector) return;
            if (cardPlay?.Player == null || cardPlay.Card == null) return;
            if (cardPlay.Player.Character is not Silent) return;
            if (GeminiSilentConfig.LocalPlayerOnly && !LocalContext.IsMe(cardPlay.Player)) return;

            string? cardKey = ResolveCardKey(cardPlay);
            if (cardKey == null) return;

            var combatRoom = NCombatRoom.Instance;
            if (combatRoom == null || !GodotObject.IsInstanceValid(combatRoom)) return;

            var creature = cardPlay.Player.Creature;
            if (creature == null) return;

            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(creature);
            if (director == null) return;

            var targetPositions = new Godot.Collections.Array();
            if (cardPlay.Target != null && TryGetCreatureVfxPosition(combatRoom, cardPlay.Target, out var targetPos))
            {
                targetPositions.Add(targetPos);
            }

            var allEnemyPositions = new Godot.Collections.Array();
            try
            {
                IReadOnlyList<Creature>? hittableEnemies = null;
                if (creature.CombatState is CombatState cs)
                {
                    hittableEnemies = cs.HittableEnemies;
                }
                else if (creature.CombatState is ICombatState ics)
                {
                    hittableEnemies = ics.HittableEnemies;
                }

                if (hittableEnemies != null)
                {
                    foreach (var enemy in hittableEnemies)
                    {
                        if (enemy != null && enemy.IsAlive && TryGetCreatureVfxPosition(combatRoom, enemy, out var enemyPos))
                        {
                            allEnemyPositions.Add(enemyPos);
                        }
                    }
                }
            }
            catch (Exception ex)
            {
                GD.PushWarning($"[{ModEntry.ModId}] Safe enemy position collection skipped: {ex.Message}");
            }

            if (director.HasMethod("trigger_card_action_ex"))
            {
                director.Call("trigger_card_action_ex", cardKey, targetPositions, allEnemyPositions);
            }
            else
            {
                director.Call("trigger_card_action", cardKey);
            }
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
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton || !GeminiSilentConfig.EnableCardDirector) return true;
            if (string.IsNullOrEmpty(trigger)) return true;

            bool isGenericCardAnim = trigger.Equals("Attack", StringComparison.OrdinalIgnoreCase)
                                  || trigger.Equals("Cast", StringComparison.OrdinalIgnoreCase);
            if (!isGenericCardAnim) return true;

            var director = CreatureVisualsPatch.TryFindDirector(__instance);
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
