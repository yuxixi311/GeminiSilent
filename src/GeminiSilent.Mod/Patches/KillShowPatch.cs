using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Rooms;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.ValueProps;

namespace GeminiSilent.Patches;

/// <summary>
/// Module C-2 (v4.0)：3 套星夜 Atlus 终结演出（Kill-Show）运行时只读调度器 + 精确战斗遥测（"affects_gameplay": false）。
/// 严守 Gate A R02 铁律与 live sts2.dll DamageResult 数学真值：
/// 1. 严格仅在 Hook.AfterCombatVictory（终结整场战斗）触发，每场战斗至多 1 次，优先级
///    kill_grand_finale (P1) > kill_shiv (P2) > kill_poison (P3)，绝不在战中击杀误触；
/// 2. live IL 实测 DamageResult.TotalDamage = Blocked + Unblocked（不含 Overkill！），因此统一以
///    FullHitDamage(r) = BlockedDamage + UnblockedDamage + OverkillDamage 计算未截断的真实伤害，
///    同时修复低血量敌人毒爆被截断导致的阈值漏判，并精准提取 lethalDamage / overkillDamage / comboDamage；
/// 3. [W2-A1] PoisonPower.Trigger() 为 async Task，严禁使用 [HarmonyFinalizer]！
///    通过 Prefix + Postfix(ref Task __result) 异步续体包装，跨全部 Accelerant 多次连跳累加单次结算总毒伤与溢出伤；
/// 4. [v1.0.3] 只观察能包含致命伤的 AfterDamageGiven，胜利后再消费记录。
///    - 出牌路径：BeforeCardPlayed -> OnPlay -> AfterDamageGiven -> AfterCardPlayed -> ActionExecutor.CheckWinCondition -> EndCombatInternal -> AfterCombatEnd -> AfterCombatVictory；
///    - 毒杀路径：BeforeSideTurnStart -> AfterSideTurnStart -> PoisonPower.Trigger -> AfterDamageGiven -> Trigger 结束 -> StartTurn.CheckWinCondition -> EndCombatInternal -> AfterCombatEnd -> AfterCombatVictory；
///    因此严禁在 AfterCardPlayed / WrapPoisonTriggerTask.finally / AfterCombatEnd 提前清空 _pendingKind！
///    改由以下 4 道精确边界防残留误触：
///      (a) BeforeCardPlayed 入口立即 ClearPending()（出下一张牌说明前动作未结束战斗）；
///      (b) BeforeSideTurnStart / BeforeSideTurnEnd 立即 ClearPending()（跨回合/回合末结算前清零）；
///      (c) AfterDamageGiven 遇非合格击杀时清除旧记录，同一毒结算内已达标的记录保留；
///      (d) AfterCombatEnd 冻结记录，AfterCombatVictory 消费一次，播放层确认后才标记成功。新战斗清空状态。
/// 5. 纯视觉非阻塞 CanvasLayer(90) 挂载 res://gemini_silent_icons/scripts/hakimi_killshow_overlay.gd，
///    向 play_kill_show(killShowId, primaryMetric, lethalDamage, overkillDamage, comboDamage) 传递全量遥测，
///    资源缺失或播放失败时告警并跳过，不阻塞奖励界面与联机同步。
/// </summary>
public static class KillShowPatch
{
    public const string OverlayNodeName = "HakimiKillShowOverlay";
    public const string OverlayScriptPath = "res://gemini_silent_icons/scripts/hakimi_killshow_overlay.gd";
    public const int OverlayLayerIndex = 90;

    private enum KillShowKind
    {
        None = 0,
        GrandFinale = 1, // Priority 1 (Highest, 100% unconditional on combat-ending Grand Finale)
        Shiv = 2,        // Priority 2 (Same-turn Shiv count >= ShivKillChainThreshold)
        Poison = 3,      // Priority 3 (Cumulative PoisonPower.Trigger() lethal damage >= PoisonLethalDamageThreshold)
    }

