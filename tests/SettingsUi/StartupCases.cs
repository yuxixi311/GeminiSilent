using System.Diagnostics;
using System.Reflection;
using System.Runtime.InteropServices;
using GeminiSilent;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Localization;

static class StartupCases
{
    // This entry point must itself be JIT-compilable when the optional assembly is absent.
    static int Main(string[] args)
    {
        if (args.SequenceEqual(new[] { "--no-baselib" })) return CheckRealAbsence();
        if (args.SequenceEqual(new[] { "--late-baselib" })) return LateCases.Run();
        if (LegacyFixture.CheckManifests() != 0 || RunIsolated(false) != 0 || RunIsolated(true) != 0) return 1;
        return Cases.Run();
    }

    static int RunIsolated(bool late)
    {
        var root = Directory.CreateTempSubdirectory("GeminiSilent-settings-");
        try
        {
            var assembly = Assembly.GetExecutingAssembly().Location;
            foreach (var suffix in new[] { ".dll", ".deps.json", ".runtimeconfig.json" })
            {
                var src = Path.ChangeExtension(assembly, suffix);
                File.Copy(src, Path.Combine(root.FullName, Path.GetFileName(src)));
            }
            if (late) File.Copy(Path.Combine(AppContext.BaseDirectory, "BaseLib.dll"), Path.Combine(root.FullName, "BaseLib.dll"));
            var dotnet = Path.GetFullPath(Path.Combine(RuntimeEnvironment.GetRuntimeDirectory(),
                "..", "..", "..", OperatingSystem.IsWindows() ? "dotnet.exe" : "dotnet"));
            var cmd = new ProcessStartInfo(dotnet) { WorkingDirectory = root.FullName, UseShellExecute = false };
            cmd.ArgumentList.Add(Path.GetFileName(assembly));
            cmd.ArgumentList.Add(late ? "--late-baselib" : "--no-baselib");
            using var child = Process.Start(cmd) ?? throw new InvalidOperationException("Could not start isolation process.");
            child.WaitForExit();
            return child.ExitCode;
        }
        finally { root.Delete(recursive: true); }
    }

    static int CheckRealAbsence()
    {
        int count = 0;
        static bool Loaded() => AppDomain.CurrentDomain.GetAssemblies().Any(a => a.GetName().Name == "BaseLib");
        void Check(bool ok, string label)
        {
            if (!ok) throw new InvalidOperationException(label);
            count++;
        }
        Check(!Loaded() && !File.Exists(Path.Combine(AppContext.BaseDirectory, "BaseLib.dll")), "Requires absence on disk AND at runtime");
        var types = typeof(ModEntry).Assembly.GetTypes(); // The game enumerates before invoking ModInitializer.
        Check(types.Contains(typeof(ModEntry)), "host can discover entry point before startup");
        var manager = LocManager.Instance = new LocManager { Language = "eng", Settings = new LocTable() };
        ModEntry.Initialize();
        ModEntry.Initialize(); // No duplicate hooks or warnings.
        Check(!Loaded() && GD.Errors.Count == 0, "defaults must start without resolving BaseLib or logging an error");
        Check(GD.Warnings.SequenceEqual(new[] {"[GeminiSilent] BaseLib not loaded; running with default visual config (settings UI disabled)."}), "single missing-mod warning");
        var expected = types.Where(t => t.Namespace == typeof(GeminiSilent.Patches.LocalizationPatch).Namespace).ToHashSet();
        Check(expected.SetEquals(Harmony.Patched) && expected.Count == Harmony.Patched.Count, "every patch processor ran once");
        Check(manager.Settings.Data.ContainsKey("GEMINISILENT.mod_title"), "startup refreshed active localization");
        Check(GeminiSilentConfig.Instance != null && GeminiSilentConfig.EnableMod && GeminiSilentConfig.ReplaceTeammateSilent
            && !GeminiSilentConfig.LocalPlayerOnly && GeminiSilentConfig.EffectQuality == QualityPreset.High
            && GeminiSilentConfig.CutInTriggerChance == 100 && GeminiSilentConfig.ShivKillChainThreshold == 4
            && GeminiSilentConfig.PoisonLethalDamageThreshold == 40 && GeminiSilentConfig.CardFrameShimmerSpeed == 1.0, "runtime defaults independent of optional UI");
        var props = typeof(GeminiSilentConfig).GetProperties(BindingFlags.Public | BindingFlags.Static)
            .Where(p => p.Name != "LocalPlayerOnly" && p.Name != "Instance").ToArray();
        Check(props.Length == 18 && props.Where(p => p.PropertyType == typeof(bool)).All(p => p.GetValue(null) is true), "18 available settings and all visual switches on by default");
        Console.WriteLine($"  physical-no-BaseLib passed={count}/{count}; complete patch enumeration + localization");
        return 0;
    }
}
