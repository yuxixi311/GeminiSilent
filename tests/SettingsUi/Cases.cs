using System;
using System.Linq;
using System.Reflection;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using BaseLib.Config;
using GeminiSilent;
using Godot;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Modding;
using P = GeminiSilent.Patches.LocalizationPatch;

static class Cases
{
    const string Sidebar = "GEMINISILENT.mod_title";
    const string Bare = "settings_ui.json";
    static Dictionary<string,string> Ui(bool zh) => zh ? P.SettingsUiZhs : P.SettingsUiEng;
    static string Key(string name) => "GEMINISILENT-" + Regex.Replace(name, "(?<=[a-z])([A-Z])", "_$1").ToUpperInvariant();
    static int failed, total;
    static void Check(bool ok, string label)
    {
        total++;
        if (!ok) { failed++; Console.WriteLine("  FAIL " + label); }
    }
    static bool Matches(Dictionary<string,string>? result, bool zh) =>
        result != null && result.Count == Ui(zh).Count + 1 && result["other"] == "kept" &&
        Ui(zh).All(kv => result.TryGetValue(kv.Key, out var text) && text == kv.Value);
    static void Load(string path, bool zh, string? note = null)
    {
        Dictionary<string,string>? result = new() { ["other"] = "kept" };
        P.LoadTablePostfix(path, ref result);
        Check(Matches(result, zh), note ?? path);
    }
    static void Refresh(LocManager manager, string? lang, bool zh, string? note = null)
    {
        manager.Language = lang;
        P.RefreshActiveTable();
        Check(Matches(manager.Settings!.Data, zh), note ?? "refresh " + lang);
    }
    internal static int Run()
    {
        var keys = new HashSet<string> { Sidebar };
        using var legacy = new LegacyFixture();
        var ready = ModManager.Entry("BaseLib", ModLoadState.Loaded, typeof(ModConfigRegistry).Assembly);
        ModManager.Mods.Add(ready);
        ModEntry.Initialize();
        ModEntry.Initialize();
        ModManager.Notify(ready);
        var reg = ModConfigRegistry.Registration;
        Check(reg?.Id == ModEntry.ModId && reg.Value.Config.LoadCount == 1 && GD.Warnings.Count == 0 && GD.Errors.Count == 0, "panel registered and loaded");
        if (reg == null) return 1;
        Check(ModConfigRegistry.Count == 1 && ModManager.Subscribers == 0, "A: hook detached; one immediate panel");
        Check(reg.Value.Config.FileRead == legacy.ExpectedPath && GeminiSilentConfig.CutInTriggerChance == 35
            && !GeminiSilentConfig.ReplaceTeammateSilent, "D: prior file path and property names preserved");
        Check(GeminiSilent.Patches.CardFramePatch.Calls == 1, "A: loading persisted values immediately refreshes visuals");
        var panel = reg.Value.Config;
        var uiType = panel.GetType();
        Check(uiType.FullName == typeof(GeminiSilentConfig).FullName && uiType.IsDefined(typeof(ConfigHoverTipsByDefaultAttribute)), "persistent identity and hover tips");
        panel.SignalReload();
        panel.SignalEdit();
        Check(GeminiSilent.Patches.CardFramePatch.Calls == 3, "reload + edit refresh live modules");
        var settings = uiType.GetProperties(BindingFlags.Static | BindingFlags.Public)
            .Where(p => !p.IsDefined(typeof(ConfigIgnoreAttribute))).ToArray();
        // Literal persisted property names from the pre-bridge v1.0.9 schema, independent
        // of current runtime property names and UI translation key generation.
        var legacyKeys = new HashSet<string>(StringComparer.Ordinal) {
            "EnableMod", "EnableSkeleton", "EnableCardFrame", "EnableCardArt", "EnableIcons",
            "EnableTextOverride", "EnableCardDirector", "EnableFullScreenFinisherEffects",
            "EnablePersistentStatusAuras", "EnableExtendedCombatVfx", "CutInTriggerChance",
            "EnableKillShow", "ShivKillChainThreshold", "PoisonLethalDamageThreshold",
            "EffectQuality", "CardFrameShimmerSpeed", "ReplaceTeammateSilent"
        };
        Check(legacyKeys.SetEquals(settings.Select(p => p.Name).Where(n => n != "EnableCardClassHint")), "D: all 17 original persistence keys");
        var ordered = settings.OrderBy(p => p.MetadataToken).Select(p => p.Name).ToArray();
        Check(Array.IndexOf(ordered, "EnableCardClassHint") == Array.IndexOf(ordered, "EnableCardFrame") + 1,
            "B3 switch directly follows the frame in CoreModules");
        var speed = uiType.GetProperty(nameof(GeminiSilentConfig.CardFrameShimmerSpeed))!;
        var slider = speed.GetCustomAttribute<ConfigSliderAttribute>();
        Check(slider != null && slider.Range == (0.0,2.0,0.1) && slider.Format == "{0:0.0}x", "slider metadata preserved");
        foreach (var p in settings)
        {
            var state = typeof(GeminiSilentConfig).GetProperty(p.Name)!;
            var original = state.GetValue(null);
            object replacement = p.PropertyType == typeof(bool) ? false : p.PropertyType == typeof(int) ? 7 : p.PropertyType == typeof(double) ? 0.5d : QualityPreset.Low;
            p.SetValue(null, replacement);
            Check(Equals(state.GetValue(null), replacement), "panel setter updates runtime " + p.Name);
            state.SetValue(null, original);
            Check(Equals(p.GetValue(null), original), "panel getter follows runtime " + p.Name);
        }
        foreach (var p in settings)
        {
            if (p.GetCustomAttribute<ConfigSectionAttribute>() is { } section) keys.Add(Key(section.Name) + ".title");
            keys.Add(Key(p.Name) + ".title");
            keys.Add(Key(p.Name) + ".hover.desc");
        }
        foreach (var level in Enum.GetNames<QualityPreset>()) keys.Add(Key("EffectQuality") + "." + level);
        Console.WriteLine($"  config={settings.Length}, expected keys={keys.Count}, zh={Ui(true).Count}, en={Ui(false).Count}");
        Check(settings.Length == 18 && keys.Count == 43, "config contract");
        foreach (bool zh in new[] {true, false})
        {
            var table = Ui(zh);
            Check(keys.SetEquals(table.Keys) && table.Values.All(v => !string.IsNullOrWhiteSpace(v))
                && table[Sidebar] == (zh ? "GeminiSilent · 哈基米" : "GeminiSilent (Hakimi)"), $"keys + sidebar zh={zh}");
            Check(table[Key("EnablePersistentStatusAuras") + ".title"].Contains("23")
                && table[Key("EnablePersistentStatusAuras") + ".hover.desc"].Contains("23"), "keep 23");
        }

        // Cold start, no manager. Missing language sources must still give the English labels.
        P.RefreshActiveTable();
        TranslationServer.Locale = "zh_Hans";
        Load(Bare, true, "bare, only Godot zh_Hans");
        Load("eng/settings_ui.json", false);
        TranslationServer.Locale = null;
        Load(Bare, false, "bare, both sources unavailable");
        Load("res://localization/zhs/settings_ui.json", true);
        var m = LocManager.Instance = new LocManager { Language = "eng" };
        P.RefreshActiveTable(); // no settings table yet
        TranslationServer.Locale = "zh-CN";
        Load(Bare, false, "bare, active eng beats Godot zh-CN");
        foreach (var tag in new[] {"zhs", "ZHT", "zh", "zh-CN", "ZH_Hans", "zh-TW", "zh_Hant_TW"})
        {
            Load(tag + "/" + Bare, true);
            Load("res://localization/" + tag + "/SETTINGS_UI.JSON", true);
        }
        Load(@"loc\Zh_cN\settings_ui.json", true);
        m.Language = "zhs";
        TranslationServer.Locale = "en";
        foreach (var tag in new[] {"eng", "en-US", "fra", "ja", "zhx", "other", "zhs/eng"})
            Load("res://localization/" + tag + "/" + Bare, false);
        Load(Bare, true, "bare, active zhs");
        Load("./" + Bare, true);
        m.Language = "  Zh-Hans  ";
        Load("SETTINGS_UI.JSON", true);
        Dictionary<string,string>? untouched = new() { ["other"] = "kept" };
        foreach (var path in new[] {"", "zhs/my_settings_ui.json", "eng/settings_ui.json.bak", "zhs/options.json"})
            P.LoadTablePostfix(path, ref untouched);
        Check(untouched?.Count == 1 && untouched["other"] == "kept", "unrelated input");
        untouched = null;
        P.LoadTablePostfix(Bare, ref untouched);
        Check(untouched == null, "null result");

        // An explicit path may be loaded before the old active locale is updated.
        Dictionary<string,string>? reused = new() { ["other"] = "kept" };
        foreach (var tag in new[] { "zhs", "eng", "zht", "fra", "zhs" })
        {
            bool zh = tag is "zhs" or "zht";
            m.Language = zh ? "eng" : "zhs";
            P.LoadTablePostfix(tag + "/" + Bare, ref reused);
            Check(Matches(reused, zh), "reused table switch to " + tag);
        }
        // Preloaded settings and repeated switches reuse the same dictionary.
        m.Settings = new LocTable { Data = { ["other"] = "kept" } };
        TranslationServer.Locale = "zh-CN";
        Refresh(m, " ", true, "refresh, only Godot zh-CN");
        Refresh(m, "zhs", true);
        Refresh(m, "eng", false);
        Refresh(m, "zh-Hant", true);
        Refresh(m, "jpn", false);
        Refresh(m, "ZHT", true);
        m.Characters = new LocTable { Data = { ["sample"] = "vanilla" } };
        foreach (var (mod, text) in new[] {(true,true), (false,true), (false,false), (true,false), (true,true)})
        {
            GeminiSilentConfig.EnableMod = mod;
            GeminiSilentConfig.EnableTextOverride = text;
            m.Settings.Data.Remove(Sidebar);
            m.Settings.Data.Remove(Key("EnableMod") + ".title");
            Refresh(m, "zhs", true, $"refresh toggles {mod}/{text}");
            Load(Bare, true, $"bare toggles {mod}/{text}");
            Load("zhs/" + Bare, true);
            Check(m.Characters.Data["sample"] == (mod && text ? "custom" : "vanilla"), $"text toggles {mod}/{text}");
        }
        Console.WriteLine($"  passed={total-failed}/{total}, failed={failed}");
        return failed == 0 ? 0 : 1;
    }
}
