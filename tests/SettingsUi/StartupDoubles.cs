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

namespace GeminiSilent.Patches
{
    internal static class CardFramePatch { public static int Calls; public static void RefreshShaderParameters() => Calls++; }
    internal static class CreatureVisualsPatch { public static void RefreshQualityTier() {} public static void RefreshCinemaOptions() {} }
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
