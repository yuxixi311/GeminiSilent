using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.CompilerServices;
using Godot;
using HarmonyLib;
using GeminiSilent.Patches;
using GeminiSilent;
using MegaCrit.Sts2.Core.Assets;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Cards;
using MegaCrit.Sts2.Core.Nodes.Cards;
using MegaCrit.Sts2.Core.Nodes.Cards.Holders;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.TestSupport;
using Config = GeminiSilent.GeminiSilentConfig;

public partial class Probe : Node
{
    const string SilentTrail = "res://scenes/vfx/card_trail_silent.tscn";

    public override async void _Ready()
    {
        try
        {
            TestMode.IsOn = true;
            LocalContext.NetId = 7;
            await Run();
            GD.Print("TRAIL_DONE");
            GetTree().Quit();
        }
        catch (Exception ex)
        {
            GD.Print("TRAIL_FAIL " + ex);
            GetTree().Quit(3);
        }
    }


    // Simulate an earlier cosmetic mod registering a closed generic prefix.
    // Repatching Create can lose its type argument when Harmony reloads it.
    static bool suppressTrail;
    static bool AllowCreate<T>(ref T? __result) where T : class
    {
        if (!suppressTrail) return true;
        __result = null;
        return false;
    }

    static NHandCardHolder drawHolder = null!;
    static bool Skip() => false;
    static bool PlaceCard(ref NHandCardHolder __result) { __result = drawHolder; return false; }

