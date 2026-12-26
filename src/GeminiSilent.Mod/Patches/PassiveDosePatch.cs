using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Combat;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Commands;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.GameActions.Multiplayer;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Powers;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;
using MegaCrit.Sts2.Core.Nodes.Vfx;
using MegaCrit.Sts2.Core.Nodes.Vfx.Ui;
using MegaCrit.Sts2.Core.Runs;
using System.Reflection;

namespace GeminiSilent.Patches;

// A draw or a turn start, never a guessed association from time, last applier,
// card text or target. First applications and increments use the same scope.
[HarmonyPatch]
internal static class PassiveDoseScope
{
    // PowerModel.Applier may belong to the first stack. Use this invocation's
    // applier for a remote player's existing UI only, never a local proc stamp.
    internal abstract record Link(PowerModel Power);
    internal sealed record Claim(PowerModel Power, PowerModel Source, LivingEffectScope.Stamp Stamp) : Link(Power);
    internal sealed record Remote(PowerModel Power, Creature Applier) : Link(Power);
    private static readonly AsyncLocal<Link?> Current = new();
    internal static Link? Dose => Current.Value;

    [HarmonyTargetMethods]
    private static IEnumerable<MethodBase> Targets()
    {
        yield return AccessTools.DeclaredMethod(typeof(PowerCmd), nameof(PowerCmd.Apply),
            [typeof(PlayerChoiceContext),typeof(PowerModel),typeof(Creature),typeof(decimal),typeof(Creature),typeof(CardModel),typeof(bool)]);
        yield return AccessTools.DeclaredMethod(typeof(PowerCmd), nameof(PowerCmd.ModifyAmount),
            [typeof(PlayerChoiceContext),typeof(PowerModel),typeof(decimal),typeof(Creature),typeof(CardModel),typeof(bool)]);
    }
    [HarmonyPrefix]
    private static void Enter(PowerModel power, Creature? applier, CardModel? cardSource, bool silent, out Link? __state)
    {
        __state=Current.Value;
        if (__state!=null) Current.Value=null;
        try
        {
            if (silent || power is not PoisonPower || applier==null) return;
            if (NGame.IsMainThread() && LocalContext.NetId.HasValue &&
                applier.Player is { Character: Silent } player && !LocalContext.IsMe(player) &&
                ReferenceEquals(player.Creature,applier) &&
                (cardSource == null || ReferenceEquals(cardSource.Owner, player)) &&
                RunManager.Instance.NetService?.Type is NetGameType.Host or NetGameType.Client)
            {
                Current.Value = new Remote(power,applier);
                return;
            }
            if (cardSource!=null || LivingEffectScope.Current is not { Source: { } source } stamp ||
                source is not (CorrosiveWavePower or NoxiousFumesPower) || !ReferenceEquals(source.Owner,applier)) return;
            Current.Value=new Claim(power,source,stamp);
        }
        catch(Exception e){PoisonImpactPatch.Fail(e);}
    }
    [HarmonyFinalizer]
    private static void Leave(Link? __state)
    {
        if(!ReferenceEquals(Current.Value,__state)) Current.Value=__state;
    }
}

