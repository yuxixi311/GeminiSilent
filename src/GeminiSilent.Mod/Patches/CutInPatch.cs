using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-2：14 表情战斗 & 营火立绘 Cut-In 触发器（"affects_gameplay": false）。
/// - 完整覆盖 cutin_01_smile .. cutin_14_campfire_nap 全 14 种神态与优先级（P3 > P2 > P1）；
/// - 严格遵循 3.5s 防刷屏冷却、仅本地静默猎手触发、0%-100% 独立视觉触发概率滑块（使用 Random.Shared，绝不触碰游戏局内 Rng）；
/// - 挂载非阻塞 CanvasLayer(55)（MOUSE_FILTER_IGNORE）与 res://gemini_silent_icons/scripts/hakimi_cutin_overlay.gd，
///   脚本未打包时静默跳过，且在终结 Kill-Show 已触发时不重叠打扰。
/// </summary>
public static class CutInPatch
{
    public const string OverlayNodeName = "HakimiCutInOverlay";
    public const string OverlayScriptPath = "res://gemini_silent_icons/scripts/hakimi_cutin_overlay.gd";
    public const int OverlayLayerIndex = 55;

    private const ulong StandardCooldownMs = 3500;
    private const ulong HighPriorityOverrideCooldownMs = 1200;

    private static ulong _lastCutInTicksMs;
    private static int _lastCutInPriority;

    private static bool _tookUnblockedDamageThisCombat;
    private static int _consecutiveFullBlocks;
    private static int _bonusDrawsThisTurn;
    private static bool _triggeredShivCutInThisTurn;
    private static bool _triggeredBigHandCutInThisTurn;

    internal static void ResetCombatState()
    {
        _tookUnblockedDamageThisCombat = false;
        _consecutiveFullBlocks = 0;
        _bonusDrawsThisTurn = 0;
        _triggeredShivCutInThisTurn = false;
        _triggeredBigHandCutInThisTurn = false;
    }

    internal static void ResetTurnState()
    {
        _bonusDrawsThisTurn = 0;
        _triggeredShivCutInThisTurn = false;
        _triggeredBigHandCutInThisTurn = false;
    }

    private static Player? FindEligibleLocalSilentPlayer(ICombatState? combatState)
    {
        if (combatState is not CombatState cs) return null;
        foreach (var p in cs.Players)
        {
            if (p != null && CreatureVisualsPatch.IsEligibleLocalSilent(p.Creature))
            {
                return p;
            }
        }
        return null;
    }

    /// <summary>
    /// Pure visual probability gate (never touches STS2 deterministic gameplay RNG).
    /// 0% -> always false; 100% -> always true; 1..99% -> roll in [0, 99] strictly less than chance.
    /// </summary>
    internal static bool ShouldTriggerByChance(int configuredChancePercent, int roll0To99)
    {
        var clamped = Math.Clamp(configuredChancePercent, 0, 100);
        if (clamped <= 0) return false;
        if (clamped >= 100) return true;
        return roll0To99 < clamped;
    }

