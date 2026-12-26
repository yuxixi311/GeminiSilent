// Only the public shapes used by the linked patches. No game, BaseLib or Godot binaries required.
using System.Reflection;
using Godot;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Nodes.Combat;

namespace GeminiSilent
{
    public static class ModEntry { public const string ModId = "test"; }
}
namespace GeminiSilent.Patches
{
    // This damage/cut-in fixture does not install the transition/warmup Harmony hooks.
    // The actual skin guard is linked, while warmup teardown has no state in this process.
    public static class FlaskWarmupPatch { public static void DisposeCachedResources() { } }
    public static class LocalizationPatch { public static string GetActiveLocaleCode() => "eng"; }
    public static class KillShowPatch
    {
        public static int SameTurnShivCount => 0;
        public static bool FiredThisCombat => false;
    }
    public static class PowerStatusSyncPatch
    {
        public static void RefreshActiveCombatLocalSilentPowers() { }
        public static void SyncCreaturePowers(Creature creature, Node director) { }
    }
}
namespace BaseLib.Config
{
    public class SimpleModConfig;
    public class ConfigHoverTipsByDefaultAttribute : Attribute;
    public class ConfigIgnoreAttribute : Attribute;
    public class ConfigSectionAttribute : Attribute { public ConfigSectionAttribute(string section) { } }
    public class ConfigSliderAttribute : Attribute
    {
        public string Format { get; set; } = "";
        public ConfigSliderAttribute(double min, double max, double step) { }
    }
}
namespace HarmonyLib
{
    public class HarmonyPrefix : Attribute;
    public class HarmonyPriority : Attribute { public HarmonyPriority(int priority) { } }
    public static class Priority { public const int High = 10; }
    public class HarmonyPostfix : Attribute;
    public class HarmonyPatch : Attribute { public HarmonyPatch(params object[] args) { } }
    public static class AccessTools { public static FieldInfo? Field(Type t, string name) => null; }
}
namespace Godot
{
    public record StringName(string Value)
    {
        public static implicit operator StringName(string value) => new(value);
    }
    public record struct Vector2(float X, float Y)
    {
        public static Vector2 Zero => default;
        public static Vector2 operator *(Vector2 v, float k) => new(v.X * k, v.Y * k);
        public bool IsEqualApprox(Vector2 other) => MathF.Abs(X - other.X) <= 1e-5f && MathF.Abs(Y - other.Y) <= 1e-5f;
    }
    public enum Error { Ok, Failed }
    public record struct Callable(Action Action) { public static Callable From(Action action) => new(action); }
    public record struct Variant(object? Value) : IDisposable
    {
        public Vector2 AsVector2() => (Vector2)Value!;
        public GodotObject? AsGodotObject() => Value as GodotObject;
        public void Dispose() { } // No native handle in the managed-only double.
    }
    public class GodotObject
    {
        public enum ConnectFlags { Deferred = 1 }
        private static ulong _nextId;
        private static readonly Dictionary<ulong, WeakReference<GodotObject>> Instances = [];
        private readonly ulong _id = ++_nextId;
        public bool Valid = true;
        protected GodotObject() => Instances.Add(_id, new(this));
        public static bool IsInstanceValid(GodotObject? obj) => obj?.Valid == true;
        public ulong GetInstanceId() => _id;
        public static GodotObject? InstanceFromId(ulong id) =>
            Instances.TryGetValue(id, out var reference) && reference.TryGetTarget(out var obj) && IsInstanceValid(obj) ? obj : null;
    }
    public class Resource : GodotObject { public string ResourcePath { get; set; } = ""; }
    public class Script : Resource;
    public class GDScript : Script
    {
        public bool HasMethod(string name) => name is "prime_first_draw" or "dispose_shared_resources";
        public Variant Call(string name, params object[] args) => new(null);
    }
    public static class ResourceLoader
    {
        // Deterministic memory-only completion. Real async loading/fences are exercised by the
        // separate GPU performance fixture, not by this damage event contract.
        public enum ThreadLoadStatus { InvalidResource, InProgress, Failed, Loaded }
        private static readonly Dictionary<string, Resource> Cache = [];
        private static readonly HashSet<string> Pending = [];
        public static bool Exists(string path) => true;
        public static bool HasCached(string path) => Cache.ContainsKey(path);
        public static Resource? GetCachedRef(string path) => Cache.GetValueOrDefault(path);
        public static T Load<T>(string path) where T : Resource
        {
            if (!Cache.TryGetValue(path, out var res))
            {
                res = path.EndsWith(".gd", StringComparison.Ordinal) ? new GDScript() : new Resource();
                res.ResourcePath = path;
                Cache.Add(path, res);
            }
            return (T)res;
        }
        public static Error LoadThreadedRequest(string path, string typeHint, bool useSubThreads)
        {
            if (!Pending.Add(path)) return Error.Failed;
            _ = Load<Resource>(path);
            return Error.Ok;
        }
        public static ThreadLoadStatus LoadThreadedGetStatus(string path) =>
            Pending.Contains(path) ? ThreadLoadStatus.Loaded : ThreadLoadStatus.InvalidResource;
        public static Resource? LoadThreadedGet(string path) => Pending.Remove(path) ? GetCachedRef(path) : null;
    }
    public class Node : GodotObject
    {
        public string Name = "";
        public bool Queued;
        public HashSet<string> MissingMethods = [];
        public Dictionary<string, Node> Children = [];
        public Dictionary<string, object> Properties = [];
        public List<(string Method, object[] Args)> Calls = [];
        public Node? Parent { get; private set; }
        private readonly Dictionary<string, List<Callable>> _signals = [];
        public bool IsInGroup(string name) => Engine.Tree.Groups.TryGetValue(name, out var set) && set.Contains(this);
        public void AddToGroup(string name)
        {
            if (!Engine.Tree.Groups.TryGetValue(name, out var set)) Engine.Tree.Groups[name] = set = [];
            set.Add(this);
        }
        public void AddChild(Node node) { Children[node.Name] = node; node.Parent = this; }
        public void RemoveChild(Node node)
        {
            if (Children.GetValueOrDefault(node.Name) == node) { Children.Remove(node.Name); node.Parent = null; }
        }
        public bool HasSignal(string name) => _signals.ContainsKey(name);
        public void DeclareSignal(string name) => _signals.TryAdd(name, []);
        public void Emit(string name)
        {
            foreach (var cb in _signals[name].ToArray()) cb.Action();
        }
        public Error Connect(string name, Callable callback, uint flags)
        {
            if (!_signals.TryGetValue(name, out var slots)) return Error.Failed;
            slots.Add(callback);
            return Error.Ok;
        }
        public bool IsInsideTree() => Parent != null && IsInstanceValid(this);
        public bool ReadyNotified { get; set; } = true;
        public bool IsNodeReady() => IsInsideTree() && ReadyNotified;
        public void QueueFree() => Queued = true;
        public T? GetNodeOrNull<T>(string name) where T : Node => Children.GetValueOrDefault(name) as T;
        public void SetScript(Script script) { }
        public bool HasMethod(string name) => !MissingMethods.Contains(name);
        public bool IsQueuedForDeletion() => Queued;
        public void Call(string name, params object[] args)
        {
            Calls.Add((name, args));
        }
        public Variant Get(string name) => new(Properties.GetValueOrDefault(name));
        public void Set(string name, object value)
        {
            if (value is Variant variant) value = variant.Value!;
            Properties[name] = value;
        }
        public bool HasMeta(StringName name) => Properties.ContainsKey(name.Value);
        public void SetMeta(StringName name, object value) => Set(name.Value, value);
        public Variant GetMeta(StringName name) => Get(name.Value);
        public void RemoveMeta(StringName name) => Properties.Remove(name.Value);
    }
    public class Node2D : Node { public Vector2 Scale = new(1, 1); }
    public class SubViewport : Node;
    public class CanvasLayer : Node { public int Layer; }
    public class SceneTree
    {
        public Node Root = new();
        public Dictionary<string, HashSet<Node>> Groups = [];
        public Node[] GetNodesInGroup(string name) => Groups.TryGetValue(name, out var set)
            ? set.Where(n => n.IsInsideTree()).ToArray() : [];
        public bool HasGroup(string name) => GetNodesInGroup(name).Length != 0;
        public event Action? ProcessFrame;
        public int Observers => ProcessFrame?.GetInvocationList().Length ?? 0;
        public void Step() { Time.Now += 260; ProcessFrame?.Invoke(); }
    }
    public static class Engine
    {
        public static SceneTree Tree = new();
        public static object GetMainLoop() => Tree;
    }
    public static class Time { public static ulong Now = 10000; public static ulong GetTicksMsec() => Now; }
    public static class GD
    {
        public static void Print(string message) { }
        public static void PushWarning(string message) => throw new Exception(message);
        public static void PushError(string message) => throw new Exception(message);
    }
}
namespace MegaCrit.Sts2.Core.Context
{
    public static class LocalContext
    {
        public static ulong? NetId = 1;
        public static bool IsMe(Player p) => NetId == p.NetId;
        public static bool IsMe(Creature c) => c.Player != null && IsMe(c.Player);
    }
}
namespace MegaCrit.Sts2.Core.Modding
{
    public class Mod { public ModManifest? manifest { get; set; } }
    public class ModManifest { public string id { get; set; } = ""; }
}
namespace MegaCrit.Sts2.Core.Entities.Players
{
    public class Player
    {
        public ulong NetId;
        public object Character = new Models.Characters.Silent();
        public Creature Creature;
        public PlayerCombatState PlayerCombatState = new();
        public Player(ulong id) { NetId = id; Creature = new Creature { Player = this }; }
    }
    public class PlayerCombatState { public int Energy; public Hand Hand = new(); }
    public class Hand { public List<CardModel> Cards = []; }
}
namespace MegaCrit.Sts2.Core.Entities.Creatures
{
    public class Creature
    {
        public Player? Player, PetOwner;
        public bool IsPlayer => Player != null;
        public int CurrentHp = 40, MaxHp = 60;
        public bool IsAlive => CurrentHp > 0;
        public bool IsEnemy;
        public List<PowerModel> Powers = [];
    }
    public class DamageResult { public bool WasFullyBlocked, WasTargetKilled; public int BlockedDamage, UnblockedDamage, IntendedHpLoss, OverkillDamage; }
}
namespace MegaCrit.Sts2.Core.Entities.Cards
{
    public enum CardType { Skill, Status, Curse, Power, Attack }
    public enum CardRarity { Common, Rare, Ancient }
    public record CardPlay(Player Player, CardModel Card, Creature? Target = null);
}
namespace MegaCrit.Sts2.Core.Models
{
    public class CardModel
    {
        public CardRarity Rarity;
        public ModelId? Id;
        public CardType Type;
        public bool IsCanonical;
        public Player? Owner;
        public EnergyCost? EnergyCost;
    }
    public record EnergyCost(int Canonical);
    public record ModelId(string Entry);
    public class PowerModel { public Creature? Owner; public int Amount; public ModelId? Id; }
}
namespace MegaCrit.Sts2.Core.Models.Cards
{
    public class WraithForm : CardModel;
    public class BulletTime : CardModel;
    public class Afterimage : CardModel;
    public class Nightmare : CardModel;
    public class Burst : CardModel;
    public class Shiv : CardModel;
    public class GrandFinale : CardModel;
    public class Adrenaline : CardModel;
    public class Outbreak : CardModel;
    public class Neutralize : CardModel;
}
namespace MegaCrit.Sts2.Core.Models.Powers
{
    public class PoisonPower : PowerModel { public void Trigger() { } }
    public class WeakPower : PowerModel;
    public class FrailPower : PowerModel;
}
namespace MegaCrit.Sts2.Core.Models.Characters { public class Silent; }
namespace MegaCrit.Sts2.Core.Combat
{
    public enum CombatSide { Player, Enemy }
    public interface ICombatState;
    public class CombatState : ICombatState
    {
        public List<Player> Players = [];
    }
}
namespace MegaCrit.Sts2.Core.Nodes.Combat
{
    public class NCreature(Creature entity) : Node
    {
        public Creature Entity = entity;
        public NCreatureVisuals Visuals = new();
        public void _Ready() { }
    }
    public class NCreatureVisuals : Node
    {
        public FakeSpine? SpineBody;
    }
    public class FakeSpine : IDisposable
    {
        public bool HasAnimation(string name) => true;
        public FakeSpine TryGetAnimationState() => this;
        public string? Current;
        public int Restarts;
        public FakeSpine? GetCurrent(int track) => Current == null ? null : this;
        public void SetAnimation(string name, bool loop, int track) { Current = name; Restarts++; }
        public void Dispose() { }
    }
}
namespace MegaCrit.Sts2.Core.Nodes.Rooms
{
    public class NCombatRoom : Node
    {
        public static NCombatRoom? Instance;
        public List<NCreature> CreatureNodes = [];
        public NCreature? GetCreatureNode(Creature c) => CreatureNodes.Find(node => node.Entity == c);
    }
}
namespace MegaCrit.Sts2.Core.Rooms
{
    public enum RoomType { Monster, Elite, Boss }
    public class CombatRoom { public RoomType RoomType; }
}
namespace MegaCrit.Sts2.Core.Runs { public interface IRunState { object CurrentRoom { get; } } }
namespace MegaCrit.Sts2.Core.Hooks
{
    public class Hook
    {
        public void BeforeCombatStart() { }
        public void BeforeCardPlayed() { }
        public void AfterCardPlayed() { }
        public void BeforeSideTurnStart() { }
        public void BeforeSideTurnEnd() { }
        public void AfterSideTurnStart() { }
        public void AfterSideTurnEnd() { }
        public void AfterDamageReceived() { }
        public void AfterPowerAmountChanged() { }
        public void AfterCardDrawn() { }
        public void AfterCardDiscarded() { }
        public void AfterCombatEnd() { }
        public void AfterCombatVictory() { }
        public void AfterRestSiteHeal() { }
    }
}
