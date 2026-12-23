using System;
using System.Reflection;
using System.Threading;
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
    private static int _initialized;
    private static int _initializerThread;
    private static int _assemblySeen;
    // 0 = waiting, 1 = claimed/queued, 2 = registered, 3 = terminal optional-UI failure.
    private static int _settingsState;

    private static bool IsBaseLib(Assembly assembly) =>
        string.Equals(assembly.GetName().Name, "BaseLib", StringComparison.OrdinalIgnoreCase);

    private static void AssemblySeen(object? sender, AssemblyLoadEventArgs args)
    {
        // The CLR may call this under the loader lock, before the game invokes BaseLib's
        // initializer (and possibly off the game thread). Do not touch Godot or the registry.
        if (IsBaseLib(args.LoadedAssembly)) Volatile.Write(ref _assemblySeen, 1);
    }

    private static void ObserveLoadedMod(Mod mod)
    {
        if (mod.state != ModLoadState.Loaded ||
            !string.Equals(mod.manifest?.id, "BaseLib", StringComparison.OrdinalIgnoreCase) ||
            Volatile.Read(ref _assemblySeen) == 0 || mod.assemblies?.Any(IsBaseLib) != true) return;

        if (Interlocked.CompareExchange(ref _settingsState, 1, 0) != 0) return;
        if (System.Environment.CurrentManagedThreadId == _initializerThread)
            RegisterReadySettings();
        else
            Callable.From(RegisterReadySettings).CallDeferred();
    }

    private static void RegisterReadySettings()
    {
        try
        {
            // The only call site that can resolve the optional assembly.
            BaseLibConfigBridge.Register(RefreshLiveModules);
            Volatile.Write(ref _settingsState, 2);
        }
        catch (Exception ex)
        {
            // Registration may already have inserted the panel before a later step failed.
            // Do not retry a partial registration or interrupt any visual patch.
            Volatile.Write(ref _settingsState, 3);
            GD.PushWarning($"[{ModId}] Optional settings initialization failed: {ex.GetBaseException().Message}");
        }
        finally
        {
            AppDomain.CurrentDomain.AssemblyLoad -= AssemblySeen;
            ModManager.OnModDetected -= ObserveLoadedMod;
        }
    }

    private static void StartOptionalSettings()
    {
        _initializerThread = System.Environment.CurrentManagedThreadId;
        // Subscribe before snapshotting so an assembly or host completion cannot slip
        // between checking and listening. Detection is also delivered for failed/disabled mods.
        AppDomain.CurrentDomain.AssemblyLoad += AssemblySeen;
        ModManager.OnModDetected += ObserveLoadedMod;
        if (Array.Exists(AppDomain.CurrentDomain.GetAssemblies(), IsBaseLib))
            Volatile.Write(ref _assemblySeen, 1);
        foreach (var mod in ModManager.Mods)
            ObserveLoadedMod(mod);
        if (Volatile.Read(ref _settingsState) == 0)
            GD.PushWarning("[GeminiSilent] BaseLib not loaded; running with default visual config (settings UI disabled).");
    }

    private static void RefreshLiveModules()
    {
        Patches.CardFramePatch.RefreshShaderParameters();
        Patches.CreatureVisualsPatch.RefreshQualityTier();
        Patches.CreatureVisualsPatch.RefreshCinemaOptions();
        Patches.CharacterUiPatch.RefreshActivePortraits();
        Patches.RelicIconPatch.RefreshRelicIconCache();
        Patches.EnergyOrbPatch.RefreshActiveCounters();
        Patches.LocalizationPatch.RefreshActiveTable();
    }

    public static void Initialize()
    {
        if (Interlocked.Exchange(ref _initialized, 1) != 0) return;
        try
        {
            StartOptionalSettings();

            _harmony = new Harmony("com.yuxixi311.geminisilent");
            // These patches decorate cards in flight. A conflicting cosmetic
            // hook must not stop character, UI and scene patches from loading.
            foreach (var type in Assembly.GetExecutingAssembly().GetTypes())
            {
                if (type.Namespace != typeof(Patches.LocalizationPatch).Namespace) continue;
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