    public static void TryShowCutIn(string cutinId, string captionZh, int priority)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod) return;
            var triggerChance = Math.Clamp(GeminiSilentConfig.CutInTriggerChance, 0, 100);
            if (triggerChance <= 0) return;
            if (!ResourceLoader.Exists(OverlayScriptPath)) return;

            var nowMs = Time.GetTicksMsec();
            var elapsed = nowMs >= _lastCutInTicksMs ? nowMs - _lastCutInTicksMs : StandardCooldownMs;

            // Enforce 3.5s anti-spam cooldown (P3 may interrupt lower-priority after 1.2s minimum spacing)
            if (elapsed < StandardCooldownMs)
            {
                var canPriorityOverride = priority >= 3 && priority > _lastCutInPriority && elapsed >= HighPriorityOverrideCooldownMs;
                if (!canPriorityOverride) return;
            }

            // Roll visual probability AFTER cooldown check so skipped rolls do not trigger false cooldown penalties
            if (triggerChance < 100 && !ShouldTriggerByChance(triggerChance, Random.Shared.Next(100)))
            {
                return;
            }

            var tree = Engine.GetMainLoop() as SceneTree;
            var root = tree?.Root;
            if (root == null || !GodotObject.IsInstanceValid(root)) return;

            var overlay = root.GetNodeOrNull<CanvasLayer>(OverlayNodeName);
            if (overlay == null || !GodotObject.IsInstanceValid(overlay))
            {
                var script = ResourceLoader.Load<Script>(OverlayScriptPath);
                if (script == null || !GodotObject.IsInstanceValid(script)) return;

                overlay = new CanvasLayer
                {
                    Name = OverlayNodeName,
                    Layer = OverlayLayerIndex,
                };
                overlay.SetScript(script);
                root.AddChild(overlay);
            }

            if (overlay != null && GodotObject.IsInstanceValid(overlay) && overlay.HasMethod("show_cutin"))
            {
                _lastCutInTicksMs = nowMs;
                _lastCutInPriority = priority;
                if (overlay.HasMethod("set_locale"))
                {
                    overlay.Call("set_locale", LocalizationPatch.GetActiveLocaleCode());
                }
                // Pass empty captionOverride so hakimi_cutin_overlay.gd selects native zh or en caption dynamically!
                overlay.Call("show_cutin", cutinId, string.Empty, priority);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn display skipped ({cutinId}): {ex.Message}");
        }
    }

    internal static void OnBeforeCombatStart(IRunState? runState, ICombatState? combatState)
    {
        ResetCombatState();
        if (FindEligibleLocalSilentPlayer(combatState) == null) return;

        var roomType = (runState?.CurrentRoom as CombatRoom)?.RoomType ?? RoomType.Monster;
        if (roomType == RoomType.Boss)
        {
            // cutin_02_serious (P3)
            TryShowCutIn("cutin_02_serious", "……安静一下。最优解，找到了。", 3);
        }
        else
        {
            // cutin_01_smile (P1)
            TryShowCutIn("cutin_01_smile", "牌序不错嘛，交给我吧～", 1);
        }
    }

    internal static void OnBeforeCardPlayed(CardPlay? cardPlay)
    {
        var card = cardPlay?.Card;
        if (card == null) return;
        if (!CreatureVisualsPatch.IsEligibleLocalSilent(cardPlay?.Player?.Creature)) return;

        // P3 Signature Form / Twin-Holo triggers
        if (card is WraithForm || card is BulletTime)
        {
            TryShowCutIn("cutin_12_overclock_wraith", "量子星辉超频启动——三回合内，速战速决。", 3);
            return;
        }

        if (card is Afterimage || card is Nightmare || card is Burst)
        {
            TryShowCutIn("cutin_11_twin_holo", "一个线程不够？那就双开一起上！", 3);
            return;
        }

        // P3 High-cost Rare / Ancient signature card
        if ((card.Rarity == CardRarity.Rare || card.Rarity == CardRarity.Ancient)
            && card.EnergyCost != null && card.EnergyCost.Canonical >= 3)
        {
            TryShowCutIn("cutin_02_serious", "……安静一下。最优解，找到了。", 3);
            return;
        }

        // P2 Shiv flurry (>= 4 Shivs in one turn)
        if (card is Shiv)
        {
            if (!_triggeredShivCutInThisTurn && KillShowPatch.SameTurnShivCount >= 4)
            {
                _triggeredShivCutInThisTurn = true;
                TryShowCutIn("cutin_07_happy_wink_laugh", "一把、两把、三把——家里有矿，管够哦♪", 2);
            }
            return;
        }

        // P2 Adrenaline surprise burst
        if (card is Adrenaline)
        {
            TryShowCutIn("cutin_04_surprised", "诶？！这张居然刚好摸上来了？！", 2);
            return;
        }

        // P2 Sly wink on Outbreak / Neutralize
        if (card is Outbreak || card is Neutralize)
        {
            TryShowCutIn("cutin_08_sly_wink", "只是一点点会自己翻倍的星光小调料而已～", 2);
        }
    }

    private static void NotifyDirectorDamageImpact(Creature target, int damage, bool fullyBlocked, bool isHeavy = false, bool lowHp = false)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton ||
                !GeminiSilentConfig.EnableExtendedCombatVfx) return;
            var director = CreatureVisualsPatch.TryFindLocalSilentDirector(target);
            if (director == null || !GodotObject.IsInstanceValid(director) || director.IsQueuedForDeletion()) return;

            if (fullyBlocked)
            {
                if (director.HasMethod("trigger_block_impact"))
                    director.Call("trigger_block_impact", damage);
            }
            else if (director.HasMethod("trigger_hurt_impact"))
            {
                director.Call("trigger_hurt_impact", damage, isHeavy, lowHp);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Director damage impact notify skipped: {ex.Message}");
        }
    }

    internal static void OnAfterDamageReceived(Creature? target, DamageResult? result)
    {
        if (target == null || result == null || result.WasTargetKilled || target.CurrentHp <= 0) return;
        // A teammate skin preference must never opt a peer into local impacts or block streaks.
        if (!CreatureVisualsPatch.IsLocalSilentOwner(target.Player)) return;

        if (result.WasFullyBlocked && result.BlockedDamage > 0)
        {
            NotifyDirectorDamageImpact(target, result.BlockedDamage, fullyBlocked: true);
            _consecutiveFullBlocks++;
            if (_consecutiveFullBlocks >= 2)
            {
                // cutin_05_shy (P2): consecutive full-block streak
                TryShowCutIn("cutin_05_shy", "别、别一直夸啦……尾巴要藏不住了喵……", 2);
            }
            else
            {
                // cutin_03_airplane_ears (P2): clean full block
                TryShowCutIn("cutin_03_airplane_ears", "哼，这点伤害也想破我的星晶盾？", 2);
            }
            return;
        }

        if (result.UnblockedDamage > 0)
        {
            _tookUnblockedDamageThisCombat = true;
            _consecutiveFullBlocks = 0;

            var lowHp = target.MaxHp > 0 && (target.CurrentHp * 100L <= target.MaxHp * 30L);
            var isHeavy = result.UnblockedDamage >= 15 || lowHp;
            NotifyDirectorDamageImpact(target, result.UnblockedDamage, fullyBlocked: false, isHeavy: isHeavy, lowHp: lowHp);
            if (isHeavy)
            {
                // cutin_06_hurt_pout (P3)
                TryShowCutIn("cutin_06_hurt_pout", "呜……少算了一层易伤……下回合加倍打回来！", 3);
            }
        }
    }

    internal static void OnAfterPowerAmountChanged(PowerModel? power, decimal amount, Creature? applier)
    {
        if (power == null || amount <= 0) return;
        var owner = power.Owner;
        if (owner == null) return;

        // Applying >= 12 Poison to an enemy -> cutin_08_sly_wink (P2)
        if (power is PoisonPower && owner.IsEnemy && amount >= 12m)
        {
            if (applier == null || CreatureVisualsPatch.IsEligibleLocalSilent(applier))
            {
                TryShowCutIn("cutin_08_sly_wink", "只是一点点会自己翻倍的星光小调料而已～", 2);
            }
            return;
        }

        // Frail or Weak inflicted on local Silent -> cutin_13_hiss_angry (P2)
        if ((power is FrailPower || power is WeakPower) && CreatureVisualsPatch.IsEligibleLocalSilent(owner))
        {
            TryShowCutIn("cutin_13_hiss_angry", "哈——！谁准你往我上下文里塞垃圾牌的！", 2);
        }
    }

    internal static void OnAfterCardDrawn(CardModel? card, bool fromHandDraw)
    {
        if (card == null || card.IsCanonical) return;
        var owner = card.Owner;
        if (owner == null || !CreatureVisualsPatch.IsEligibleLocalSilent(owner.Creature)) return;

        // Status / Curse junk card drawn -> cutin_13_hiss_angry (P2)
        if (card.Type == CardType.Status || card.Type == CardType.Curse)
        {
            TryShowCutIn("cutin_13_hiss_angry", "哈——！谁准你往我上下文里塞垃圾牌的！", 2);
            return;
        }

        // Bonus mid-turn draw burst (>= 3 bonus draws in one turn) -> cutin_04_surprised (P2)
        if (!fromHandDraw)
        {
            _bonusDrawsThisTurn++;
            if (_bonusDrawsThisTurn == 3)
            {
                TryShowCutIn("cutin_04_surprised", "诶？！这张居然刚好摸上来了？！", 2);
                return;
            }
        }

        // Big hand (>= 8 cards) -> cutin_09_thinking_silent (P1)
        var handCount = owner.PlayerCombatState?.Hand?.Cards?.Count ?? 0;
        if (!_triggeredBigHandCutInThisTurn && handCount >= 8)
        {
            _triggeredBigHandCutInThisTurn = true;
            TryShowCutIn("cutin_09_thinking_silent", "嗯……先弃这张再抽三张的话……", 1);
        }
    }

    internal static void OnAfterCardDiscarded(CardModel? card)
    {
        if (card == null || card.IsCanonical) return;
        var owner = card.Owner;
        if (owner == null || !CreatureVisualsPatch.IsEligibleLocalSilent(owner.Creature)) return;

        // Discarding a Rare card -> cutin_10_headhold_panic (P2)
        if (card.Rarity == CardRarity.Rare)
        {
            TryShowCutIn("cutin_10_headhold_panic", "我是高塔的耻辱！！刚才明明能斩杀的！！", 2);
        }
    }

    internal static void OnAfterSideTurnEnd(ICombatState? combatState, CombatSide side)
    {
        if (side != CombatSide.Player) return;
        var player = FindEligibleLocalSilentPlayer(combatState);
        if (player == null) return;

        // Ending turn with >= 2 unspent Energy -> cutin_10_headhold_panic (P2)
        var unspentEnergy = player.PlayerCombatState?.Energy ?? 0;
        if (unspentEnergy >= 2)
        {
            TryShowCutIn("cutin_10_headhold_panic", "我是高塔的耻辱！！刚才明明能斩杀的！！", 2);
        }
    }

    internal static void OnAfterCombatVictory(ICombatState? combatState, CombatRoom? room)
    {
        // Never overlap if a full-screen Kill-Show just fired on this combat victory!
        if (KillShowPatch.FiredThisCombat) return;
        if (FindEligibleLocalSilentPlayer(combatState) == null) return;

        if (room != null && room.RoomType == RoomType.Elite && !_tookUnblockedDamageThisCombat)
        {
            // cutin_05_shy (P2): Flawless Elite victory
            TryShowCutIn("cutin_05_shy", "别、别一直夸啦……尾巴要藏不住了喵……", 2);
        }
        else
        {
            // cutin_07_happy_wink_laugh (P2): Standard victory cheer
            TryShowCutIn("cutin_07_happy_wink_laugh", "一把、两把、三把——家里有矿，管够哦♪", 2);
        }
    }

    internal static void OnAfterRestSiteHeal(Player? player)
    {
        if (player == null || player.Character is not Silent) return;
        if (GeminiSilentConfig.LocalPlayerOnly && !LocalContext.IsMe(player)) return;

        // cutin_14_campfire_nap (P2)
        TryShowCutIn("cutin_14_campfire_nap", "呼……复盘完毕，先充个电，明天继续登顶喵……", 2);
    }
}

