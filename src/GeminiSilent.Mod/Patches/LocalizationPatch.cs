using System;
using System.Collections.Generic;
using System.Reflection;
using System.Text.Json;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Relics;

namespace GeminiSilent.Patches;

/// <summary>
/// 双语（简体中文 zhs「哈基米」 + 英文 eng「Hakimi」）全量 6 张文案表安全合并补丁：
/// 1. 支持 characters / ancients / epochs / relics / achievements / events 共 6 张表（zhs 107 键 + eng 107 键）；
/// 2. 每张表按 (locale, tableName) 独立缓存原版文本，支持游戏内实时切换中/英文与 BaseLib 开关热切零残留；
/// 3. 中文环境（zhs / zh*）显示中文 +「哈基米」，英文环境（eng / en*）显示英文 +「Hakimi」；
/// 4. 配套 YummyCookieFlavorPatch 对 RelicModel.Flavor 做只读 Postfix，严格限定仅静默猎手在 zhs/eng 下返回
///    YUMMY_COOKIE.SILENT.flavor，绝不污染其他 4 名角色！
/// </summary>
[HarmonyPatch(typeof(LocManager), "LoadTable", new[] { typeof(string) })]
public static class LocalizationPatch
{
    public const string OverrideBaseRoot = "res://gemini_silent_text/localization/";
    public const string ZhsOverrideRoot = "res://gemini_silent_text/localization/zhs/";
    public const string EngOverrideRoot = "res://gemini_silent_text/localization/eng/";
    public const string YummyCookieSilentFlavorKey = "YUMMY_COOKIE.SILENT.flavor";

    private static readonly string[] SupportedTableNames =
    {
        "characters",
        "ancients",
        "epochs",
        "relics",
        "achievements",
        "events",
    };

    private static readonly string[] SupportedLocales =
    {
        "zhs",
        "eng",
    };

    private static readonly Dictionary<string, Dictionary<string, string>> OriginalEntries =
        new(StringComparer.OrdinalIgnoreCase);

    private static readonly MethodInfo? TriggerLocaleChangeMethod =
        AccessTools.Method(typeof(LocManager), "TriggerLocaleChange");

    /// <summary>
    /// Normalize STS2 / Godot locale code into our supported pack locale ("zhs" or "eng"), or null if unsupported.
    /// </summary>
    public static string? ResolveSupportedLocale(string? rawLang)
    {
        if (string.IsNullOrWhiteSpace(rawLang)) return null;
        var lang = rawLang.Trim().ToLowerInvariant();
        if (lang == "zhs" || lang == "zh" || lang == "zh_cn" || lang == "zh-cn" || lang == "zh_hans")
            return "zhs";
        if (lang == "eng" || lang == "en" || lang.StartsWith("en_") || lang.StartsWith("en-"))
            return "eng";
        return null;
    }

    /// <summary>
    /// Returns true if active game language is Chinese (zhs / zht / zh*), false for English / other languages.
    /// Used by KillShowPatch and CutInPatch to drive bilingual GDScript overlays.
    /// </summary>
    public static string GetActiveLocaleCode()
    {
        try
        {
            var lang = LocManager.Instance?.Language;
            if (!string.IsNullOrWhiteSpace(lang))
            {
                return lang.Trim().ToLowerInvariant();
            }
        }
        catch
        {
            // Fallback to Godot TranslationServer below
        }

        try
        {
            var gl = TranslationServer.GetLocale();
            if (!string.IsNullOrWhiteSpace(gl))
            {
                return gl.Trim().ToLowerInvariant();
            }
        }
        catch
        {
            // Ignore
        }

        return "eng";
    }

    private static string GetOverridePath(string locale, string tableName)
        => $"{OverrideBaseRoot}{locale}/{tableName}.json";

    private static Dictionary<string, string>? TryLoadOverrides(string resPath)
    {
        try
        {
            if (!Godot.FileAccess.FileExists(resPath)) return null;

            using var file = Godot.FileAccess.Open(resPath, Godot.FileAccess.ModeFlags.Read);
            if (file == null) return null;

            var jsonText = file.GetAsText();
            var overrides = JsonSerializer.Deserialize<Dictionary<string, string>>(jsonText);
            return overrides is { Count: > 0 } ? overrides : null;
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Failed reading localization overrides ({resPath}): {ex.Message}");
            return null;
        }
    }

