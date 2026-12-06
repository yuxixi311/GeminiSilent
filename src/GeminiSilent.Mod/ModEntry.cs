using System;
using System.Reflection;
using BaseLib.Config;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Modding;

namespace GeminiSilent;

/// <summary>
/// GeminiSilent（哈基米 / Gemini 猫娘 · 静默猎手全替换外观 Mod）入口。
/// 严格遵守：零玩法侵入 (affects_gameplay: false)、免费非商业同人署名、全模块独立开关。
/// 原型角色署名：ZipZipPipe（胖次狐）《大AI和小AI们》Gemini 娘（非 Google / 非 Mega Crit 官方）。
/// </summary>
[ModInitializer(nameof(Initialize))]
public static class ModEntry
{
    public const string ModId = "GeminiSilent";
    private static Harmony? _harmony;
    private static bool _initialized;

    public static void Initialize()
    {
        if (_initialized) return;
        _initialized = true;

        try
        {
            var config = new GeminiSilentConfig();
            ModConfigRegistry.Register(ModId, config);
            config.ConfigChanged += (_, _) =>
            {
                Patches.CardFramePatch.RefreshShaderParameters();
            };

            _harmony = new Harmony("com.yuxixi311.geminisilent");
            _harmony.PatchAll(Assembly.GetExecutingAssembly());

            GD.Print($"[{ModId}] Initialized cleanly (v0.1.0, affects_gameplay=false).");
        }
        catch (Exception ex)
        {
            GD.PushError($"[{ModId}] Initialization failed: {ex}");
        }
    }
}