    public sealed class PoisonScope
    {
        public Creature Target { get; }
        public int CumulativeDamage;
        public int OverkillDamage;

        public PoisonScope(Creature target)
        {
            Target = target;
        }
    }

    private static readonly List<PoisonScope> ActivePoisonScopes = new();
    private static int _sameTurnShivCount;
    private static int _sameTurnShivDamage;
    internal static CardPlay? ResolvingFinale { get; private set; }
    private static int _grandFinaleBatchDamage;
    private static int _grandFinaleBatchOverkill;
    private static bool _firedThisCombat;
    // Freeze the finishing hit at AfterCombatEnd. Later callbacks must not create or
    // replace a candidate between combat teardown and the victory notification.
    private static bool _damageWindowClosed;

    private static KillShowKind _pendingKind = KillShowKind.None;
    private static int _pendingPrimaryMetric;
    private static int _pendingLethalDamage;
    private static int _pendingOverkillDamage;
    private static int _pendingComboDamage;

    public static bool FiredThisCombat => _firedThisCombat;
    public static int SameTurnShivCount => _sameTurnShivCount;

    /// <summary>
    /// 经 live sts2.dll Creature.LoseHpInternal / CreatureCmd.GetDamageResults IL 验证：
    /// DamageResult.TotalDamage = BlockedDamage + UnblockedDamage（被目标剩余血量截断，不含溢出！）；
    /// 完整未截断单次打击/毒跳伤害 = BlockedDamage + UnblockedDamage + OverkillDamage。
    /// </summary>
    private static int FullHitDamage(DamageResult r)
    {
        return Math.Max(0, r.BlockedDamage)
             + Math.Max(0, r.UnblockedDamage)
             + Math.Max(0, r.OverkillDamage);
    }

    internal static void ResetCombatState()
    {
        _sameTurnShivCount = 0;
        _sameTurnShivDamage = 0;
        ResolvingFinale = null;
        _grandFinaleBatchDamage = 0;
        _grandFinaleBatchOverkill = 0;
        _firedThisCombat = false;
        _damageWindowClosed = false;
        ClearPending();
        ActivePoisonScopes.Clear();
    }

    internal static void ResetPlayerTurnState()
    {
        if (_damageWindowClosed) return;
        _sameTurnShivCount = 0;
        _sameTurnShivDamage = 0;
        ResolvingFinale = null;
        _grandFinaleBatchDamage = 0;
        _grandFinaleBatchOverkill = 0;
        ClearPending();
    }

    internal static void ClearTransientScopesOnly()
    {
        _damageWindowClosed = true;
        // Called at Hook.AfterCombatEnd (which runs strictly BEFORE Hook.AfterCombatVictory!).
        // Never wipe _pendingKind here, otherwise AfterCombatVictory cannot read the latched finisher!
        ResolvingFinale = null;
        _grandFinaleBatchDamage = 0;
        _grandFinaleBatchOverkill = 0;
        ActivePoisonScopes.Clear();
    }

    internal static void OnBeforeSideTurnStart(CombatSide side)
    {
        if (_damageWindowClosed) return;
        if (side == CombatSide.Player)
        {
            ResetPlayerTurnState();
        }
        else
        {
            // Runs strictly BEFORE enemy-turn PoisonPower.AfterSideTurnStart,
            // clearing any stale mid-combat player-turn latch without touching incoming Poison kills.
            ResolvingFinale = null;
            ClearPending();
        }
    }

    internal static void OnBeforeSideTurnEnd(CombatSide side)
    {
        if (_damageWindowClosed) return;
        // Runs before end-of-turn relics/cards (Stone Calendar, Bomb, etc.) so a mid-combat
        // Grand Finale or Shiv kill cannot leak into an end-of-turn relic lethal blow.
        ResolvingFinale = null;
        ClearPending();
    }

    internal static bool HasPendingFinale => _pendingKind == KillShowKind.GrandFinale;

    internal static void ClearPending()
    {
        _pendingKind = KillShowKind.None;
        _pendingPrimaryMetric = 0;
        _pendingLethalDamage = 0;
        _pendingOverkillDamage = 0;
        _pendingComboDamage = 0;
    }