    private static Dictionary<string, string> GetOrCreateOriginalBucket(string locale, string tableName)
    {
        var bucketKey = $"{locale}:{tableName}";
        if (!OriginalEntries.TryGetValue(bucketKey, out var bucket))
        {
            bucket = new Dictionary<string, string>(StringComparer.Ordinal);
            OriginalEntries[bucketKey] = bucket;
        }
        return bucket;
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
    /// 主动刷新当前语言（zhs 或 eng）全部 6 张激活的 LocTable：
    /// - 启动时确保即使 LocManager 早于 ModEntry.Initialize 加载也能立即生效；
    /// - BaseLib 开关或语言切换时即时生效或干净恢复全部 6 张表的原版文本。
    /// </summary>
    public static void RefreshActiveTable()
    {
        try
        {
            var locManager = LocManager.Instance;
            if (locManager == null) return;

            var locale = ResolveSupportedLocale(locManager.Language);
            if (locale == null) return;

            var applyCustom = GeminiSilentConfig.EnableMod && GeminiSilentConfig.EnableTextOverride;
            var totalUpdated = 0;
            var totalRestored = 0;
            var touchedTables = 0;

            foreach (var tableName in SupportedTableNames)
            {
                LocTable? table;
                try
                {
                    table = locManager.GetTable(tableName);
                }
                catch
                {
                    continue;
                }

                if (table == null) continue;

                var resPath = GetOverridePath(locale, tableName);
                var overrides = TryLoadOverrides(resPath);
                var originals = GetOrCreateOriginalBucket(locale, tableName);

                if (overrides != null)
                {
                    // Snapshot original vanilla entries once before any overwrite
                    foreach (var key in overrides.Keys)
                    {
                        if (!originals.ContainsKey(key) && table.HasEntry(key))
                        {
                            var raw = table.GetRawText(key);
                            if (raw != null)
                            {
                                originals[key] = raw;
                            }
                        }
                    }
                }

                if (applyCustom && overrides != null)
                {
                    table.MergeWith(overrides);
                    totalUpdated += overrides.Count;
                    touchedTables++;
                }
                else if (!applyCustom && originals.Count > 0)
                {
                    table.MergeWith(originals);
                    totalRestored += originals.Count;
                    touchedTables++;
                }
            }

            if (touchedTables > 0)
            {
                if (applyCustom)
                {
                    GD.Print($"[{ModEntry.ModId}] Active {locale} tables updated ({touchedTables} tables, {totalUpdated} Hakimi entries).");
                }
                else
                {
                    GD.Print($"[{ModEntry.ModId}] Active {locale} tables restored ({touchedTables} tables, {totalRestored} vanilla entries).");
                }

                TryTriggerLocaleChange(locManager);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RefreshActiveTable skipped: {ex.Message}");
        }
    }

    private static bool TryMatchSupportedTable(string normalizedPath, out string locale, out string tableName, out string resPath)
    {
        foreach (var loc in SupportedLocales)
        {
            foreach (var tbl in SupportedTableNames)
            {
                var suffixSlash = $"/{loc}/{tbl}.json";
                var exactRel = $"{loc}/{tbl}.json";
                if (normalizedPath.EndsWith(suffixSlash, StringComparison.OrdinalIgnoreCase)
                    || normalizedPath.Equals(exactRel, StringComparison.OrdinalIgnoreCase))
                {
                    locale = loc;
                    tableName = tbl;
                    resPath = GetOverridePath(loc, tbl);
                    return true;
                }
            }
        }

        locale = string.Empty;
        tableName = string.Empty;
        resPath = string.Empty;
        return false;
    }

    [HarmonyPostfix]
    public static void LoadTablePostfix(string path, ref Dictionary<string, string>? __result)
    {
        if (__result == null || string.IsNullOrEmpty(path)) return;

        var norm = path.Replace('\\', '/');
        if (!TryMatchSupportedTable(norm, out var locale, out var tableName, out var resPath)) return;

        try
        {
            var overrides = TryLoadOverrides(resPath);
            if (overrides == null) return;

            var originals = GetOrCreateOriginalBucket(locale, tableName);

            // Always snapshot vanilla text before potentially overwriting
            foreach (var key in overrides.Keys)
            {
                if (!originals.ContainsKey(key) && __result.TryGetValue(key, out var vanillaVal))
                {
                    originals[key] = vanillaVal;
                }
            }

            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableTextOverride) return;

            foreach (var kv in overrides)
            {
                __result[kv.Key] = kv.Value;
            }

            GD.Print($"[{ModEntry.ModId}] Applied {overrides.Count} {locale} Hakimi localization entries to '{tableName}' on LoadTable.");
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Text override merge skipped for '{locale}/{tableName}': {ex.Message}");
        }
    }
}

/// <summary>
/// 严格隔离共享古遗物 YummyCookie 的风味文案：
/// 在支持的语言（zhs / eng）、非 Canonical 实例、且持有者为静默猎手（遵循 LocalPlayerOnly）时返回
/// YUMMY_COOKIE.SILENT.flavor，避免原版全局 YUMMY_COOKIE.flavor 泄漏给其他 4 位角色。
/// </summary>
[HarmonyPatch(typeof(RelicModel), nameof(RelicModel.Flavor), MethodType.Getter)]
public static class YummyCookieFlavorPatch
{
    [HarmonyPostfix]
    public static void FlavorPostfix(RelicModel __instance, ref LocString __result)
    {
        try
        {
            if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableTextOverride) return;
            if (__instance is not YummyCookie) return;
            // CRITICAL: RelicModel.Owner calls AssertMutable() which throws on canonical library instances!
            if (__instance.IsCanonical) return;

            var owner = __instance.Owner;
            if (owner?.Character is not Silent) return;
            if (GeminiSilentConfig.LocalPlayerOnly && LocalContext.NetId.HasValue && !LocalContext.IsMe(owner)) return;

            var locManager = LocManager.Instance;
            if (locManager == null) return;
            if (LocalizationPatch.ResolveSupportedLocale(locManager.Language) == null) return;

            var relicsTable = locManager.GetTable("relics");
            if (relicsTable == null || !relicsTable.HasEntry(LocalizationPatch.YummyCookieSilentFlavorKey)) return;

            __result = new LocString("relics", LocalizationPatch.YummyCookieSilentFlavorKey);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] YummyCookieFlavorPatch skipped: {ex.Message}");
        }
    }
}
