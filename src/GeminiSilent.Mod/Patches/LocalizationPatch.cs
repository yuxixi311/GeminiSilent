using System;
using System.Collections.Generic;
using System.Reflection;
using System.Text.Json;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;

namespace GeminiSilent.Patches;

/// <summary>
/// 将 GeminiSilentText.pck 中的简体中文「哈基米」角色名与二创文案安全合并进 zhs/characters.json：
/// 1. 首次覆盖前缓存全部目标键的原版文本至 OriginalEntries；
/// 2. 在 LoadTablePostfix（切语言/重新加载）与 RefreshActiveTable（首启立即生效 + BaseLib 开关实时切换）中
///    按 EnableMod && EnableTextOverride 精确切换「哈基米」或干净回退原版「静默猎手」；
/// 3. 安全反射调用 LocManager.TriggerLocaleChange() 实时刷新界面文本。
/// </summary>
[HarmonyPatch(typeof(LocManager), "LoadTable", new[] { typeof(string) })]
public static class LocalizationPatch
{
    public const string ZhsCharactersOverridePath = "res://gemini_silent_text/localization/zhs/characters.json";

    private static readonly Dictionary<string, string> OriginalEntries = new(StringComparer.Ordinal);
    private static readonly MethodInfo? TriggerLocaleChangeMethod =
        AccessTools.Method(typeof(LocManager), "TriggerLocaleChange");

    private static Dictionary<string, string>? TryLoadOverrides()
    {
        try
        {
            if (!Godot.FileAccess.FileExists(ZhsCharactersOverridePath)) return null;

            using var file = Godot.FileAccess.Open(ZhsCharactersOverridePath, Godot.FileAccess.ModeFlags.Read);
            if (file == null) return null;

            var jsonText = file.GetAsText();
            var overrides = JsonSerializer.Deserialize<Dictionary<string, string>>(jsonText);
            return overrides is { Count: > 0 } ? overrides : null;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Failed reading zhs localization overrides: {ex.Message}");
            return null;
        }
    }

    private static void TryTriggerLocaleChange(LocManager locManager)
    {
        if (TriggerLocaleChangeMethod == null) return;
        try
        {
            TriggerLocaleChangeMethod.Invoke(locManager, null);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe TriggerLocaleChange skipped: {ex.Message}");
        }
    }

    /// <summary>
    /// 主动刷新当前激活的 zhs characters LocTable：
    /// - 启动时确保即使 LocManager 早于 ModEntry.Initialize 加载也能立即生效；
    /// - BaseLib 开关切换时即时生效或干净恢复原版「静默猎手」。
    /// </summary>
    public static void RefreshActiveTable()
    {
        try
        {
            var locManager = LocManager.Instance;
            if (locManager == null) return;
            if (!string.Equals(locManager.Language, "zhs", StringComparison.OrdinalIgnoreCase)) return;

            var table = locManager.GetTable("characters");
            if (table == null) return;

            var overrides = TryLoadOverrides();
            if (overrides == null) return;

            // Capture original vanilla entries once before any overwrite
            foreach (var key in overrides.Keys)
            {
                if (!OriginalEntries.ContainsKey(key) && table.HasEntry(key))
                {
                    var raw = table.GetRawText(key);
                    if (raw != null)
                    {
                        OriginalEntries[key] = raw;
                    }
                }
            }

            var cfg = GeminiSilentConfig.Instance;
            if (cfg.EnableMod && cfg.EnableTextOverride)
            {
                table.MergeWith(overrides);
                GD.Print($"[{ModEntry.ModId}] Active zhs characters table updated with {overrides.Count} Hakimi entries.");
            }
            else if (OriginalEntries.Count > 0)
            {
                table.MergeWith(OriginalEntries);
                GD.Print($"[{ModEntry.ModId}] Active zhs characters table restored to {OriginalEntries.Count} vanilla entries.");
            }

            TryTriggerLocaleChange(locManager);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RefreshActiveTable skipped: {ex.Message}");
        }
    }

    [HarmonyPostfix]
    public static void LoadTablePostfix(string path, ref Dictionary<string, string>? __result)
    {
        if (__result == null || string.IsNullOrEmpty(path)) return;

        var norm = path.Replace('\\', '/');
        if (!norm.EndsWith("/zhs/characters.json", StringComparison.OrdinalIgnoreCase)
            && !norm.Equals("zhs/characters.json", StringComparison.OrdinalIgnoreCase))
        {
            return;
        }

        try
        {
            var overrides = TryLoadOverrides();
            if (overrides == null) return;

            // Always snapshot vanilla text before potentially overwriting
            foreach (var key in overrides.Keys)
            {
                if (!OriginalEntries.ContainsKey(key) && __result.TryGetValue(key, out var vanillaVal))
                {
                    OriginalEntries[key] = vanillaVal;
                }
            }

            var cfg = GeminiSilentConfig.Instance;
            if (!cfg.EnableMod || !cfg.EnableTextOverride) return;

            foreach (var kv in overrides)
            {
                __result[kv.Key] = kv.Value;
            }
            GD.Print($"[{ModEntry.ModId}] Applied {overrides.Count} zhs Hakimi localization entries on LoadTable.");
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Text override merge skipped: {ex.Message}");
        }
    }
}
