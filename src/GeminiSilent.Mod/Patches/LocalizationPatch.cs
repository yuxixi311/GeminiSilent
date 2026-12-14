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
/// 将 GeminiSilentText.pck 中的简体中文「哈基米」全量 6 张文案表安全合并进 zhs/*.json：
/// 1. 支持 characters / ancients / epochs / relics / achievements / events 共 6 张表（107 条实装键）；
/// 2. 每张表首次覆盖前缓存全部目标键的原版文本至 OriginalEntries[tableName]；
/// 3. 在 LoadTablePostfix（切语言/重新加载）与 RefreshActiveTable（首启立即生效 + BaseLib 开关实时切换）中
///    按 EnableMod && EnableTextOverride 精确切换「哈基米」或干净回退原版「静默猎手」，0 残留；
/// 4. 配套 YummyCookieFlavorPatch 对 RelicModel.Flavor 做只读 Postfix，严格限定仅静默猎手持有
///    YummyCookie 时返回 YUMMY_COOKIE.SILENT.flavor，绝不污染其他 4 名角色！
/// </summary>
[HarmonyPatch(typeof(LocManager), "LoadTable", new[] { typeof(string) })]
public static class LocalizationPatch
{
    public const string ZhsOverrideRoot = "res://gemini_silent_text/localization/zhs/";
    public const string YummyCookieSilentFlavorKey = "YUMMY_COOKIE.SILENT.flavor";

    private static readonly (string TableName, string ResPath)[] SupportedTables =
    {
        ("characters",   ZhsOverrideRoot + "characters.json"),
        ("ancients",     ZhsOverrideRoot + "ancients.json"),
        ("epochs",       ZhsOverrideRoot + "epochs.json"),
        ("relics",       ZhsOverrideRoot + "relics.json"),
        ("achievements", ZhsOverrideRoot + "achievements.json"),
        ("events",       ZhsOverrideRoot + "events.json"),
    };

    private static readonly Dictionary<string, Dictionary<string, string>> OriginalEntries =
        new(StringComparer.OrdinalIgnoreCase);

    private static readonly MethodInfo? TriggerLocaleChangeMethod =
        AccessTools.Method(typeof(LocManager), "TriggerLocaleChange");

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
            GD.PushWarning($"[{ModEntry.ModId}] Failed reading zhs localization overrides ({resPath}): {ex.Message}");
            return null;
        }
    }

    private static Dictionary<string, string> GetOrCreateOriginalBucket(string tableName)
    {
        if (!OriginalEntries.TryGetValue(tableName, out var bucket))
        {
            bucket = new Dictionary<string, string>(StringComparer.Ordinal);
            OriginalEntries[tableName] = bucket;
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
    /// 主动刷新全部 6 张激活的 zhs LocTable：
    /// - 启动时确保即使 LocManager 早于 ModEntry.Initialize 加载也能立即生效；
    /// - BaseLib 开关切换时即时生效或干净恢复全部 6 张表的原版文本。
    /// </summary>
    public static void RefreshActiveTable()
    {
        try
        {
            var locManager = LocManager.Instance;
            if (locManager == null) return;
            if (!string.Equals(locManager.Language, "zhs", StringComparison.OrdinalIgnoreCase)) return;

            var cfg = GeminiSilentConfig.Instance;
            var applyCustom = cfg.EnableMod && cfg.EnableTextOverride;
            var totalUpdated = 0;
            var totalRestored = 0;
            var touchedTables = 0;

            foreach (var (tableName, resPath) in SupportedTables)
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

                var overrides = TryLoadOverrides(resPath);
                var originals = GetOrCreateOriginalBucket(tableName);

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
                    GD.Print($"[{ModEntry.ModId}] Active zhs tables updated ({touchedTables} tables, {totalUpdated} Hakimi entries).");
                }
                else
                {
                    GD.Print($"[{ModEntry.ModId}] Active zhs tables restored ({touchedTables} tables, {totalRestored} vanilla entries).");
                }

                TryTriggerLocaleChange(locManager);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RefreshActiveTable skipped: {ex.Message}");
        }
    }

    private static bool TryMatchSupportedTable(string normalizedPath, out string tableName, out string resPath)
    {
        foreach (var entry in SupportedTables)
        {
            var suffixSlash = $"/zhs/{entry.TableName}.json";
            var exactRel = $"zhs/{entry.TableName}.json";
            if (normalizedPath.EndsWith(suffixSlash, StringComparison.OrdinalIgnoreCase)
                || normalizedPath.Equals(exactRel, StringComparison.OrdinalIgnoreCase))
            {
                tableName = entry.TableName;
                resPath = entry.ResPath;
                return true;
            }
        }

        tableName = string.Empty;
        resPath = string.Empty;
        return false;
    }

    [HarmonyPostfix]
    public static void LoadTablePostfix(string path, ref Dictionary<string, string>? __result)
    {
        if (__result == null || string.IsNullOrEmpty(path)) return;

        var norm = path.Replace('\\', '/');
        if (!TryMatchSupportedTable(norm, out var tableName, out var resPath)) return;

        try
        {
            var overrides = TryLoadOverrides(resPath);
            if (overrides == null) return;

            var originals = GetOrCreateOriginalBucket(tableName);

            // Always snapshot vanilla text before potentially overwriting
            foreach (var key in overrides.Keys)
            {
                if (!originals.ContainsKey(key) && __result.TryGetValue(key, out var vanillaVal))
                {
                    originals[key] = vanillaVal;
                }
            }

            var cfg = GeminiSilentConfig.Instance;
            if (!cfg.EnableMod || !cfg.EnableTextOverride) return;

            foreach (var kv in overrides)
            {
                __result[kv.Key] = kv.Value;
            }

            GD.Print($"[{ModEntry.ModId}] Applied {overrides.Count} zhs Hakimi localization entries to '{tableName}' on LoadTable.");
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Text override merge skipped for '{tableName}': {ex.Message}");
        }
    }
}

/// <summary>
/// 严格隔离共享古遗物 YummyCookie 的风味文案：
/// 仅在简体中文 (zhs)、非 Canonical 实例、且持有者为静默猎手（遵循 LocalPlayerOnly）时返回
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
            var cfg = GeminiSilentConfig.Instance;
            if (!cfg.EnableMod || !cfg.EnableTextOverride) return;
            if (__instance is not YummyCookie) return;
            // CRITICAL: RelicModel.Owner calls AssertMutable() which throws on canonical library instances!
            if (__instance.IsCanonical) return;

            var owner = __instance.Owner;
            if (owner?.Character is not Silent) return;
            if (cfg.LocalPlayerOnly && !LocalContext.IsMe(owner)) return;

            var locManager = LocManager.Instance;
            if (locManager == null) return;
            if (!string.Equals(locManager.Language, "zhs", StringComparison.OrdinalIgnoreCase)) return;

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
