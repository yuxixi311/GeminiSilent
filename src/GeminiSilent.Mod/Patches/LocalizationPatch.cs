using System;
using System.Collections.Generic;
using System.Text.Json;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;

namespace GeminiSilent.Patches;

/// <summary>
/// 将 GeminiSilentText.pck 中的简体中文「哈基米」角色名与二创文案安全合并进 zhs/characters.json。
/// 仅增量覆盖 SILENT.* 键，绝不破坏其他角色或其他语种文本，且受 BaseLib EnableTextOverride 开关控制。
/// </summary>
[HarmonyPatch(typeof(LocManager), "LoadTable", new[] { typeof(string) })]
public static class LocalizationPatch
{
    public const string ZhsCharactersOverridePath = "res://gemini_silent_text/localization/zhs/characters.json";

    [HarmonyPostfix]
    public static void LoadTablePostfix(string path, ref Dictionary<string, string>? __result)
    {
        var cfg = GeminiSilentConfig.Instance;
        if (!cfg.EnableMod || !cfg.EnableTextOverride) return;
        if (__result == null || string.IsNullOrEmpty(path)) return;

        var norm = path.Replace('\\', '/');
        if (!norm.EndsWith("/zhs/characters.json", StringComparison.OrdinalIgnoreCase)
            && !norm.Equals("zhs/characters.json", StringComparison.OrdinalIgnoreCase))
        {
            return;
        }

        try
        {
            if (!Godot.FileAccess.FileExists(ZhsCharactersOverridePath)) return;

            using var file = Godot.FileAccess.Open(ZhsCharactersOverridePath, Godot.FileAccess.ModeFlags.Read);
            if (file == null) return;

            var jsonText = file.GetAsText();
            var overrides = JsonSerializer.Deserialize<Dictionary<string, string>>(jsonText);
            if (overrides == null || overrides.Count == 0) return;

            foreach (var kv in overrides)
            {
                __result[kv.Key] = kv.Value;
            }
            GD.Print($"[{ModEntry.ModId}] Applied {overrides.Count} zhs Hakimi localization entries.");
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Text override merge skipped: {ex.Message}");
        }
    }
}
