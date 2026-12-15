using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Threading.Tasks;
using Godot;
using HarmonyLib;
using GeminiSilent.Patches;
using MegaCrit.Sts2.Core.Hooks;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.ValueProps;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.TestSupport;
using Config = GeminiSilent.GeminiSilentConfig;

// Synthetic combatants and outer turn / victory events. The game executes damage,
// poison and hook dispatch. Harmony loads the selected binary, Godot its real overlay.
public partial class Probe : Node
{
    static int givenHits, receivedHits, fatalGiven, fatalReceived;

    static void ObserveGiven(DamageResult results)
    {
        givenHits++;
        if (results.WasTargetKilled) fatalGiven++;
    }

    static void ObserveReceived(DamageResult result)
    {
        receivedHits++;
        if (result.WasTargetKilled) fatalReceived++;
    }

    static T Fixture<T>() => (T)RuntimeHelpers.GetUninitializedObject(typeof(T));

    static void SetField(object o, string prop, object? v)
    {
        for (Type? t = o.GetType(); t != null; t = t.BaseType)
        {
            var f = t.GetField(prop, BindingFlags.Instance | BindingFlags.NonPublic | BindingFlags.Public | BindingFlags.DeclaredOnly)
             ?? t.GetField($"<{prop}>k__BackingField", BindingFlags.Instance | BindingFlags.NonPublic | BindingFlags.DeclaredOnly);
            if (f != null)
            {
                f.SetValue(o, v);
                return;
            }
        }
        throw new InvalidOperationException(prop);
    }

    static void Check(bool ok, string msg) { if (!ok) throw new Exception("Check failed: " + msg); }

    static string Env(string k) => System.Environment.GetEnvironmentVariable(k)!;

    public override void _Ready() { Callable.From(Start).CallDeferred(); }

    async void Start()
    {
        try
        {
            Check(ProjectSettings.LoadResourcePack(Env("PROBE_ICONS")), "PCK");
            await Run();
            GD.Print("PROBE_DONE");
            GetTree().Quit();
        }
        catch (Exception ex)
        {
            GD.Print("PROBE_FAIL " + ex);
            GetTree().Quit(3);
        }
    }

    async Task Run()
    {
        TestMode.IsOn = true;
        TranslationServer.SetLocale("zh_CN");
        LocalContext.NetId = 7;
        var h = new Harmony("local.qaprobe.dispatch");
        h.CreateClassProcessor(typeof(KillShowHookPatches)).Patch();
        if (Env("PROBE_EXPECT") == "1") h.CreateClassProcessor(typeof(CardActionPatch)).Patch();
        h.CreateClassProcessor(typeof(PoisonPowerTriggerKillShowPatch)).Patch();
        h.Patch(AccessTools.Method(typeof(Hook), nameof(Hook.AfterDamageGiven)), prefix: new HarmonyMethod(typeof(Probe), nameof(ObserveGiven)));
        h.Patch(AccessTools.Method(typeof(Hook), nameof(Hook.AfterDamageReceived)), prefix: new HarmonyMethod(typeof(Probe), nameof(ObserveReceived)));
        var asm = typeof(KillShowPatch).Assembly;
        GD.Print("MOD=" + asm.GetName().Version);
        Config.EnableMod = Config.EnableKillShow = Config.LocalPlayerOnly = true;
        Config.ShivKillChainThreshold = 2;
        Config.PoisonLethalDamageThreshold = 10;
        var ids = new[] { "kill_grand_finale", "kill_shiv", "kill_poison" };
        foreach (var id in ids) await Case(id, true);
        if (Env("PROBE_EXPECT") == "1")
        {
            Config.ShivKillChainThreshold = 4;
            Config.PoisonLethalDamageThreshold = 40;
            await Case(ids[1], true, "default");
            await Case(ids[2], true, "default");
            foreach (var id in ids.Skip(1)) await Case(id, false, "below");
            Config.EnableKillShow = false;
            foreach (var id in ids) await Case(id, false, "disabled");
            Config.EnableKillShow = true;
            Config.EnableMod = false;
            await Case(ids[0], false, "mod_off");
            Config.EnableMod = true;
            Config.LocalPlayerOnly = false;
            await Case(ids[0], false, "peer");
            await Case(ids[1], false, "peer");
            await Case(ids[0], false, "wrong_character");
            Config.LocalPlayerOnly = true;
            Config.ShivKillChainThreshold = 2;
            await Case(ids[1], false, "newturn");
            await Case(ids[0], false, "other_last");
            await Case(ids[0], false, "no_victory");
            await Case(ids[0], true, "after_reset");
            await Case(ids[0], true, "late_hit");
        }
        var layer = GetTree().Root.GetNodeOrNull<CanvasLayer>("HakimiKillShowOverlay");
        if (layer != null) layer.QueueFree();
        for (int i = 0; i < 8; i++) await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        // Dummy audio still runs on its own thread in a headless host.
        await Task.Delay(300);
        GC.Collect();
        GC.WaitForPendingFinalizers();
        GC.Collect();
        await Task.Delay(200);
        for (int i = 0; i < 4; i++) await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
    }

