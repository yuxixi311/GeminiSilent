namespace Godot
{
    internal static class Engine { public static object? GetMainLoop() => null; }
    internal class SceneTree { public Window Root { get; } = new(); }
    internal class Window { public event Action TreeExiting { add {} remove {} } }
}

namespace MegaCrit.Sts2.Core.Modding
{
    internal class ModInitializerAttribute(string name) : Attribute { public string Name => name; }
}

namespace HarmonyLib
{
    internal sealed class Harmony(string id)
    {
        public static readonly List<Type> Patched = new();
        public string Id => id;
        public ClassProcessor CreateClassProcessor(Type t) => new(t);
    }
    internal sealed class ClassProcessor(Type type)
    {
        public void Patch() => Harmony.Patched.Add(type);
    }
}

namespace GeminiSilent
{
    // Pack loading is covered by CompatResilience, independent of the settings bridge.
    internal static class CompanionPacks { public static void LoadMissing() { } }
}

namespace GeminiSilent.Patches
{
    internal static class CardFramePatch { public static int Calls; public static void RefreshShaderParameters() => Calls++; public static void DisposeCachedResources() {} }
    internal static class CardClassHintPatch { public static void RefreshActiveCards() {} public static void DisposeCachedResources() {} }
    internal static class CardPortraitPatch {}
    internal static class SkinCompatGuard { public static void StopObserving() {} }
    internal static class CreatureVisualsPatch { public static void RefreshQualityTier() {} public static void RefreshCinemaOptions() {} public static void DisposeCachedResources() {} }
    internal static class CharacterUiPatch { public static void RefreshActivePortraits() {} }
    internal static class RelicIconPatch { public static void RefreshRelicIconCache() {} }
    internal static class EnergyOrbPatch { public static void RefreshActiveCounters() {} }
    internal class DreamForeground {}
    internal class PulseForeground {}
    internal class StrangleCue {}
    internal class CardTrailPatch {}
    internal class FlaskWarmupPatch {}
    internal class CharacterLoadWarmupPatch {}
    internal class ShivStrikePatch {}
    internal class ShivFlightPatch {}
    internal class PoisonFlashPatch {}
    internal class PassiveDoseScope {}
    internal class PassiveDosePatch {}
}
