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

    private static void Isolate(string label, Action run)
    {
        try { run(); }
        catch (Exception error)
        {
            var cause = error.GetBaseException();
            string message = cause.Message.Replace('\r', ' ').Replace('\n', ' ');
            GD.PushWarning($"[{ModId}] {label} skipped ({cause.GetType().Name}): {message}");
        }
    }

    internal static Type[] LoadableTypes(Func<Type[]> enumerate, Action<string> warn)
    {
        try { return enumerate(); }
        catch (ReflectionTypeLoadException error)
        {
            var available = error.Types.OfType<Type>().ToArray();
            warn($"[{ModId}] Partial type load: continuing with {available.Length}/{error.Types.Length} types.");
            return available;
        }
    }

    // Preserve the prior installation order of overlapping optional hooks without resolving
    // a single optional patch type in the initializer's JIT compilation.
    private static readonly string[] LatePatchOrder =
    [
        "CardTrailPatch", "DreamForeground", "PulseForeground", "StrangleCue", "ShivStrikePatch",
        "ShivFlightPatch", "FlaskWarmupPatch", "CharacterLoadWarmupPatch", "PoisonFlashPatch",
        "PassiveDoseScope", "PassiveDosePatch"
    ];

    internal static void InstallPatches(IEnumerable<Type> available, Action<Type> install)
    {
        // Harmony's class processor ignores helpers without a patch annotation. Checking
        // attributes before the boundary could itself fail when an attribute type moved.
        foreach (var type in available.Where(t => t.Namespace == "GeminiSilent.Patches")
                     .OrderBy(t => Array.IndexOf(LatePatchOrder, t.Name)))
            Isolate("patch " + type.FullName, () => install(type));
    }

    private static void RefreshLiveModules()
    {
        Isolate("card frame refresh", () => Patches.CardFramePatch.RefreshShaderParameters());
        Isolate("card hint refresh", () => Patches.CardClassHintPatch.RefreshActiveCards());
        Isolate("quality refresh", () => Patches.CreatureVisualsPatch.RefreshQualityTier());
        Isolate("cinema refresh", () => Patches.CreatureVisualsPatch.RefreshCinemaOptions());
        Isolate("portrait refresh", () => Patches.CharacterUiPatch.RefreshActivePortraits());
        Isolate("relic refresh", () => Patches.RelicIconPatch.RefreshRelicIconCache());
        Isolate("orb refresh", () => Patches.EnergyOrbPatch.RefreshActiveCounters());
        Isolate("localization refresh", () => Patches.LocalizationPatch.RefreshActiveTable());
        Isolate("scene refresh", () => Patches.SceneCharacterPatch.RefreshActiveScenes());
    }

    private static int _released;
    private static void HookExit()
    {
        if (Engine.GetMainLoop() is SceneTree tree)
            tree.Root.TreeExiting += ReleasePresentationCaches;
    }

    // Release only explicit GeminiSilent-owned cache roots, never dispose host-borrowed
    // textures/materials or scan third-party fields. TreeExiting is on Godot's main thread.
    private static void ForgetLegacyCache(Type owner, string field)
    {
        var member = owner.GetField(field, BindingFlags.Static | BindingFlags.NonPublic);
        if (member == null) return; // Optional patch absent in a host/build.
        if (member.GetValue(null) is System.Collections.IDictionary cache) cache.Clear();
        else if (!member.IsInitOnly) member.SetValue(null, null);
    }

    internal static void ReleasePresentationCaches()
    {
        if (Interlocked.Exchange(ref _released, 1) != 0) return;
        Isolate("card hint release", () => Patches.CardClassHintPatch.DisposeCachedResources());
        Isolate("card frame release", () => Patches.CardFramePatch.DisposeCachedResources());
        Isolate("combat resource release", () => Patches.CreatureVisualsPatch.DisposeCachedResources());
        Isolate("managed scene release", () => Patches.ManagedSceneObserver.Stop());
        Isolate("skin observer release", () => Patches.SkinCompatGuard.StopObserving());
        Isolate("trail shader release", () => ForgetLegacyCache(typeof(Patches.CardTrailPatch), "_trailShader"));
        Isolate("card portrait release", () => ForgetLegacyCache(typeof(Patches.CardPortraitPatch), "TextureCache"));
        Isolate("UI textures release", () => ForgetLegacyCache(typeof(Patches.CharacterUiPatch), "TextureCache"));
        Isolate("compressed UI textures release", () => ForgetLegacyCache(typeof(Patches.CharacterUiPatch), "CompressedCache"));
        Isolate("settings observers release", () =>
        {
            AppDomain.CurrentDomain.AssemblyLoad -= AssemblySeen;
            ModManager.OnModDetected -= ObserveLoadedMod;
        });
    }

    public static void Initialize()
    {
        if (Interlocked.Exchange(ref _initialized, 1) != 0) return;
        try
        {
            Isolate("companion packs", CompanionPacks.LoadMissing);
            Isolate("skin selection", () =>
            {
                GeminiSilentConfig.ManagerAllowsSkin = Patches.SkinCompatGuard.StartObserving(allowed =>
                {
                    GeminiSilentConfig.ManagerAllowsSkin = allowed;
                    GeminiSilentConfig.ManagerAllowsCardArt = !Patches.SkinCompatGuard.VanillaCards;
                    Patches.ManagedSceneObserver.Start();
                    RefreshLiveModules();
                });
                GeminiSilentConfig.ManagerAllowsCardArt = !Patches.SkinCompatGuard.VanillaCards;
                Patches.ManagedSceneObserver.Start();
            });
            Isolate("optional settings", StartOptionalSettings);
            Isolate("exit hook", HookExit);
            _harmony = new Harmony("com.yuxixi311.geminisilent");
            var available = LoadableTypes(Assembly.GetExecutingAssembly().GetTypes, message => GD.PushWarning(message));
            InstallPatches(available, t => _harmony.CreateClassProcessor(t).Patch());
            Isolate("startup localization", () => Patches.LocalizationPatch.RefreshActiveTable());
            GD.Print($"[{ModId}] Initialization finished (v1.1.0, affects_gameplay=false).");
        }
        catch (Exception ex)
        {
            GD.PushError($"[{ModId}] Initialization failed: {ex}");
        }
    }
}