    private static void LatchPending(
        KillShowKind kind,
        int primaryMetric,
        int lethalDamage,
        int overkillDamage,
        int comboDamage)
    {
        // Higher priority (smaller numeric value) wins; equal priority updates accumulated batch metrics
        if (_pendingKind == KillShowKind.None || kind <= _pendingKind)
        {
            _pendingKind = kind;
            _pendingPrimaryMetric = Math.Max(1, primaryMetric);
            _pendingLethalDamage = Math.Max(0, lethalDamage);
            _pendingOverkillDamage = Math.Max(0, overkillDamage);
            _pendingComboDamage = Math.Max(0, comboDamage);
        }
    }

    internal static PoisonScope? PushPoisonScope(PoisonPower? power)
    {
        try
        {
            var owner = power?.Owner;
            if (owner == null || !owner.IsEnemy) return null;
            var scope = new PoisonScope(owner);
            ActivePoisonScopes.Add(scope);
            return scope;
        }
        catch
        {
            return null;
        }
    }

    internal static async Task WrapPoisonTriggerTask(Task originalTask, PoisonScope? scope)
    {
        try
        {
            await originalTask;
        }
        finally
        {
            try
            {
                if (scope != null)
                {
                    ActivePoisonScopes.Remove(scope);
                }
                // [v1.0.1] Do NOT clear _pendingKind here!
                // Live sts2.dll StartTurn calls CheckWinCondition() -> EndCombatInternal() -> AfterCombatVictory()
                // AFTER PoisonPower.Trigger() completes. Stale mid-combat poison latches are cleared by
                // BeforeSideTurnStart(Player) / BeforeCardPlayed / non-poison lethal blows.
            }
            catch
            {
                // Never propagate cleanup errors into gameplay resolution
            }
        }
    }

    private static PoisonScope? FindActivePoisonScopeFor(Creature target)
    {
        for (var i = ActivePoisonScopes.Count - 1; i >= 0; i--)
        {
            if (ReferenceEquals(ActivePoisonScopes[i].Target, target))
            {
                return ActivePoisonScopes[i];
            }
        }
        return null;
    }

    private static bool HasAliveLocalSilent(ICombatState? combatState)
    {
        if (combatState is not CombatState cs) return false;
        try
        {
            foreach (var p in cs.Players)
            {
                var c = p?.Creature;
                if (c != null && c.IsAlive && CreatureVisualsPatch.IsLocalSilentOwner(c.Player))
                {
                    return true;
                }
            }
        }
        catch
        {
            return false;
        }
        return false;
    }

    internal static void OnBeforeCardPlayed(CardPlay? cardPlay)
    {
        if (_damageWindowClosed) return;
        // Any subsequent card being played proves the previous action did NOT end combat -> clear stale latch!
        ClearPending();

        if (cardPlay?.Card == null) return;
        if (!CreatureVisualsPatch.IsLocalSilentOwner(cardPlay.Player)) return;

        if (cardPlay.Card is Shiv)
        {
            _sameTurnShivCount++;
        }
        else if (cardPlay.Card is GrandFinale)
        {
            ResolvingFinale = cardPlay;
            _grandFinaleBatchDamage = 0;
            _grandFinaleBatchOverkill = 0;
        }
    }

    internal static void OnAfterCardPlayed(CardPlay? cardPlay)
    {
        if (cardPlay?.Card == null) return;

        // [v1.0.1] Live sts2.dll calls Hook.AfterCardPlayed BEFORE ActionExecutor.CheckWinCondition()!
        // Only clear the transient resolving flag here — NEVER clear _pendingKind before AfterCombatVictory!
        if (ReferenceEquals(ResolvingFinale, cardPlay))
        {
            ResolvingFinale = null;
        }
    }