[HarmonyPatch]
internal static class PassiveDosePatch
{
    [ThreadStatic] private static Entry? current;
    private sealed class Entry(PassiveDoseScope.Link observation,Creature target,int amount,Vector2 spot)
    {
        internal readonly PassiveDoseScope.Link Observation=observation;
        internal readonly Creature Target=target;
        internal readonly int Amount=amount;
        internal readonly Vector2 Spot=spot;
        internal bool Armed,Used,CrowdDose;
        internal NPowerAppliedDebuffVfx? Flash;
        private Entry? prior;
        internal void Open(){if(Armed){prior=current;current=this;}}
        internal void Close(){if(ReferenceEquals(current,this))current=prior;prior=null;Armed=false;}
    }
    private static bool Live(Node? n)=>GodotObject.IsInstanceValid(n)&&!n!.IsQueuedForDeletion()&&n.IsInsideTree();
    private static bool Eligible(PowerModel source, Creature target)
    {
        if(!NGame.IsMainThread()||!CombatManager.Instance.IsInProgress||!target.IsEnemy||!target.IsAlive||
           RunManager.Instance.NetService?.Type!=NetGameType.Singleplayer||target.CombatState is not {} state||
           state.Players.Count!=1||state.Enemies.Count!=1||!ReferenceEquals(state.Enemies[0],target)||
           !ReferenceEquals(state.Players[0].Creature,source.Owner)||source.Amount<=0||
           !source.Owner.Powers.Any(p=>ReferenceEquals(p,source)))return false;
        return GeminiSilentConfig.EnablePersistentStatusAuras &&
            PoisonImpactPatch.CanArrange(GeminiSilentConfig.PresentationEnabled,GeminiSilentConfig.EnableSkeleton,
              GeminiSilentConfig.EnableCardDirector,GeminiSilentConfig.EnableExtendedCombatVfx,
              CreatureVisualsPatch.IsLocalSilentOwner(source.Owner.Player),(int)GeminiSilentConfig.EffectQuality)
            && Live(CreatureVisualsPatch.TryFindLocalSilentDirector(source.Owner));
    }

    // Local HUD readability for a real teammate's real increase. There is no
    // borrowed wave, no companion animation and no change to the remote actor.
    internal static bool RemoteEligible(Creature ally, Creature target)
    {
        if (!NGame.IsMainThread() || !CombatManager.Instance.IsInProgress ||
            RunManager.Instance.NetService?.Type is not (NetGameType.Host or NetGameType.Client) ||
            !LocalContext.NetId.HasValue || ally.Player is not { Character: Silent } player ||
            !ReferenceEquals(ally,player.Creature) || LocalContext.IsMe(player) || !ally.IsAlive ||
            !target.IsEnemy || !target.IsAlive || target.CombatState is not {} state ||
            !ReferenceEquals(ally.CombatState,state) || state.Players.Count < 2 ||
            !state.Players.Contains(player) || !state.Enemies.Contains(target) ||
            !GeminiSilentConfig.EnablePersistentStatusAuras) return false;
        foreach (var local in state.Players)
            if (CreatureVisualsPatch.IsLocalSilentOwner(local))
                return PoisonImpactPatch.CanArrange(GeminiSilentConfig.PresentationEnabled,GeminiSilentConfig.EnableSkeleton,
                    GeminiSilentConfig.EnableCardDirector,GeminiSilentConfig.EnableExtendedCombatVfx,
                    true,(int)GeminiSilentConfig.EffectQuality) &&
                    Live(CreatureVisualsPatch.TryFindLocalSilentDirector(local.Creature));
        return false;
    }

    private static bool StillEligible(Entry e) => e.Observation switch
    {
        PassiveDoseScope.Remote peer => RemoteEligible(peer.Applier,e.Target),
        PassiveDoseScope.Claim claim => e.CrowdDose ? TideImpact.Eligible(claim.Source,e.Target) : Eligible(claim.Source,e.Target),
        _ => false
    };