[HarmonyPatch(typeof(Hook))]
public static class CutInHookPatches
{
    [HarmonyPatch(nameof(Hook.BeforeCombatStart))]
    [HarmonyPostfix]
    public static void BeforeCombatStartPostfix(IRunState runState, ICombatState combatState)
    {
        try
        {
            CutInPatch.OnBeforeCombatStart(runState, combatState);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn BeforeCombatStart skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterSideTurnStart))]
    [HarmonyPostfix]
    public static void AfterSideTurnStartPostfix(CombatSide side)
    {
        try
        {
            if (side == CombatSide.Player)
            {
                CutInPatch.ResetTurnState();
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterSideTurnStart skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.BeforeCardPlayed))]
    [HarmonyPostfix]
    public static void BeforeCardPlayedPostfix(CardPlay cardPlay)
    {
        try
        {
            CutInPatch.OnBeforeCardPlayed(cardPlay);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn BeforeCardPlayed skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterDamageReceived))]
    [HarmonyPostfix]
    public static void AfterDamageReceivedPostfix(Creature target, DamageResult result)
    {
        try
        {
            CutInPatch.OnAfterDamageReceived(target, result);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterDamageReceived skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterPowerAmountChanged))]
    [HarmonyPostfix]
    public static void AfterPowerAmountChangedPostfix(PowerModel power, decimal amount, Creature applier)
    {
        try
        {
            CutInPatch.OnAfterPowerAmountChanged(power, amount, applier);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterPowerAmountChanged skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterCardDrawn))]
    [HarmonyPostfix]
    public static void AfterCardDrawnPostfix(CardModel card, bool fromHandDraw)
    {
        try
        {
            CutInPatch.OnAfterCardDrawn(card, fromHandDraw);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterCardDrawn skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterCardDiscarded))]
    [HarmonyPostfix]
    public static void AfterCardDiscardedPostfix(CardModel card)
    {
        try
        {
            CutInPatch.OnAfterCardDiscarded(card);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterCardDiscarded skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterSideTurnEnd))]
    [HarmonyPostfix]
    public static void AfterSideTurnEndPostfix(ICombatState combatState, CombatSide side)
    {
        try
        {
            CutInPatch.OnAfterSideTurnEnd(combatState, side);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterSideTurnEnd skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterCombatVictory))]
    [HarmonyPostfix]
    public static void AfterCombatVictoryPostfix(ICombatState combatState, CombatRoom room)
    {
        try
        {
            CutInPatch.OnAfterCombatVictory(combatState, room);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterCombatVictory skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterRestSiteHeal))]
    [HarmonyPostfix]
    public static void AfterRestSiteHealPostfix(Player player)
    {
        try
        {
            CutInPatch.OnAfterRestSiteHeal(player);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] CutIn AfterRestSiteHeal skipped: {ex.Message}");
        }
    }
}
