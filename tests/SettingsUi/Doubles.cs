// Only the settings table, language sources and one synthetic text override have state.
using System;
using System.Collections.Generic;
using System.Reflection;

namespace GeminiSilent { static class ModEntry { public const string ModId = "GeminiSilent"; } }

namespace BaseLib.Config
{
    public class SimpleModConfig {}
    class ConfigHoverTipsByDefault : Attribute {}
    class ConfigIgnore : Attribute {}
    class ConfigSection(string name) : Attribute { public string Name => name; }
    class ConfigSlider : Attribute
    {
        public ConfigSlider(double a, double b, double step) {}
        public string Format { get; set; } = "";
    }
}

namespace MegaCrit.Sts2.Core.Localization
{
    public class LocManager
    {
        public static LocManager? Instance;
        public string? Language;
        public LocTable? Settings;
        public LocTable? Characters;
        public LocTable? GetTable(string name) => name switch
        {
            "settings_ui" => Settings, "characters" => Characters, _ => null
        };
    }
    public class LocTable
    {
        public Dictionary<string, string> Data = new();
        public bool HasEntry(string key) => Data.ContainsKey(key);
        public string GetRawText(string key) => Data[key];
        public void MergeWith(Dictionary<string, string> entries)
        {
            foreach (var entry in entries) Data[entry.Key] = entry.Value;
        }
    }
    public class LocString { public LocString(string table, string key) {} }
}
namespace Godot
{
    static class TranslationServer
    {
        public static string? Locale;
        public static string GetLocale() => Locale ?? throw new InvalidOperationException("not ready");
    }
    class FileAccess : IDisposable
    {
        public enum ModeFlags { Read }
        public static bool FileExists(string path) => path.EndsWith("/zhs/characters.json");
        public static FileAccess Open(string path, ModeFlags mode) => new();
        public string GetAsText() => "{\"sample\":\"custom\"}";
        public void Dispose() {}
    }
    static class GD
    {
        public static void Print(string text) {}
        public static void PushWarning(string text) => throw new Exception(text);
    }
}
namespace HarmonyLib
{
    class HarmonyPatch : Attribute
    {
        public HarmonyPatch(Type type, string name, Type[] args) {}
        public HarmonyPatch(Type type, string name, MethodType methodType) {}
    }
    class HarmonyPostfix : Attribute {}
    enum MethodType { Getter }
    static class AccessTools { public static MethodInfo? Method(Type type, string name) => null; }
}
namespace MegaCrit.Sts2.Core.Models
{
    public class RelicModel
    {
        public string Flavor => "";
        public bool IsCanonical => true;
        public Player? Owner => null;
    }
    public class Player { public object? Character => null; }
}
namespace MegaCrit.Sts2.Core.Models.Characters { class Silent {} }
namespace MegaCrit.Sts2.Core.Models.Relics { class YummyCookie : RelicModel {} }
namespace MegaCrit.Sts2.Core.Context
{
    static class LocalContext { public static int? NetId => null; public static bool IsMe(object owner) => false; }
}
