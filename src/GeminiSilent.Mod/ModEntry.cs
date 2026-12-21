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
            // Instantiate & register singleton config cleanly inside ModEntry.Initialize (after Godot & BaseLib are ready)
            var config = GeminiSilentConfig.Instance ?? new GeminiSilentConfig();
            ModConfigRegistry.Register(ModId, config);
            try
            {
                // Explicit reload guard after Register since ModConfigRegistry.Register does not invoke Load()
                config.Load();
            }
            catch (Exception loadEx)
            {
                GD.PushWarning($"[{ModId}] Non-fatal config reload skipped: {loadEx.Message}");
            }

            void RefreshLiveModules()
            {
                Patches.CardFramePatch.RefreshShaderParameters();
                Patches.CreatureVisualsPatch.RefreshQualityTier();
                Patches.CreatureVisualsPatch.RefreshCinemaOptions();
                Patches.CharacterUiPatch.RefreshActivePortraits();
                Patches.RelicIconPatch.RefreshRelicIconCache();
                Patches.EnergyOrbPatch.RefreshActiveCounters();
                Patches.LocalizationPatch.RefreshActiveTable();
            }

            config.ConfigChanged += (_, _) => RefreshLiveModules();
            config.OnConfigReloaded += RefreshLiveModules;

            _harmony = new Harmony("com.yuxixi311.geminisilent");
            // These patches decorate cards in flight. A conflicting cosmetic
            // hook must not stop character, UI and scene patches from loading.
            foreach (var type in Assembly.GetExecutingAssembly().GetTypes())
            {
                if (type == typeof(Patches.DreamForeground) ||
                    type == typeof(Patches.PulseForeground) ||
                    type == typeof(Patches.StrangleCue) ||
                    type == typeof(Patches.CardTrailPatch) ||
                    type == typeof(Patches.FlaskWarmupPatch) ||
                    type == typeof(Patches.CharacterLoadWarmupPatch) ||
                    type == typeof(Patches.ShivStrikePatch) ||
                    type == typeof(Patches.ShivFlightPatch) ||
                    type == typeof(Patches.PoisonFlashPatch) ||
                    type == typeof(Patches.PassiveDoseScope) ||
                    type == typeof(Patches.PassiveDosePatch)) continue;
                _harmony.CreateClassProcessor(type).Patch();
            }
            try
            {
                _harmony.CreateClassProcessor(typeof(Patches.CardTrailPatch)).Patch();
            }
            catch (Exception ex)
            {
                GD.PushWarning($"[{ModId}] Card trail compatibility fallback: {ex}");
            }

            // A third-party hook or a renamed method may disable one extra effect.
            foreach (var extra in new[] {
                typeof(Patches.DreamForeground), typeof(Patches.PulseForeground),
                typeof(Patches.StrangleCue),
                typeof(Patches.ShivStrikePatch), typeof(Patches.ShivFlightPatch),
                typeof(Patches.FlaskWarmupPatch),
                typeof(Patches.CharacterLoadWarmupPatch),
                typeof(Patches.PoisonFlashPatch), typeof(Patches.PassiveDoseScope),
                typeof(Patches.PassiveDosePatch)
            })
            {
                try { _harmony.CreateClassProcessor(extra).Patch(); }
                catch (Exception ex) { GD.PushWarning($"[{ModId}] {extra.Name} compatibility fallback: {ex}"); }
            }

            // Immediately apply localization to active table in case LocManager initialized prior to ModEntry
            Patches.LocalizationPatch.RefreshActiveTable();

            GD.Print($"[{ModId}] Initialized cleanly (v1.0.9, affects_gameplay=false).");
        }
        catch (Exception ex)
        {
            GD.PushError($"[{ModId}] Initialization failed: {ex}");
        }
    }
}