    async Task Case(string id, bool qualifies, string mode = "min")
    {
        givenHits = receivedHits = fatalGiven = fatalReceived = 0;
        var combat = new CombatState();
        var playerOwner = Fixture<Player>();
        SetField(playerOwner, "ExtraFields", Activator.CreateInstance(typeof(Player).GetProperty("ExtraFields")!.PropertyType));
        SetField(playerOwner, "NetId", mode == "peer" ? 8UL : 7UL);
        SetField(playerOwner, "Character", mode == "wrong_character" ? Fixture<Ironclad>() : Fixture<Silent>());
        SetField(playerOwner, "_runState", combat.RunState);
        var ally = new Creature(playerOwner, 40, 40) { CombatState = combat };
        SetField(playerOwner, "Creature", ally);
        SetField(combat, "_allies", new List<Creature> { ally });
        var count = id == "kill_shiv" ? Config.ShivKillChainThreshold - (mode == "below" ? 1 : 0) : 1;
        int hp = (count - 1) * 3 + 2;
        var target = new Creature((Player)null!, hp, hp) { CombatState = combat };
        SetField(target, "Side", CombatSide.Enemy);
        var ctx = new ThrowingPlayerChoiceContext();
        await Hook.BeforeCombatStart(combat.RunState, combat);
        await Hook.BeforeSideTurnStart(combat, CombatSide.Player, new[] { ally });
        if (id == "kill_poison")
        {
            var poison = Fixture<PoisonPower>();
            SetField(poison, "IsMutable", true);
            SetField(poison, "_amount", Config.PoisonLethalDamageThreshold - (mode == "below" ? 1 : 0));
            SetField(poison, "_owner", target);
            await Hook.BeforeSideTurnStart(combat, CombatSide.Enemy, new[] { target });
            await poison.Trigger();
        }
        else
        {
            for (int i = 0; i < count; i++)
            {
                if (mode == "newturn" && i == 1) await Hook.BeforeSideTurnStart(combat, CombatSide.Player, new[] { ally });
                CardModel card = id == "kill_shiv" ? Fixture<Shiv>() : Fixture<GrandFinale>();
                SetField(card, "IsMutable", true);
                SetField(card, "_owner", playerOwner);
                var play = Fixture<CardPlay>();
                SetField(play, "Player", playerOwner);
                SetField(play, "Card", card);
                SetField(play, "Target", target);
                await Hook.BeforeCardPlayed(combat, play);
                await CreatureCmd.Damage(ctx, target, count == 1 ? 10m : 3m, (ValueProp)0, ally, card, play);
                await Hook.AfterCardPlayed(combat, ctx, play);
            }
        }
        GD.Print($"TRACE {id} hp={target.CurrentHp} given={givenHits} received={receivedHits} " +
                 $"fatal_given={fatalGiven} fatal_received={fatalReceived} count={KillShowPatch.SameTurnShivCount}");
        Check(target.IsDead && fatalGiven == 1 && fatalReceived == 0, "fatal dispatch");
        Check(!KillShowPatch.FiredThisCombat, "victory only");
        if (mode == "other_last")
        {
            var last = new Creature((Player)null!, 4, 4) { CombatState = combat };
            SetField(last, "Side", CombatSide.Enemy);
            await CreatureCmd.Damage(ctx, last, 9m, (ValueProp)0, ally, null, null);
        }
        await Hook.AfterCombatEnd(combat.RunState, combat, null!);
        // Even an out-of-order hit during cleanup cannot replace the finishing hit.
        if (mode == "late_hit")
        {
            var late = new Creature((Player)null!, 1, 1) { CombatState = combat };
            SetField(late, "Side", CombatSide.Enemy);
            await CreatureCmd.Damage(ctx, late, 2m, (ValueProp)0, ally, null, null);
            Check(late.IsDead && fatalGiven == 2, "late dispatch");
        }
        if (mode == "no_victory")
        {
            Check(!KillShowPatch.FiredThisCombat, "no victory");
            GD.Print("RESULT no_victory PASS");
            return;
        }
        await Hook.AfterCombatVictory(combat.RunState, combat, null!);
        await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        var layer = GetTree().Root.GetNodeOrNull<CanvasLayer>("HakimiKillShowOverlay");
        var active = layer != null && layer.HasMethod("is_active") && layer.Call("is_active").AsBool();
        var match = active && layer!.Get("_kill_id").AsString() == id;
        GD.Print($"RESULT {mode} {id} fired={KillShowPatch.FiredThisCombat} active={active} match={match}");
        if (active)
        {
            Check(layer!.Get("_has_video").AsBool(), "video ready");
            Check(layer.Get("_video_player").AsGodotObject() is VideoStreamPlayer player && player.IsPlaying(), "media started");
            Check(layer.Get("_metric_value").AsInt32() == (id == "kill_shiv" ? count : id == "kill_poison" ? Config.PoisonLethalDamageThreshold : 10), "expected metric");
            Check(layer.Get("_combo_damage").AsInt32() == (id == "kill_shiv" ? count * 3 : id == "kill_poison" ? Config.PoisonLethalDamageThreshold : 10), "no damage double count");
            await Task.Delay(65);
            layer.Call("dismiss_kill_show");
            await Hook.AfterCombatVictory(combat.RunState, combat, null!);
            Check(!layer.Call("is_active").AsBool(), "one event per battle");
        }
        bool expected = Env("PROBE_EXPECT") == "1" && qualifies;
        Check(active == expected && match == expected && KillShowPatch.FiredThisCombat == expected, "expected state " + id);
    }
}