    internal static void OnAfterDamageGiven(
        ICombatState? combatState,
        Creature? target,
        DamageResult? result,
        ValueProp props,
        Creature? dealer,
        CardModel? cardSource)
    {
        if (_damageWindowClosed || target == null || !target.IsEnemy || result == null) return;

        var fullHitDamage = FullHitDamage(result);
        var overkillDamage = Math.Max(0, result.OverkillDamage);

        // 1. Accumulate same-turn Shiv combo damage across ALL Shiv hits (lethal & non-lethal)
        var isLocalShiv = false;
        if (cardSource is Shiv)
        {
            var shivSource = dealer ?? (!cardSource.IsCanonical ? cardSource.Owner?.Creature : null);
            if (CreatureVisualsPatch.IsLocalSilentOwner(shivSource?.Player))
            {
                isLocalShiv = true;
                _sameTurnShivDamage += fullHitDamage;
            }
        }

        // 2. Accumulate Grand Finale AoE batch damage & overkill across ALL struck enemies
        //    (Allow cardSource is GrandFinale directly so Burst / auto-played Grand Finale also qualifies!)
        var isLocalGrandFinale = false;
        if (cardSource is GrandFinale)
        {
            var gfSource = dealer ?? (!cardSource.IsCanonical ? cardSource.Owner?.Creature : null);
            if ((gfSource != null && CreatureVisualsPatch.IsLocalSilentOwner(gfSource.Player))
                || (ReferenceEquals(ResolvingFinale?.Card, cardSource) && gfSource == null))
            {
                isLocalGrandFinale = true;
                _grandFinaleBatchDamage += fullHitDamage;
                _grandFinaleBatchOverkill += overkillDamage;
            }
        }

        // 3. Accumulate Poison resolution damage & overkill across ALL Accelerant ticks
        //    Unclipped by enemy Max HP / Current HP (e.g., 50 Poison on a 36-HP enemy counts as 50).
        var isPoisonProps = (props & (ValueProp.Unblockable | ValueProp.Unpowered)) == (ValueProp.Unblockable | ValueProp.Unpowered);
        var activePoisonScope = isPoisonProps ? FindActivePoisonScopeFor(target) : null;
        if (activePoisonScope != null)
        {
            var poisonTickDamage = Math.Max(fullHitDamage, Math.Max(0, CombatApi.IntendedHpLoss(result)));
            activePoisonScope.CumulativeDamage += poisonTickDamage;
            activePoisonScope.OverkillDamage += overkillDamage;
        }

        if (!result.WasTargetKilled) return;

        // Priority 1: Grand Finale (100% unconditional when combat ends; AoE sum across all struck enemies)
        if (isLocalGrandFinale)
        {
            LatchPending(
                KillShowKind.GrandFinale,
                primaryMetric: _grandFinaleBatchDamage,
                lethalDamage: _grandFinaleBatchDamage,
                overkillDamage: _grandFinaleBatchOverkill,
                comboDamage: _grandFinaleBatchDamage);
            return;
        }

        // Priority 2: Shiv Chain (same-turn Shiv plays >= ShivKillChainThreshold)
        if (cardSource is Shiv)
        {
            if (isLocalShiv && _sameTurnShivCount >= GeminiSilentConfig.ShivKillChainThreshold)
            {
                LatchPending(
                    KillShowKind.Shiv,
                    primaryMetric: _sameTurnShivCount,
                    lethalDamage: fullHitDamage,
                    overkillDamage: overkillDamage,
                    comboDamage: _sameTurnShivDamage);
                return;
            }

            // Non-qualifying Shiv kill clears stale latch
            ClearPending();
            return;
        }

        // Priority 3: Poison Lethal Resolution (cumulative unclipped damage >= PoisonLethalDamageThreshold)
        if (activePoisonScope != null && HasAliveLocalSilent(combatState))
        {
            if (activePoisonScope.CumulativeDamage >= GeminiSilentConfig.PoisonLethalDamageThreshold)
            {
                var bestPrimary = _pendingKind == KillShowKind.Poison
                    ? Math.Max(_pendingPrimaryMetric, activePoisonScope.CumulativeDamage)
                    : activePoisonScope.CumulativeDamage;
                var totalLethal = _pendingKind == KillShowKind.Poison
                    ? _pendingLethalDamage + activePoisonScope.CumulativeDamage
                    : activePoisonScope.CumulativeDamage;
                var totalOverkill = _pendingKind == KillShowKind.Poison
                    ? _pendingOverkillDamage + activePoisonScope.OverkillDamage
                    : activePoisonScope.OverkillDamage;
                LatchPending(
                    KillShowKind.Poison,
                    primaryMetric: bestPrimary,
                    lethalDamage: totalLethal,
                    overkillDamage: totalOverkill,
                    comboDamage: totalLethal);
                return;
            }

            // If another enemy ALREADY died to qualifying Poison (>= threshold) in this same enemy-turn tick,
            // do not let a weaker simultaneous poison death cancel the sweep! Otherwise clear stale non-poison latch.
            if (_pendingKind != KillShowKind.Poison)
            {
                ClearPending();
            }
            return;
        }

        // [W2-A2] ANY non-qualifying enemy kill (Strike/Slice/Potion/Thorns/etc.) clears stale latch!
        ClearPending();
    }