    // Both powers create their own gas before PowerCmd.Apply. Native
    // AddChildSafely enters _Ready synchronously in a ready combat layer.
    // Deferred calls without the exact ambient owner stay completely native.
    [HarmonyPatch(typeof(NGaseousImpactVfx),nameof(NGaseousImpactVfx._Ready))]
    [HarmonyPrefix]
    private static void SeatGas(NGaseousImpactVfx __instance)
    {
        try
        {
            var cloud=__instance;
            TideImpact.WatchCrowdCloud(cloud);
            if(LivingEffectScope.Current is not { Source: {} source, Fired:false } ||
               source is not (CorrosiveWavePower or NoxiousFumesPower) ||
               source.Owner.CombatState?.Enemies is not { Count:1 } enemies ||
               !Eligible(source,enemies[0]) || !Live(cloud) ||
               NCombatRoom.Instance is not {} room ||
               room.CombatVfxContainer is not {} layer || !Live(layer)||!layer.IsNodeReady()||
               cloud.GetParent()!=layer || room.GetCreatureNode(enemies[0]) is not {} model||
               !Live(model)||!ReferenceEquals(model.Entity,enemies[0])||!Live(model.Hitbox)||
               model.Hitbox.GetViewport()!=layer.GetViewport()||
               !cloud.Position.IsEqualApprox(model.VfxSpawnPosition)||
               !cloud.Scale.IsEqualApprox(Vector2.One)||!Mathf.IsZeroApprox(cloud.Rotation)||
               !cloud.Modulate.IsEqualApprox(new Color("83eb85")))return;
            var canvas=layer.GetGlobalTransformWithCanvas();
            if(!canvas.IsFinite()||Mathf.Abs(canvas.Determinant())<0.000001f||
               !PoisonImpactPatch.Bounds(canvas.AffineInverse()*model.Hitbox.GetGlobalTransformWithCanvas(),
                   model.Hitbox.Size,out var chest,out var size))return;
            float factor=Mathf.Min(.32f,Mathf.Min(size.X/840f,size.Y/980f));
            if(factor<.08f)return;
            // No materials, emission seeds, lifetime or shared textures are modified.
            // Scale before native Restart so both local and world emitters use this origin.
            cloud.Position=chest;
            cloud.Scale*=factor;
            cloud.Modulate=new Color(cloud.Modulate,cloud.Modulate.A*.42f);
            PoisonImpactPatch.Log("passive_gas",source is CorrosiveWavePower?"corrosive_wave":"noxious_fumes",
                FormattableString.Invariant($"x={chest.X:F1} y={chest.Y:F1} factor={factor:F3}"));
        }
        catch(Exception ex){PoisonImpactPatch.Fail(ex);}
    }