    async System.Threading.Tasks.Task TestDraw(Harmony h, NCard card, Player mine, Player peer, Player wrong)
    {
        var args=new[] {typeof(Tween),typeof(NCard),typeof(PileType),typeof(PileType?)};
        var append=AccessTools.Method(typeof(CardPileCmd),"AppendPileLerpTween",args);
        h.Patch(append,prefix:new HarmonyMethod(typeof(Probe), nameof(Skip)));
        h.Patch(AccessTools.Method(typeof(NPlayerHand),nameof(NPlayerHand.Add)),prefix:new HarmonyMethod(typeof(Probe),nameof(PlaceCard)));
        h.Patch(AccessTools.Method(typeof(NHandCardHolder),"_Ready"),prefix:new HarmonyMethod(typeof(Probe),nameof(Skip)));
        h.Patch(AccessTools.Method(typeof(NHandCardHolder),"_ExitTree"),prefix:new HarmonyMethod(typeof(Probe),nameof(Skip)));
        var hand = new NPlayerHand();
        var container = new Control();
        Set(hand,"CardHolderContainer",container);
        AddChild(container);
        drawHolder=new NHandCardHolder();
        Set(drawHolder,"CardNode",card);
        Set(drawHolder,"_targetPosition",new Vector2(1000,50));
        drawHolder.Position=new Vector2(100,300);
        container.AddChild(drawHolder);
        void Expect(bool expected, string label) {
            var amount=container.GetChildCount(true)-1;
            if (amount!=(expected?1:0)) throw new Exception("Draw "+label+" ribbon count "+amount);
            Check(container.GetChildCount()==1 && container.GetChild(0)==drawHolder,"holders unchanged");
            GD.Print("PASS DRAW "+label);
        }
        var model=card.Model!;
        void Add(PileType old=PileType.Draw, PileType pile=PileType.Hand, bool cancel=false){
            var t=container.CreateTween();
            t.TweenInterval(1.0);
            append.Invoke(null,new object[]{t,card,pile,old});
            if(cancel) t.Kill();
            hand.Add(card,-1);
            if(!cancel)t.Kill();
        }
        Config.EnableMod=Config.EnableCardFrame=Config.EnableExtendedCombatVfx=true;
        Config.EffectQuality=QualityPreset.High;
        hand.Add(card,-1);
        Expect(false,"no prior draw");
        Add(PileType.Play);
        Expect(false,"cancelled attack");
        Add(PileType.Draw,PileType.Discard);
        Expect(false,"shuffle has native trail");
        Add(cancel:true);
        Expect(false,"cancelled tween");
        Set(model,"_owner",peer);
        Add();
        Expect(false,"peer");
        Set(model,"_owner",wrong);
        Add();
        Expect(false,"other character");
        Set(model,"_owner",mine);
        Config.EnableMod=false;
        Add();
        Expect(false,"mod off");
        Config.EnableMod=true;
        Config.EnableCardFrame=false;
        Add();
        Expect(false,"frames off");
        Config.EnableCardFrame=true;
        Config.EnableExtendedCombatVfx=false;
        Add();
        Expect(false,"effects off");
        Config.EnableExtendedCombatVfx=true;
        Config.EffectQuality=QualityPreset.Low;
        Add();
        Expect(false,"low");
        Config.EffectQuality=QualityPreset.High;
        var modeField=AccessTools.Field(typeof(NPlayerHand),"_currentMode");
        modeField.SetValue(hand, Enum.ToObject(modeField.FieldType,2));
        Add();
        Expect(false,"selection");
        modeField.SetValue(hand, Enum.ToObject(modeField.FieldType,1));
        drawHolder.Hide();
        Add();
        Expect(false,"hidden");
        drawHolder.Show();
        var delayed=container.CreateTween();
        delayed.TweenInterval(1.0);
        append.Invoke(null,new object[]{delayed,card,PileType.Hand,PileType.Draw});
        Config.EnableExtendedCombatVfx=false;
        hand.Add(card,-1);
        Config.EnableExtendedCombatVfx=true;
        Expect(false,"effect switched off during deal");
        delayed.Kill();
        // A draw interrupted before Add can hand its node straight back to
        // the pool. Exercise the actual postfix with the game's tween alive.
        var pool = typeof(CardTrailPatch).Assembly.GetType("GeminiSilent.Patches.PooledCardVisualPatch", true)!;
        var returned = AccessTools.Method(pool, "Postfix");
        var pendingDraws = (ConditionalWeakTable<NCard, Tween>)AccessTools.Field(typeof(CardTrailPatch), "Drawing").GetValue(null)!;
        var abandoned = container.CreateTween();
        abandoned.TweenInterval(1.0);
        append.Invoke(null, new object[]{abandoned,card,PileType.Hand,PileType.Draw});
        Check(pendingDraws.TryGetValue(card, out var stored) && stored == abandoned, "draw recorded before return");
        returned.Invoke(null, new object[]{card,false});
        Check(pendingDraws.TryGetValue(card, out _), "skipped return keeps live draw");
        var parent = new Control();
        parent.AddChild(card);
        returned.Invoke(null, new object[]{card,true});
        Check(pendingDraws.TryGetValue(card, out _), "attached card keeps live draw");
        parent.RemoveChild(card);
        parent.Free();
        returned.Invoke(null, new object[]{card,true});
        returned.Invoke(null, new object[]{card,true});
        Check(!pendingDraws.TryGetValue(card, out _) && abandoned.IsRunning(), "pool drops binding without killing tween");
        hand.Add(card,-1);
        Expect(false,"reused card has no stale draw");
        abandoned.Kill();

        var gameTween = container.CreateTween();
        gameTween.TweenInterval(0.1);
        append.Invoke(null,new object[]{gameTween,card,PileType.Hand,PileType.Draw});
        gameTween.Parallel().TweenCallback(Callable.From(()=>{ hand.Add(card,-1); }));
        await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        Expect(true,"high in actual tween callback");
        var ribbon = (Node2D) container.GetChildren(true).First(x=>x is Node2D);
        GD.Print("DRAW RIBBON "+ribbon.Name);
        Check(ribbon.ShowBehindParent && ribbon.Material is CanvasItemMaterial {BlendMode:CanvasItemMaterial.BlendModeEnum.Add},"behind hand");
        int draws=0;
        ribbon.Draw+=()=>draws++;
        for(int i=0;i<8;i++) {
            drawHolder.Position+=new Vector2(75,-25);
            await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        }
        Check(draws>=1,"draw callback");
        GD.Print("DRAW PAINTS "+draws);
        await ToSignal(GetTree().CreateTimer(0.4), SceneTreeTimer.SignalName.Timeout);
        Expect(false,"expired");
        hand.Add(card,-1);
        Expect(false,"no double use");
        Config.EffectQuality=QualityPreset.Medium;
        Add();
        Expect(true,"medium");
        Set(drawHolder,"_targetPosition",drawHolder.Position);
        for(int i=0;i<4;i++) await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        Expect(false,"settled");
        Set(drawHolder,"_targetPosition",new Vector2(1000,50));
        Add();
        Expect(true,"mid-draw before switch");
        Config.EnableExtendedCombatVfx=false;
        for(int i=0;i<4;i++) await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        Expect(false,"mid-draw after switch");
        Config.EnableExtendedCombatVfx=true;
        Add();
        Expect(true,"re-draw");
        drawHolder.Free();
        for(int i=0;i<4;i++) await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
        ExpectMissing(container);
        container.Free();
        hand.Free();
        GD.Print("PASS DRAW early holder release");
    }
    static void ExpectMissing(Control container)=>Check(container.GetChildCount(true)==0,"release");

    static T Dummy<T>() => (T)RuntimeHelpers.GetUninitializedObject(typeof(T));
    static void Set(object target, string key, object? value)
    {
        var field = AccessTools.Field(target.GetType(), key)
            ?? AccessTools.Field(target.GetType(), $"<{key}>k__BackingField");
        if (field == null) throw new InvalidOperationException(key);
        field.SetValue(target, value);
    }
    static void Check(bool ok, string key) { if (!ok) throw new Exception("Check failed: " + key); }

