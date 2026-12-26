using System.Reflection;

namespace Godot
{
    public class GodotObject { public static bool IsInstanceValid(GodotObject? o) => o != null; }
    public class Resource : GodotObject { public string ResourcePath { get; set; } = ""; }
    public readonly struct Variant(Resource? r) : IDisposable { public Resource? AsGodotObject() => r; public void Dispose() { } }
    public class Node : GodotObject { public Resource? Rig; public Variant Get(string name) => new(Rig); public event Action? TreeExiting; public void Exit() => TreeExiting?.Invoke(); }
    public class SceneTree
    {
        public Node Root { get; } = new();
        public event Action? ProcessFrame;
        public void Step() => ProcessFrame?.Invoke();
        public int Observers => ProcessFrame?.GetInvocationList().Length ?? 0;
    }
    public static class Engine { public static readonly SceneTree Tree = new(); public static object GetMainLoop() => Tree; }
    public readonly struct Callable(Action a) { public static Callable From(Action a) => new(a); public void CallDeferred() => a(); }
    public static class GD { public static readonly List<string> Warnings = new(); public static void Print(string m) { } public static void PushWarning(string m) => Warnings.Add(m); public static void PushError(string m) => throw new Exception(m); }
}
namespace HarmonyLib
{
    public class Harmony(string id) { public object Id => id; public Processor CreateClassProcessor(Type t) => new(t); }
    public class Processor(Type t) { public void Patch() { _ = t; } }
}
namespace MegaCrit.Sts2.Core.Modding
{
    public class ModInitializerAttribute(string name) : Attribute { public string Name => name; }
    public enum ModLoadState { Loaded }
    public class Mod { public ModLoadState state { get; set; } public Manifest? manifest { get; set; } public List<Assembly>? assemblies { get; set; } }
    public class Manifest { public string id { get; set; } = ""; }
    public static class ModManager { public static IEnumerable<Mod> Mods => []; public static event Action<Mod> OnModDetected { add { } remove { } } }
}
namespace GeminiSilent
{
    public static class BaseLibConfigBridge { public static void Register(Action changed) { } }
}
namespace GeminiSilent.Patches
{
    internal static class ManagedSceneObserver { internal static void Start() { } internal static void Stop() { } }
    internal static class SceneCharacterPatch { internal static void RefreshActiveScenes() { } }
    internal static class CardFramePatch { public static int Releases; public static void RefreshShaderParameters() { } public static void DisposeCachedResources() => Releases++; }
    internal static class CardClassHintPatch { public static void RefreshActiveCards() { } public static void DisposeCachedResources() { } }
    internal static class CreatureVisualsPatch { public static void RefreshQualityTier() { } public static void RefreshCinemaOptions() { } public static void DisposeCachedResources() { } }
    internal static class CharacterUiPatch { public static void RefreshActivePortraits() { } }
    internal static class CardPortraitPatch { private static readonly Dictionary<string, object> TextureCache = new() { ["a"] = new object() }; public static int Count => TextureCache.Count; }
    internal static class CardTrailPatch { }
    internal static class RelicIconPatch { public static void RefreshRelicIconCache() { } }
    internal static class EnergyOrbPatch { public static void RefreshActiveCounters() { } }
    internal static class LocalizationPatch { public static void RefreshActiveTable() { } }
}