    // Bracket only the native deferred AddChild callbacks for this exact power.
    [HarmonyPatch(typeof(NCreature),"OnPowerIncreased",typeof(PowerModel),typeof(int),typeof(bool))]
    [HarmonyPrefix]
    private static void Before(NCreature __instance,PowerModel power,int amount,bool silent,out Entry? __state)
    {
        __state=null;
        try
        {
            if(silent||amount<1||power is not PoisonPower||power.Amount<=0||
               PassiveDoseScope.Dose is not {} observation||!ReferenceEquals(observation.Power,power)||
               !ReferenceEquals(__instance.Entity,power.Owner))return;
            bool compact;
            if (observation is PassiveDoseScope.Remote peer)
            {
                if (!RemoteEligible(peer.Applier,power.Owner)) return;
                compact=true;
            }
            else if (observation is PassiveDoseScope.Claim dose &&
                     ReferenceEquals(dose.Stamp,LivingEffectScope.Current) && ReferenceEquals(dose.Stamp.Source,dose.Source))
            {
                compact=!Eligible(dose.Source,power.Owner);
                bool tide=false;
                if (dose.Source is CorrosiveWavePower && (int)GeminiSilentConfig.EffectQuality>0)
                {
                    try { tide=TideImpact.Spawn(__instance,dose,amount); }
                    catch(Exception ex){PoisonImpactPatch.Fail(ex);}
                }
                // Tier 0 has no custom wave; still seat the existing native title.
                if (compact && !tide && !TideImpact.Eligible(dose.Source,power.Owner)) return;
            }
            else return;
            var e=new Entry(observation,power.Owner,amount,__instance.PowerAppliedVfxSpawnPosition)
            {CrowdDose=compact};
            Callable.From(e.Open).CallDeferred();
            __state=e;
        }
        catch(Exception e){PoisonImpactPatch.Fail(e);}
    }
    [HarmonyPatch(typeof(NCreature),"OnPowerIncreased",typeof(PowerModel),typeof(int),typeof(bool))]
    [HarmonyPostfix]
    private static void After(Entry? __state)
    {
        if(__state==null)return;
        try{Callable.From(__state.Close).CallDeferred();__state.Armed=true;}
        catch(Exception e){PoisonImpactPatch.Fail(e);}
    }
    [HarmonyPatch(typeof(NPowerAppliedDebuffVfx),nameof(NPowerAppliedDebuffVfx._Ready))]
    [HarmonyPostfix]
    private static void Flash(NPowerAppliedDebuffVfx __instance)
    {
        try
        {
            if(current is {Armed:true,Used:false,Flash:null} e&&Live(__instance)&&
                __instance.GetParent()==NCombatRoom.Instance?.CombatVfxContainer&&
                __instance.Position.IsEqualApprox(e.Spot))e.Flash=__instance;
        }
        catch(Exception e){PoisonImpactPatch.Fail(e);}
    }
    [HarmonyPatch(typeof(NPowerAppliedVfx),nameof(NPowerAppliedVfx._Ready))]
    [HarmonyPostfix]
    private static void Place(NPowerAppliedVfx __instance)
    {
        try
        {
            var v=__instance;
            if(current is not {Armed:true,Used:false,Flash:{} flash} e||!Live(v)||!Live(flash)||
               !PowerBadgePatch.TryRead(v,out var p,out var delta,out var buff)||buff||delta!=e.Amount||
               !ReferenceEquals(p,e.Observation.Power)||!ReferenceEquals(p.Owner,e.Target)||!StillEligible(e)||
               NCombatRoom.Instance is not {} room||room.GetCreatureNode(e.Target) is not {} m||
               v.GetParent()!=room.CombatVfxContainer||flash.GetParent()!=v.GetParent()||
               v.GetNodeOrNull<Label>("Label") is not {} title||v.GetNodeOrNull<TextureRect>("Icon") is not {} icon||
               !title.IsVisibleInTree()||title.GetLineCount()>1||string.IsNullOrWhiteSpace(title.Text)||
               !flash.Scale.IsEqualApprox(Vector2.One)||!v.Scale.IsEqualApprox(Vector2.One))return;
            e.Used=true;
            var matrix=v.GetGlobalTransformWithCanvas();
            var scale=matrix.X.X;
            if(scale<=0||!Mathf.IsEqualApprox(scale,matrix.Y.Y)||!Mathf.IsZeroApprox(matrix.X.Y)||!Mathf.IsZeroApprox(matrix.Y.X))return;
            var font=title.GetThemeFont("font");
            var ink=font.GetStringSize(title.Text,HorizontalAlignment.Left,-1,title.GetThemeFontSize("font_size"));
            if(!ink.IsFinite()||ink.X<=0||ink.Y<=0)return;
            bool compact=e.CrowdDose;
            bool remote=e.Observation is PassiveDoseScope.Remote;
            bool native=remote||(int)GeminiSilentConfig.EffectQuality==0;
            if (!Live(m)||!ReferenceEquals(m.Entity,e.Target)||!Live(m.Hitbox)||
                !Mathf.IsZeroApprox(v.Rotation)||!title.Scale.IsEqualApprox(Vector2.One))return;
            var screen=v.GetViewport().GetVisibleRect().Grow(-10*scale);
            var layer=room.CombatVfxContainer;
            var obstacles=new List<Rect2>(12);
            // Read each intent, creature and in-flight title at most once, before
            // trying alternative positions. No UI tree walks inside the search.
            void IntentBoxes(NCreature subject)
            {
                var group=subject.IntentContainer;
                if(!Live(group)||!group.IsVisibleInTree())return;
                int count=group.GetChildCount();
                for(int i=0;i<count;i++)
                {
                    if(group.GetChild(i) is not NIntent intent||!intent.IsVisibleInTree())continue;
                    if(intent.GetNodeOrNull<RichTextLabel>("%Value") is {} val)
                        obstacles.Add((val.GetGlobalTransformWithCanvas()*new Rect2(Vector2.Zero,val.Size)).Grow(12*scale));
                    if(intent.GetNodeOrNull<Sprite2D>("%Intent") is {} sym)
                        obstacles.Add((sym.GetGlobalTransformWithCanvas()*sym.GetRect()).Grow(12*scale));
                }
            }
            if(!compact&&(!Live(m.IntentContainer)||!m.IntentContainer.IsVisibleInTree()))return;
            IntentBoxes(m);
            if(compact)
            {
                foreach(var other in room.CreatureNodes)
                {
                    if(other==m||!Live(other)||!other.IsVisibleInTree())continue;
                    var box=other.Hitbox;
                    if(!Live(box)||box.GetViewport()!=v.GetViewport())return;
                    obstacles.Add((box.GetGlobalTransformWithCanvas()*new Rect2(Vector2.Zero,box.Size)).Grow(10*scale));
                    IntentBoxes(other);
                }
            }
            int children=layer.GetChildCount();
            var occupied=new List<Vector2>(4);
            for(int i=0;i<children;i++)
                if(layer.GetChild(i) is NPowerAppliedVfx other&&other!=v&&Live(other))
                    occupied.Add(other.Position-v.Position);
            bool big=compact&&m.Hitbox.Size.X>290&&m.Hitbox.Size.Y>220;
            float fit=big ? Mathf.Min(.64f,Mathf.Min(78/ink.X,40/ink.Y)) :
                compact ? Mathf.Min(.46f,Mathf.Min(44/ink.X,32/ink.Y)) : Mathf.Min(.8f,Mathf.Min(110/ink.X,48/ink.Y));
            float half=big ? 49 : compact ? 35 : 62;
            bool Free(float dx,float dy)
            {
                var lane=matrix*new Rect2(dx-half,dy-234,half*2,compact?162:215);
                if(!screen.Encloses(lane)||Mathf.Abs(lane.GetCenter().X-screen.GetCenter().X)<(compact?165:176)*scale||
                   (compact&&lane.Position.Y<screen.Position.Y+82*scale))return false;
                foreach(var zone in obstacles)if(lane.Intersects(zone))return false;
                foreach(var other in occupied)
                    if(Mathf.Abs(other.X-dx)<half*2+4&&(!compact||Mathf.Abs(other.Y-dy)<162))return false;
                return true;
            }
            int shift=0,dy=0;
            if(compact&&!big)
            {
                dy=-90;
                while(dy>=-380&&!Free(0,dy))dy-=40;
                if(dy < -380)dy=0;
            }
            if(dy==0)
            {
                // A big single enemy has room for left and right titles. Do
                // not stack a second title against the relic strip at the top.
                ReadOnlySpan<int> offsets=big ? [-148,148,236,-236] :
                    compact ? [-86,86,-114,114] : [-158,158,290,-290];
                foreach(int dx in offsets)if(Free(dx,0)){shift=dx;break;}
                if(shift==0)return;
            }
            var offset=new Vector2(shift,dy);
            // Keep native artwork on remote and low. Icon scale and label Y
            // remain owned by the game's own tweens, including their lifetimes.
            if(native)
            {
                var center=icon.Position+icon.Size*.5f-offset;
                var side=Mathf.Min(100f,Mathf.Min(m.Hitbox.Size.X*.53f,m.Hitbox.Size.Y*.46f));
                if(side<20||!center.IsFinite()||!float.IsFinite(side))return;
                icon.CustomMinimumSize=Vector2.Zero;
                icon.ExpandMode=TextureRect.ExpandModeEnum.IgnoreSize;
                icon.Size=Vector2.One*side;
                icon.PivotOffset=icon.Size*.5f;
                icon.Position=center-icon.PivotOffset;
            }
            else icon.Visible=false;
            v.Position+=offset;
            title.PivotOffset=title.Size*.5f;
            title.Scale=Vector2.One*fit;
            flash.Position+=offset;
            flash.Scale*=compact ? .22f:.38f;
            flash.Modulate=new Color(flash.Modulate,flash.Modulate.A*(compact ? .15f:.35f));
            if(remote)PoisonImpactPatch.Log("remote_title","poison",$"dx={shift} amount={delta} dy={dy}");
            else if(e.Observation is PassiveDoseScope.Claim local)
                PoisonImpactPatch.Log("passive",local.Source is CorrosiveWavePower?"corrosive_wave":"noxious_fumes",$"dx={shift} amount={delta} dy={dy}");
        }
        catch(Exception e){PoisonImpactPatch.Fail(e);}
    }
}