    // In the isolated host only the room singleton and player data are synthetic.
    static NCombatRoom? room;
    static bool GetRoom(ref NCombatRoom? __result) { __result = room; return false; }
    static Player MakePlayer(ulong id, bool silent = true)
    {
        var owner = Dummy<Player>();
        Set(owner, "NetId", id);
        Set(owner, "Character", silent ? Dummy<Silent>() : Dummy<Ironclad>());
        var state = Dummy<PlayerCombatState>();
        Set(state, "DrawPile", Dummy<CardPile>());
        Set(state, "DiscardPile", Dummy<CardPile>());
        Set(owner, "PlayerCombatState", state);
        var actor = Dummy<Creature>();
        Set(actor, "Player", owner);
        var node = new NCreature();
        Set(node, "Entity", actor);
        room!.AddChild(node);
        ((List<NCreature>)room.CreatureNodes).Add(node);
        return owner;
    }

    static readonly string[] Tints = { "Trails/OuterTrail", "Trails/InnerTrail", "Sprites/Sprite2D2", "Sprites/Sprite2D3" };
    static readonly string[] Ramps = { "Sprites/BigSparks", "Sprites/LittleSparks" };

    static bool Purple(Color c) => c.B > c.R && c.R > c.G;

    static void Compare(string label, NCardTrailVfx fresh, NCardTrailVfx original, float gain)
    {
        bool styled = gain > 0;
        foreach (var path in Tints)
        {
            var before = original.GetNode<CanvasItem>(path);
            var after = fresh.GetNode<CanvasItem>(path);
            Check(before.Modulate.G > before.Modulate.B && after.Modulate.A == before.Modulate.A, path);
            Check(styled ? Purple(after.Modulate) : after.Modulate == before.Modulate, label + " " + path);
            Check(after.Material == before.Material, "shared additive material");
            if (before is Line2D line && after is Line2D other)
                Check(line.Gradient == other.Gradient && line.Width == other.Width, "native shape");
        }
        foreach (var path in Ramps)
        {
            var before = original.GetNode<CpuParticles2D>(path);
            var after = fresh.GetNode<CpuParticles2D>(path);
            var dust = path == Ramps[0];
            var scale = styled && !dust ? gain : 1;
            Check(after.Material == before.Material && before.Texture == after.Texture, "native texture/material");
            Check(after.Amount == before.Amount && before.Lifetime == after.Lifetime, "particle budget");
            Check(Mathf.IsEqualApprox(after.ScaleAmountMin, before.ScaleAmountMin * scale) &&
                  Mathf.IsEqualApprox(after.ScaleAmountMax, before.ScaleAmountMax * scale), "star size");
            var a = before.ColorRamp;
            var b = after.ColorRamp;
            Check(a.GetColor(0).G > a.GetColor(0).B && (a != b) == styled, "private ramp");
            Check(a.Offsets.SequenceEqual(b.Offsets), "gradient stops");
            for (int i = 0; i < b.GetPointCount(); i++)
            {
                var c = b.GetColor(i);
                Check(c.A == a.GetColor(i).A, "particle alpha");
                Check(styled ? (dust ? Purple(c) : c.B == 1 && c.G > 0.75f && c.R > 0.80f)
                             : c == a.GetColor(i), path + " ramp color");
            }
        }
        GD.Print("PASS " + label);
    }

