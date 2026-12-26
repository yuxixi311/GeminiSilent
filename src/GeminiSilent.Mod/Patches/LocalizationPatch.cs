using System;
using System.Collections.Generic;
using System.Reflection;
using System.Runtime.CompilerServices;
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
/// 2. 按每次实际载入的表记录原文与缺省键，支持游戏内实时切换中/英文与 BaseLib 开关热切零残留；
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

    // Both hosts pass the dictionary returned by LoadTable directly to LocTable.
    // Ownership belongs to this load, not to a locale string shared by later tables.
    private sealed class TableOwnership
    {
        internal readonly Dictionary<string, string?> Original = new(StringComparer.Ordinal);
        internal readonly Dictionary<string, string> Applied = new(StringComparer.Ordinal);
    }

    private static readonly ConditionalWeakTable<object, TableOwnership> Tables = new();
    private const BindingFlags Fields = BindingFlags.Instance | BindingFlags.NonPublic;
    private static readonly FieldInfo? Translations = typeof(LocTable).GetField("_translations", Fields);
    private static readonly FieldInfo? Fallback = typeof(LocTable).GetField("_fallback", Fields);
    private static bool _refreshing;

    /// <summary>
    /// BaseLib Mod Config (settings_ui) bilingual labels & hover tooltips under our own GEMINISILENT-* prefix.
    /// Always injected independently of EnableMod/EnableTextOverride so players can always read & toggle settings.
    /// </summary>
    internal static readonly Dictionary<string, string> SettingsUiZhs = new(StringComparer.Ordinal)
    {
        ["GEMINISILENT.mod_title"] = "GeminiSilent · 哈基米",
        ["GEMINISILENT-CORE_MODULES.title"] = "核心外观模块",
        ["GEMINISILENT-PERFORMANCE_AND_PRESENTATION.title"] = "演出、特效与性能",
        ["GEMINISILENT-MULTIPLAYER.title"] = "联机与多端隔离",

        ["GEMINISILENT-ENABLE_MOD.title"] = "启用哈基米 / Gemini猫娘皮肤（总开关）",
        ["GEMINISILENT-ENABLE_MOD.hover.desc"] = "关闭后一键无痕恢复原版静默猎手全部美术、动画、音效与文案。",

        ["GEMINISILENT-ENABLE_SKELETON.title"] = "启用猫娘 Spine 战斗骨骼与动作",
        ["GEMINISILENT-ENABLE_SKELETON.hover.desc"] = "切换静默猎手战斗模型为 55 动作 Spine 4.2.43 星夜猫娘骨骼（含星辉退场动画与真假商人立绘）。",

        ["GEMINISILENT-ENABLE_CARD_FRAME.title"] = "启用蓝紫星夜幻彩卡框",
        ["GEMINISILENT-ENABLE_CARD_FRAME.hover.desc"] = "为静默猎手卡牌应用蓝紫星夜微光着色器卡框。",

        ["GEMINISILENT-ENABLE_CARD_CLASS_HINT.title"] = "启用五类手牌色彩提示",
        ["GEMINISILENT-ENABLE_CARD_CLASS_HINT.hover.desc"] = "用宝石色牌匾、卡框微光和画框下沿区分攻击、能力、施毒、格挡与通用技能，不更改原版牌型文字。",

        ["GEMINISILENT-ENABLE_CARD_ART.title"] = "启用 92 张原创猫娘卡面",
        ["GEMINISILENT-ENABLE_CARD_ART.hover.desc"] = "替换全部 89 张静默猎手卡牌及 3 张衍生/先古牌的满血高清卡面插画。",

        ["GEMINISILENT-ENABLE_ICONS.title"] = "启用图标、能量球与星夜亮紫地图画笔",
        ["GEMINISILENT-ENABLE_ICONS.hover.desc"] = "替换 10 枚静默遗物图标、五层星辉能量球、联机四手与鲜明亮紫地图作画线条。",

        ["GEMINISILENT-ENABLE_TEXT_OVERRIDE.title"] = "启用中英双语角色文案",
        ["GEMINISILENT-ENABLE_TEXT_OVERRIDE.hover.desc"] = "简体中文显示「哈基米」双语风味文案，英文环境自动显示「Hakimi」。",

        ["GEMINISILENT-ENABLE_CARD_DIRECTOR.title"] = "启用出牌演出导演（分镜动作）",
        ["GEMINISILENT-ENABLE_CARD_DIRECTOR.hover.desc"] = "根据打出的卡牌流派自动触发对应的突刺、施毒、星盾、空翻等专属战斗演出。",

        ["GEMINISILENT-ENABLE_FULL_SCREEN_FINISHER_EFFECTS.title"] = "启用高燃技能全屏特效",
        ["GEMINISILENT-ENABLE_FULL_SCREEN_FINISHER_EFFECTS.hover.desc"] = "打出核心大牌时播放对应的全屏星辉与残影视觉特效。",

        ["GEMINISILENT-ENABLE_PERSISTENT_STATUS_AURAS.title"] = "启用 23 种常驻星辉状态光环",
        ["GEMINISILENT-ENABLE_PERSISTENT_STATUS_AURAS.hover.desc"] = "在角色周身渲染幽魂形态、余像、精准、淬毒等 23 种动态能力光环。",

        ["GEMINISILENT-ENABLE_EXTENDED_COMBAT_VFX.title"] = "启用战斗扩展粒子与星晶刀气",
        ["GEMINISILENT-ENABLE_EXTENDED_COMBAT_VFX.hover.desc"] = "开启小刀弹幕轨迹、星雾毒爆波纹、护盾星晶与拖尾残影等扩展粒子特效。",

        ["GEMINISILENT-CUT_IN_TRIGGER_CHANCE.title"] = "左侧对话弹窗触发概率",
        ["GEMINISILENT-CUT_IN_TRIGGER_CHANCE.hover.desc"] = "自定义战斗与营火左侧猫娘对话弹窗的触发概率：0% 完全关闭，100% 每次满足条件时触发（默认 100%）。",

        ["GEMINISILENT-ENABLE_KILL_SHOW.title"] = "启用致死斩杀动画（一键开关）",
        ["GEMINISILENT-ENABLE_KILL_SHOW.hover.desc"] = "一键开启或关闭终结战斗时的全屏斩杀动画大片（播放中点击鼠标 / 空格 / ESC 可随时跳过）。",

        ["GEMINISILENT-SHIV_KILL_CHAIN_THRESHOLD.title"] = "小刀斩杀触发张数门槛",
        ["GEMINISILENT-SHIV_KILL_CHAIN_THRESHOLD.hover.desc"] = "同一回合内累计打出达到该张数的小刀并用小刀终结战斗时，触发小刀连斩动画（范围 2-8，默认 4）。",

        ["GEMINISILENT-POISON_LETHAL_DAMAGE_THRESHOLD.title"] = "单次毒爆斩杀伤害门槛",
        ["GEMINISILENT-POISON_LETHAL_DAMAGE_THRESHOLD.hover.desc"] = "单次中毒结算造成达到该数值的理论毒伤并终结战斗时触发毒爆动画（按未截断理论毒伤计，含溢出伤害：例如 36 血小怪挂 50 毒按 50 计算；默认 40）。",

        ["GEMINISILENT-EFFECT_QUALITY.title"] = "特效画质档位",
        ["GEMINISILENT-EFFECT_QUALITY.hover.desc"] = "在 Steam Deck / 核显可切换中/低档以降低粒子与着色器开销。",
        ["GEMINISILENT-EFFECT_QUALITY.Low"] = "低（省电 / Steam Deck）",
        ["GEMINISILENT-EFFECT_QUALITY.Medium"] = "中（均衡）",
        ["GEMINISILENT-EFFECT_QUALITY.High"] = "高（满血星辉）",

        ["GEMINISILENT-CARD_FRAME_SHIMMER_SPEED.title"] = "卡框星辉流光速度",
        ["GEMINISILENT-CARD_FRAME_SHIMMER_SPEED.hover.desc"] = "调整静默猎手幻彩卡框的流光流动速度（0.0x 为静态星夜渐变）。",

        ["GEMINISILENT-REPLACE_TEAMMATE_SILENT.title"] = "联机同步替换其他静默猎手玩家",
        ["GEMINISILENT-REPLACE_TEAMMATE_SILENT.hover.desc"] = "开启后多人联机中，凡订阅并启用本模组的客户端会将场上所有选择静默猎手的队友一并渲染为哈基米外观与动作（默认开启；纯视觉，不影响玩法或未安装玩家的视角）。",
    };

    internal static readonly Dictionary<string, string> SettingsUiEng = new(StringComparer.Ordinal)
    {
        ["GEMINISILENT.mod_title"] = "GeminiSilent (Hakimi)",
        ["GEMINISILENT-CORE_MODULES.title"] = "Core Skin Modules",
        ["GEMINISILENT-PERFORMANCE_AND_PRESENTATION.title"] = "Presentation, VFX & Performance",
        ["GEMINISILENT-MULTIPLAYER.title"] = "Multiplayer Isolation",

        ["GEMINISILENT-ENABLE_MOD.title"] = "Enable Hakimi / Gemini Catgirl Skin (Master)",
        ["GEMINISILENT-ENABLE_MOD.hover.desc"] = "Turn off to cleanly revert all Silent art, animations, SFX, and text back to vanilla.",

        ["GEMINISILENT-ENABLE_SKELETON.title"] = "Enable Spine Combat Rig & Animations",
        ["GEMINISILENT-ENABLE_SKELETON.hover.desc"] = "Replaces The Silent combat rig with the 55-animation Spine 4.2.43 starlit catgirl skeleton, farewell animation, and merchant sprites.",

        ["GEMINISILENT-ENABLE_CARD_FRAME.title"] = "Enable Starlit Prismatic Card Frame",
        ["GEMINISILENT-ENABLE_CARD_FRAME.hover.desc"] = "Applies the shimmering blue-violet starlit shader frame to Silent cards.",

        ["GEMINISILENT-ENABLE_CARD_CLASS_HINT.title"] = "Show Five Card Class Accents",
        ["GEMINISILENT-ENABLE_CARD_CLASS_HINT.hover.desc"] = "Subtle rim, plaque and portrait accents distinguish attacks, powers, poison, block and utility skills. The original type labels stay unchanged.",

        ["GEMINISILENT-ENABLE_CARD_ART.title"] = "Enable All 92 Custom Card Portraits",
        ["GEMINISILENT-ENABLE_CARD_ART.hover.desc"] = "Replaces all 89 Silent cards plus 3 generated/ancient cards with full-bleed lossless portraits.",

        ["GEMINISILENT-ENABLE_ICONS.title"] = "Enable Icons, Energy Orb & Purple Map Pen",
        ["GEMINISILENT-ENABLE_ICONS.hover.desc"] = "Replaces 10 Silent relics, the 5-layer Starlight Energy Orb, multiplayer hands, and upgrades Silent's map pen to vivid starlit purple.",

        ["GEMINISILENT-ENABLE_TEXT_OVERRIDE.title"] = "Enable Bilingual Localization (zh / en)",
        ["GEMINISILENT-ENABLE_TEXT_OVERRIDE.hover.desc"] = "Displays Hakimi flavor text in English and 哈基米 flavor text in Simplified Chinese.",

        ["GEMINISILENT-ENABLE_CARD_DIRECTOR.title"] = "Enable Card Action Director",
        ["GEMINISILENT-ENABLE_CARD_DIRECTOR.hover.desc"] = "Triggers bespoke dashes, poison flourishes, star-shields, and flips matched to each card played.",

        ["GEMINISILENT-ENABLE_FULL_SCREEN_FINISHER_EFFECTS.title"] = "Enable Signature Card Full-Screen VFX",
        ["GEMINISILENT-ENABLE_FULL_SCREEN_FINISHER_EFFECTS.hover.desc"] = "Plays dramatic starlight and afterimage overlays for signature power/skill cards.",

        ["GEMINISILENT-ENABLE_PERSISTENT_STATUS_AURAS.title"] = "Enable 23 Persistent Status Auras",
        ["GEMINISILENT-ENABLE_PERSISTENT_STATUS_AURAS.hover.desc"] = "Renders dynamic starlight auras for 23 Silent powers such as Wraith Form, After Image, Accuracy, and Envenom.",

        ["GEMINISILENT-ENABLE_EXTENDED_COMBAT_VFX.title"] = "Enable Extended Combat Particles & Trails",
        ["GEMINISILENT-ENABLE_EXTENDED_COMBAT_VFX.hover.desc"] = "Enables crystal shiv trails, nebula poison bursts, prism shield shards, and motion afterimages.",

        ["GEMINISILENT-CUT_IN_TRIGGER_CHANCE.title"] = "Left Cut-In Popup Trigger Chance",
        ["GEMINISILENT-CUT_IN_TRIGGER_CHANCE.hover.desc"] = "Sets the trigger probability for the left-side Hakimi combat/campfire portrait dialog: 0% disables completely, 100% triggers every eligible event (default 100%).",

        ["GEMINISILENT-ENABLE_KILL_SHOW.title"] = "Enable Lethal Kill-Show Finishers (Master)",
        ["GEMINISILENT-ENABLE_KILL_SHOW.hover.desc"] = "One-click toggle for full-screen combat-ending anime finishers (click / Space / ESC to skip anytime).",

        ["GEMINISILENT-SHIV_KILL_CHAIN_THRESHOLD.title"] = "Shiv Finisher Count Threshold",
        ["GEMINISILENT-SHIV_KILL_CHAIN_THRESHOLD.hover.desc"] = "Minimum Shivs played in the same turn to trigger the Shiv finisher on a combat-ending Shiv kill (range 2-8, default 4).",

        ["GEMINISILENT-POISON_LETHAL_DAMAGE_THRESHOLD.title"] = "Single-Resolution Poison Damage Threshold",
        ["GEMINISILENT-POISON_LETHAL_DAMAGE_THRESHOLD.hover.desc"] = "Minimum unclipped Poison resolution damage (including overkill, uncapped by enemy Max HP—e.g. 50 Poison on a 36-HP enemy counts as 50) to trigger the Poison finisher on victory (default 40).",

        ["GEMINISILENT-EFFECT_QUALITY.title"] = "Effect Quality Preset",
        ["GEMINISILENT-EFFECT_QUALITY.hover.desc"] = "Lower for Steam Deck / integrated GPUs to reduce particle and shader cost.",
        ["GEMINISILENT-EFFECT_QUALITY.Low"] = "Low (Steam Deck / Eco)",
        ["GEMINISILENT-EFFECT_QUALITY.Medium"] = "Medium (Balanced)",
        ["GEMINISILENT-EFFECT_QUALITY.High"] = "High (Full Starlight)",

        ["GEMINISILENT-CARD_FRAME_SHIMMER_SPEED.title"] = "Card Frame Shimmer Speed",
        ["GEMINISILENT-CARD_FRAME_SHIMMER_SPEED.hover.desc"] = "Adjusts the starlit card frame shimmer speed (0.0x = static starlit gradient).",

        ["GEMINISILENT-REPLACE_TEAMMATE_SILENT.title"] = "Show Skin on Other Silent Players (Co-op)",
        ["GEMINISILENT-REPLACE_TEAMMATE_SILENT.hover.desc"] = "When enabled in multiplayer, teammates who choose The Silent also render as Hakimi with animations and auras on your screen (enabled by default; purely visual).",
    };

    private static bool IsChineseLanguageCode(string? rawLang)
    {
        if (string.IsNullOrWhiteSpace(rawLang)) return false;
        var lang = rawLang.Trim().ToLowerInvariant();
        return lang == "zhs" || lang == "zht" || lang == "zh" || lang.StartsWith("zh_") || lang.StartsWith("zh-");
    }

    private static Dictionary<string, string> GetSettingsUiEntriesForLanguage(string? rawLang)
        => IsChineseLanguageCode(rawLang) ? SettingsUiZhs : SettingsUiEng;

    private static string GetSettingsUiLanguage(string normalizedPath)
    {
        // During a language switch the table's locale can differ from the active one.
        var slash = normalizedPath.LastIndexOf('/');
        if (slash < 0) return GetActiveLocaleCode();

        var directory = normalizedPath[..slash].TrimEnd('/');
        var locale = directory[(directory.LastIndexOf('/') + 1)..];
        return locale is "" or "." ? GetActiveLocaleCode() : locale;
    }

    private static void EnsureSettingsUiEntries(LocManager locManager)
    {
        try
        {
            var settingsTable = locManager.GetTable("settings_ui");
            if (settingsTable == null) return;
            settingsTable.MergeWith(GetSettingsUiEntriesForLanguage(GetActiveLocaleCode()));
        }
        catch
        {
            // Non-fatal if settings_ui table has not loaded yet
        }
    }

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

    // Only write a known original, and only undo our exact value. User language
    // overrides and mod tables merged later must survive both sides of a switch.
    internal static bool SyncEntries(object identity, Dictionary<string, string> entries,
        Dictionary<string, string> overrides, bool enabled)
    {
        var state = Tables.GetOrCreateValue(identity);
        var changed = false;
        foreach (var (key, value) in overrides)
        {
            entries.TryGetValue(key, out var current);
            if (!state.Original.TryGetValue(key, out var original))
                state.Original[key] = original = current;
            if (state.Applied.TryGetValue(key, out var last) && current != last)
                state.Applied.Remove(key);
            if (enabled && current == original && current != value)
            {
                entries[key] = value;
                state.Applied[key] = value;
                changed = true;
            }
            else if (!enabled && state.Applied.Remove(key))
            {
                if (original == null) entries.Remove(key);
                else entries[key] = original;
                changed = true;
            }
        }
        return changed;
    }

    internal static bool KnownCharacterText(string key, string displayed)
    {
        var manager = LocManager.Instance;
        if (manager == null || ResolveSupportedLocale(manager.Language) is not { } locale) return false;
        var table = manager.GetTable("characters");
        if (Translations?.GetValue(table) is not Dictionary<string, string> entries ||
            !Tables.TryGetValue(entries, out var known) || !known.Original.TryGetValue(key, out var stock)) return false;
        return displayed == stock || (TryLoadOverrides(GetOverridePath(locale, "characters")) is { } custom &&
            custom.TryGetValue(key, out var value) && value == displayed);
    }

    private static bool SyncTable(LocTable table, string locale, string tableName, bool enabled)
    {
        var overrides = TryLoadOverrides(GetOverridePath(locale, tableName));
        if (overrides == null) return false;
        if (Translations?.GetValue(table) is Dictionary<string, string> entries)
        {
            // A late mod can first see a table after user/other-mod overrides
            // were merged. Seed from the unmerged host file when available.
            if (!Tables.TryGetValue(entries, out _) &&
                TryLoadOverrides($"res://localization/{locale}/{tableName}.json") is { } stock)
            {
                var state = Tables.GetOrCreateValue(entries);
                foreach (var key in overrides.Keys)
                    state.Original[key] = stock.GetValueOrDefault(key);
            }
            return SyncEntries(entries, entries, overrides, enabled);
        }

        // On an unknown host, the public API can restore existing keys only.
        var present = new Dictionary<string, string>();
        foreach (var key in overrides.Keys)
            if (table.HasEntry(key)) present[key] = table.GetRawText(key);
        var known = new Dictionary<string, string>();
        foreach (var key in present.Keys) known[key] = overrides[key];
        if (!SyncEntries(table, present, known, enabled)) return false;
        table.MergeWith(present);
        return true;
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
        if (_refreshing) return;
        _refreshing = true;
        try
        {
            var locManager = LocManager.Instance;
            if (locManager == null) return;
            EnsureSettingsUiEntries(locManager);
            var locale = ResolveSupportedLocale(locManager.Language);
            var enabled = GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableTextOverride;
            var changed = false;
            foreach (var name in SupportedTableNames)
            {
                LocTable? table;
                try { table = locManager.GetTable(name); }
                catch { continue; }
                if (table == null) continue;
                if (locale != null) changed |= SyncTable(table, locale, name, enabled);
                // Non-English locales also retain a separate English fallback.
                if (Fallback?.GetValue(table) is LocTable fallback && fallback != table)
                    changed |= SyncTable(fallback, "eng", name, enabled && locale != null);
            }
            if (changed) TryTriggerLocaleChange(locManager);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] RefreshActiveTable skipped: {ex.Message}");
        }
        finally { _refreshing = false; }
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

        // Always inject our own GEMINISILENT-* Mod Config UI strings into settings_ui.json
        if (norm.EndsWith("/settings_ui.json", StringComparison.OrdinalIgnoreCase)
            || norm.Equals("settings_ui.json", StringComparison.OrdinalIgnoreCase))
        {
            try
            {
                var entries = GetSettingsUiEntriesForLanguage(GetSettingsUiLanguage(norm));
                foreach (var kv in entries)
                {
                    __result[kv.Key] = kv.Value;
                }
            }
            catch (Exception ex)
            {
                GD.PushWarning($"[{ModEntry.ModId}] Settings UI localization merge skipped: {ex.Message}");
            }
            return;
        }

        // ModManager calls this same loader for third-party additions before
        // merging them. Never rewrite their dictionaries or adopt their values.
        if (norm.Contains("://", StringComparison.Ordinal) &&
            !norm.StartsWith("res://localization/", StringComparison.OrdinalIgnoreCase)) return;
        if (!TryMatchSupportedTable(norm, out var locale, out var tableName, out var resPath)) return;

        try
        {
            var overrides = TryLoadOverrides(resPath);
            if (overrides == null) return;

            SyncEntries(__result, __result, overrides,
                GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableTextOverride);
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
            if (!GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableTextOverride) return;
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
