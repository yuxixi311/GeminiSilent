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
    public record StringName(string Value);
    public record struct Vector2(float X, float Y)
    {
        public static Vector2 Zero => default;
        public static Vector2 operator *(Vector2 v, float k) => new(v.X * k, v.Y * k);
    }
    public record struct Variant(object? Value)
    {
        public Vector2 AsVector2() => (Vector2)Value!;
        public GodotObject? AsGodotObject() => Value as GodotObject;
    }
    public class GodotObject
    {
        public bool Valid = true;
        public static bool IsInstanceValid(GodotObject? obj) => obj?.Valid == true;
    }
    public class Resource : GodotObject;
    public class Script : Resource;
    public class GDScript : Script;
    public static class ResourceLoader
    {
        public static bool Exists(string path) => true;
        public static T Load<T>(string path) where T : new() => new();
    }
    public class Node : GodotObject
    {
        public string Name = "";
        public bool Queued;
        public HashSet<string> MissingMethods = [];
        public Dictionary<string, Node> Children = [];
        public Dictionary<string, object> Properties = [];
        public List<(string Method, object[] Args)> Calls = [];
        public void AddChild(Node node) => Children[node.Name] = node;
        public T? GetNodeOrNull<T>(string name) where T : Node => Children.GetValueOrDefault(name) as T;
        public void SetScript(Script script) { }
        public bool HasMethod(string name) => !MissingMethods.Contains(name);
        public bool IsQueuedForDeletion() => Queued;
        public void Call(string name, params object[] args)
        {
            Calls.Add((name, args));
        }
        public Variant Get(string name) => new(Properties.GetValueOrDefault(name));
        public void Set(string name, object value) => Properties[name] = value;
        public bool HasMeta(StringName name) => Properties.ContainsKey(name.Value);
        public void SetMeta(StringName name, object value) => Set(name.Value, value);
        public Variant GetMeta(StringName name) => Get(name.Value);
    }
    public class Node2D : Node { public Vector2 Scale = new(1, 1); }
    public class CanvasLayer : Node { public int Layer; }
    public class SceneTree { public Node Root = new(); }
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
    public class FakeSpine
    {
        public bool HasAnimation(string name) => true;
        public FakeSpine TryGetAnimationState() => this;
        public void SetAnimation(string name, bool loop, int track) { }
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