    internal static void OnAfterCombatVictory()
    {
        _damageWindowClosed = true;
        if (_firedThisCombat || _pendingKind == KillShowKind.None) return;

        if (!GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableKillShow)
        {
            ClearPending();
            return;
        }

        var kind = _pendingKind;
        var primaryMetric = _pendingPrimaryMetric;
        var lethalDamage = _pendingLethalDamage;
        var overkillDamage = _pendingOverkillDamage;
        var comboDamage = _pendingComboDamage;

        ClearPending();

        var killShowId = kind switch
        {
            KillShowKind.GrandFinale => "kill_grand_finale",
            KillShowKind.Shiv        => "kill_shiv",
            KillShowKind.Poison      => "kill_poison",
            _                        => null,
        };

        if (killShowId == null) return;
        _firedThisCombat = TryLaunchKillShowOverlay(killShowId, primaryMetric, lethalDamage, overkillDamage, comboDamage);
    }

    private static bool TryLaunchKillShowOverlay(
        string killShowId,
        int primaryMetric,
        int lethalDamage,
        int overkillDamage,
        int comboDamage)
    {
        try
        {
            if (!ResourceLoader.Exists(OverlayScriptPath))
                return ReportSkipped("overlay resource missing");

            var tree = Engine.GetMainLoop() as SceneTree;
            var root = tree?.Root;
            if (root == null || !GodotObject.IsInstanceValid(root))
                return ReportSkipped("scene root unavailable");

            var overlay = root.GetNodeOrNull<CanvasLayer>(OverlayNodeName);
            if (overlay == null || !GodotObject.IsInstanceValid(overlay))
            {
                var script = ResourceLoader.Load<Script>(OverlayScriptPath);
                if (script == null || !GodotObject.IsInstanceValid(script))
                    return ReportSkipped("overlay script unavailable");

                overlay = new CanvasLayer
                {
                    Name = OverlayNodeName,
                    Layer = OverlayLayerIndex,
                };
                overlay.SetScript(script);
                root.AddChild(overlay);
            }

            if (!GodotObject.IsInstanceValid(overlay) || !overlay.HasMethod("play_kill_show"))
                return ReportSkipped("playback method unavailable");

            if (overlay.HasMethod("set_locale"))
                overlay.Call("set_locale", LocalizationPatch.GetActiveLocaleCode());

            if (!overlay.Call("play_kill_show", killShowId, primaryMetric, lethalDamage, overkillDamage, comboDamage).AsBool())
                return ReportSkipped("playback rejected");

            GD.Print($"[{ModEntry.ModId}] KillShow playback started.");
            return true;
        }
        catch (Exception ex)
        {
            return ReportSkipped(ex.GetType().Name);
        }
    }

    private static bool ReportSkipped(string reason)
    {
        GD.PushWarning($"[{ModEntry.ModId}] KillShow skipped: {reason}.");
        return false;
    }
}

