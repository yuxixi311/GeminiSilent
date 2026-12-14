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
/// Module C-2：3 套星夜 P5 终结演出（Kill-Show）运行时只读调度器（"affects_gameplay": false）。
/// 严守 Gate A R02 铁律：
/// 1. 严格仅在 Hook.AfterCombatVictory（终结整场战斗）触发，每场战斗至多 1 次，优先级
///    kill_grand_finale (P1) > kill_shiv (P2) > kill_poison (P3)，绝不在战中击杀误触；
/// 2. [W2-A1] PoisonPower.Trigger() 为 async Task，严禁使用 [HarmonyFinalizer]！
///    通过 Prefix + Postfix(ref Task __result) 异步续体包装，跨全部 Accelerant 多次连跳累加单次结算总毒伤；
/// 3. [W2-A2] 决议窗口即时清零：AfterCardPlayed 清空 pending_shiv / _resolvingLocalGrandFinale / pending_grand_finale，
///    wrapped PoisonPower.Trigger() 的 finally 清空 pending_poison，任意非合格击杀立即清空 _pending，
///    BeforeCombatStart / AfterCombatEnd / AfterSideTurnStart 彻底复位，杜绝跨怪/跨回合残留误触；
/// 4. 纯视觉非阻塞 CanvasLayer(90) 挂载 res://gemini_silent_icons/scripts/hakimi_killshow_overlay.gd，
///    资源未打包时静默跳过，try/catch 全覆盖，绝不阻塞奖励界面与联机同步。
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

        public PoisonScope(Creature target)
        {
            Target = target;
        }
    }

    private static readonly List<PoisonScope> ActivePoisonScopes = new();
    private static int _sameTurnShivCount;
    private static bool _resolvingLocalGrandFinale;
    private static bool _firedThisCombat;
    private static KillShowKind _pendingKind = KillShowKind.None;
    private static int _pendingMetric;

    public static bool FiredThisCombat => _firedThisCombat;
    public static int SameTurnShivCount => _sameTurnShivCount;

    internal static void ResetCombatState()
    {
        _sameTurnShivCount = 0;
        _resolvingLocalGrandFinale = false;
        _firedThisCombat = false;
        _pendingKind = KillShowKind.None;
        _pendingMetric = 0;
        ActivePoisonScopes.Clear();
    }

    internal static void ResetPlayerTurnState()
    {
        _sameTurnShivCount = 0;
        _resolvingLocalGrandFinale = false;
        ClearPending();
    }

    internal static void ClearPending()
    {
        _pendingKind = KillShowKind.None;
        _pendingMetric = 0;
    }

    private static void LatchPending(KillShowKind kind, int metric)
    {
        // Higher priority (smaller numeric value) wins; equal priority updates metric
        if (_pendingKind == KillShowKind.None || kind <= _pendingKind)
        {
            _pendingKind = kind;
            _pendingMetric = Math.Max(1, metric);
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

                // [W2-A2] Clear pending_poison once PoisonPower.Trigger() completes so a mid-combat
                // poison kill on Enemy A can never leak into a later normal kill of Enemy B.
                if (_pendingKind == KillShowKind.Poison)
                {
                    ClearPending();
                }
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
                if (c != null && c.IsAlive && CreatureVisualsPatch.IsEligibleLocalSilent(c))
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
        if (cardPlay?.Card == null) return;
        if (!CreatureVisualsPatch.IsEligibleLocalSilent(cardPlay.Player?.Creature)) return;

        if (cardPlay.Card is Shiv)
        {
            _sameTurnShivCount++;
        }
        else if (cardPlay.Card is GrandFinale)
        {
            _resolvingLocalGrandFinale = true;
        }
    }

    internal static void OnAfterCardPlayed(CardPlay? cardPlay)
    {
        if (cardPlay?.Card == null) return;

        // [W2-A2] Resolution-window clear: AfterCombatVictory runs inside OnPlay BEFORE AfterCardPlayed!
        if (cardPlay.Card is GrandFinale)
        {
            _resolvingLocalGrandFinale = false;
            if (_pendingKind == KillShowKind.GrandFinale)
            {
                ClearPending();
            }
        }
        else if (cardPlay.Card is Shiv)
        {
            if (_pendingKind == KillShowKind.Shiv)
            {
                ClearPending();
            }
        }
    }

    internal static void OnAfterDamageReceived(
        ICombatState? combatState,
        Creature? target,
        DamageResult? result,
        ValueProp props,
        Creature? dealer,
        CardModel? cardSource)
    {
        if (target == null || !target.IsEnemy || result == null || _firedThisCombat) return;

        var cfg = GeminiSilentConfig.Instance;
        var isPoisonProps = (props & (ValueProp.Unblockable | ValueProp.Unpowered)) == (ValueProp.Unblockable | ValueProp.Unpowered);
        var activePoisonScope = isPoisonProps ? FindActivePoisonScopeFor(target) : null;

        // Accumulate across ALL Accelerant ticks inside the single PoisonPower.Trigger() resolution!
        if (activePoisonScope != null)
        {
            activePoisonScope.CumulativeDamage += Math.Max(0, (int)result.TotalDamage);
        }

        if (!result.WasTargetKilled) return;

        // Priority 1: Grand Finale (100% unconditional when combat ends)
        if (_resolvingLocalGrandFinale && cardSource is GrandFinale)
        {
            var sourceCreature = dealer ?? (!cardSource.IsCanonical ? cardSource.Owner?.Creature : null);
            if (sourceCreature == null || CreatureVisualsPatch.IsEligibleLocalSilent(sourceCreature))
            {
                LatchPending(KillShowKind.GrandFinale, Math.Max(1, (int)result.TotalDamage));
                return;
            }
        }

        // Priority 2: Shiv Chain (same-turn Shiv plays >= ShivKillChainThreshold)
        if (cardSource is Shiv)
        {
            var sourceCreature = dealer ?? (!cardSource.IsCanonical ? cardSource.Owner?.Creature : null);
            if (CreatureVisualsPatch.IsEligibleLocalSilent(sourceCreature)
                && _sameTurnShivCount >= cfg.ShivKillChainThreshold)
            {
                LatchPending(KillShowKind.Shiv, _sameTurnShivCount);
                return;
            }

            // Non-qualifying Shiv kill clears stale latch
            ClearPending();
            return;
        }

        // Priority 3: Poison Lethal Resolution (cumulative damage >= PoisonLethalDamageThreshold)
        if (activePoisonScope != null && HasAliveLocalSilent(combatState))
        {
            if (activePoisonScope.CumulativeDamage >= cfg.PoisonLethalDamageThreshold)
            {
                LatchPending(KillShowKind.Poison, activePoisonScope.CumulativeDamage);
                return;
            }

            // Non-qualifying Poison kill clears stale latch
            ClearPending();
            return;
        }

        // [W2-A2] ANY non-qualifying enemy kill (Strike/Slice/Potion/Thorns/etc.) clears stale latch!
        ClearPending();
    }

    internal static void OnAfterCombatVictory()
    {
        if (_firedThisCombat || _pendingKind == KillShowKind.None) return;

        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod || !cfg.EnableKillShow)
        {
            ClearPending();
            return;
        }

        var kind = _pendingKind;
        var metric = _pendingMetric;
        _firedThisCombat = true;
        ClearPending();

        var killShowId = kind switch
        {
            KillShowKind.GrandFinale => "kill_grand_finale",
            KillShowKind.Shiv        => "kill_shiv",
            KillShowKind.Poison      => "kill_poison",
            _                        => null,
        };

        if (killShowId == null) return;
        TryLaunchKillShowOverlay(killShowId, metric);
    }

    private static void TryLaunchKillShowOverlay(string killShowId, int metricValue)
    {
        try
        {
            if (!ResourceLoader.Exists(OverlayScriptPath)) return;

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

            if (overlay != null && GodotObject.IsInstanceValid(overlay) && overlay.HasMethod("play_kill_show"))
            {
                overlay.Call("play_kill_show", killShowId, metricValue);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow overlay launch skipped ({killShowId}): {ex.Message}");
        }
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
            KillShowPatch.ResetCombatState();
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow AfterCombatEnd skipped: {ex.Message}");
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

    [HarmonyPatch(nameof(Hook.AfterDamageReceived))]
    [HarmonyPostfix]
    public static void AfterDamageReceivedPostfix(
        ICombatState combatState,
        Creature target,
        DamageResult result,
        ValueProp props,
        Creature dealer,
        CardModel cardSource)
    {
        try
        {
            KillShowPatch.OnAfterDamageReceived(combatState, target, result, props, dealer, cardSource);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] KillShow AfterDamageReceived skipped: {ex.Message}");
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