    async System.Threading.Tasks.Task Run()
    {
        Check(ProjectSettings.LoadResourcePack(System.Environment.GetEnvironmentVariable("TRAIL_PCK")), "base PCK");
        var bridge = typeof(GodotObject).Assembly.GetType("Godot.Bridge.ScriptManagerBridge");
        AccessTools.Method(bridge, "LookupScriptsInAssembly").Invoke(null, new object[] { typeof(NCardTrailVfx).Assembly });
        var scene = GD.Load<PackedScene>(SilentTrail);
        PreloadManager.Cache.SetAsset(SilentTrail, scene);
        var native = scene.Instantiate<NCardTrailVfx>();
        var harmony = new Harmony("local.geminisilent.trail.qa");
        var factory = AccessTools.Method(typeof(NCardTrailVfx), nameof(NCardTrailVfx.Create),
            new[] { typeof(Control), typeof(string) });
        var prefix = AccessTools.Method(typeof(Probe), nameof(AllowCreate)).MakeGenericMethod(typeof(NCardTrailVfx));
        new Harmony("local.trail.qa.suppress").Patch(factory, prefix: new HarmonyMethod(prefix));
        harmony.CreateClassProcessor(typeof(CardTrailPatch)).Patch();
        Check(!Harmony.GetPatchInfo(factory).Owners.Contains(harmony.Id), "trail factory left untouched");
        harmony.Patch(AccessTools.PropertyGetter(typeof(NCombatRoom), "Instance"),
            prefix: new HarmonyMethod(typeof(Probe), nameof(GetRoom)));

        var card = new NCard();
        var shuffle = new NCardFlyShuffleVfx();
        room = new NCombatRoom();
        try
        {
            Config.EnableMod = Config.EnableCardFrame = Config.EnableExtendedCombatVfx = true;
            Config.LocalPlayerOnly = false;
            var mine = MakePlayer(7);
            var peer = MakePlayer(8);
            var wrong = MakePlayer(7, false);
            var model = Dummy<Shiv>();
            Check(NCardTrailVfx.Create(card, SilentTrail) == null, "null in test mode");
            TestMode.IsOn = false;
            suppressTrail = true;
            Check(NCardTrailVfx.Create(card, SilentTrail) == null, "suppressed by prior mod");
            suppressTrail = false;
            GD.Print("PASS generic factory prefix retained");
            void Case(string label, Control source, float gain = 0)
            {
                var trail = NCardTrailVfx.Create(source, SilentTrail)!;
                try
                {
                    Check(!trail.IsInsideTree() && trail.GetNode<Line2D>(Tints[0]).Modulate ==
                        native.GetNode<Line2D>(Tints[0]).Modulate, "unchanged before Ready");
                    AddChild(trail);
                    Check(trail.IsNodeReady(), "entered tree");
                    Compare(label, trail, native, gain);
                }
                finally { trail.Free(); }
            }
            Case("no model", card);
            Set(card, "_model", model);
            Case("canonical", card);
            Set(model, "IsMutable", true);
            Case("no owner", card);
            Set(model, "_owner", peer);
            Case("peer even when shared skins enabled", card);
            Set(model, "_owner", wrong);
            Case("other character", card);
            Set(model, "_owner", mine);
            LocalContext.NetId = null;
            Case("unknown local player", card);
            LocalContext.NetId = 7;
            Config.EnableMod = false;
            Case("mod disabled", card);
            Config.EnableMod = true;
            Config.EnableCardFrame = false;
            Case("frames disabled", card);
            Config.EnableCardFrame = true;
            Config.EffectQuality = QualityPreset.High;
            Case("high", card, 2.3f);
            Config.EnableExtendedCombatVfx = false;
            Case("no extra effects", card, 1);
            Config.EnableExtendedCombatVfx = true;
            Config.EffectQuality = QualityPreset.Low;
            Case("low", card, 1);
            Config.EffectQuality = QualityPreset.Medium;
            Case("medium", card, 1.65f);
            Set(shuffle, "_targetPile", peer.PlayerCombatState!.DrawPile);
            Case("peer shuffle", shuffle);
            Set(shuffle, "_targetPile", wrong.PlayerCombatState!.DrawPile);
            Case("other character shuffle", shuffle);
            Set(shuffle, "_targetPile", mine.PlayerCombatState!.DrawPile);
            Case("local shuffle to draw", shuffle, 1.65f);
            Set(shuffle, "_targetPile", mine.PlayerCombatState.DiscardPile);
            Case("local shuffle to discard", shuffle, 1.65f);
            var other = NCardTrailVfx.Create(card, SilentTrail)!;
            other.SceneFilePath = "res://scenes/vfx/card_trail_other.tscn";
            AddChild(other);
            Compare("custom path", other, native, 0);
            other.Free();
            CardTrailPatch.AfterTrailReady(other);

            var missing = scene.Instantiate<NCardTrailVfx>();
            CardTrailPatch.AfterTrailReady(missing);
            Compare("missing source", missing, native, 0);
            Set(missing, "_nodeToFollow", card);
            missing.GetNode("Sprites/Sprite2D3").Free();
            CardTrailPatch.AfterTrailReady(missing);
            Check(missing.GetNode<Line2D>(Tints[0]).Modulate == native.GetNode<Line2D>(Tints[0]).Modulate, "missing node");
            missing.Free();
            GD.Print("PASS missing node and freed instance");

            var live = NCardTrailVfx.Create(card, SilentTrail)!;
            AddChild(live);
            await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
            Compare("ready + first process", live, native, 1.65f);
            await live.FadeOut();
            for (int i = 0; i < 6 && GodotObject.IsInstanceValid(live); ++i)
                await ToSignal(GetTree(), SceneTree.SignalName.ProcessFrame);
            Check(!GodotObject.IsInstanceValid(live), "native fade-out freed trail");
            GD.Print("PASS cleanup");
            await TestDraw(harmony,card,mine,peer,wrong);
        }
        finally
        {
            card.Free();
            shuffle.Free();
            room.Free();
            native.Free();
        }
    }
}