[HarmonyPatch(typeof(PoisonPower), nameof(PoisonPower.Trigger))]
public static class PoisonPowerTriggerKillShowPatch
{
    [HarmonyPrefix]
    public static void TriggerPrefix(PoisonPower __instance, out KillShowPatch.PoisonScope? __state)
    {
        __state = KillShowPatch.PushPoisonScope(__instance);
    }

    [HarmonyPostfix]
    public static void TriggerPostfix(ref Task __result, KillShowPatch.PoisonScope? __state)
    {
        if (__result == null) return;
        if (__state == null) return;
        __result = KillShowPatch.WrapPoisonTriggerTask(__result, __state);
    }
}

[HarmonyPatch(typeof(Hook))]
[HarmonyPriority(Priority.High)]
public static class KillShowHookPatches
{
    [HarmonyPatch(nameof(Hook.BeforeCombatStart))]
    [HarmonyPostfix]
    public static void BeforeCombatStartPostfix()
    {
        try
        {
            KillShowPatch.ResetCombatState();
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow BeforeCombatStart skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterCombatEnd))]
    [HarmonyPostfix]
    public static void AfterCombatEndPostfix()
    {
        try
        {
            // [v1.0.1] Hook.AfterCombatEnd runs BEFORE Hook.AfterCombatVictory!
            // Only clear transient scopes here; AfterCombatVictory consumes & clears _pendingKind,
            // and BeforeCombatStart resets full combat state on the next fight.
            KillShowPatch.ClearTransientScopesOnly();
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow AfterCombatEnd skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.BeforeSideTurnStart))]
    [HarmonyPostfix]
    public static void BeforeSideTurnStartPostfix(CombatSide side)
    {
        try
        {
            KillShowPatch.OnBeforeSideTurnStart(side);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow BeforeSideTurnStart skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.BeforeSideTurnEnd))]
    [HarmonyPostfix]
    public static void BeforeSideTurnEndPostfix(CombatSide side)
    {
        try
        {
            KillShowPatch.OnBeforeSideTurnEnd(side);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow BeforeSideTurnEnd skipped: {ex.Message}");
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
                KillShowPatch.ResetPlayerTurnState();
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow AfterSideTurnStart skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.BeforeCardPlayed))]
    [HarmonyPostfix]
    public static void BeforeCardPlayedPostfix(CardPlay cardPlay)
    {
        try
        {
            KillShowPatch.OnBeforeCardPlayed(cardPlay);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow BeforeCardPlayed skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterCardPlayed))]
    [HarmonyPostfix]
    public static void AfterCardPlayedPostfix(CardPlay cardPlay)
    {
        try
        {
            KillShowPatch.OnAfterCardPlayed(cardPlay);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow AfterCardPlayed skipped: {ex.Message}");
        }
    }

    // CreatureCmd.Damage reports every combat hit here, including poison with a null dealer.
    // AfterDamageReceived is skipped when WasTargetKilled && target.IsDead. Never subscribe to
    // both: surviving hits would inflate the combo and poison totals. Harmony binds "results" by name.
    [HarmonyPatch(nameof(Hook.AfterDamageGiven))]
    [HarmonyPostfix]
    public static void AfterDamageGivenPostfix(
        ICombatState combatState,
        Creature target,
        DamageResult results,
        ValueProp props,
        Creature? dealer,
        CardModel? cardSource)
    {
        try
        {
            KillShowPatch.OnAfterDamageGiven(combatState, target, results, props, dealer, cardSource);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow AfterDamageGiven skipped: {ex.Message}");
        }
    }

    [HarmonyPatch(nameof(Hook.AfterCombatVictory))]
    [HarmonyPostfix]
    public static void AfterCombatVictoryPostfix()
    {
        try
        {
            KillShowPatch.OnAfterCombatVictory();
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow AfterCombatVictory skipped: {ex.Message}");
        }
    }
}
