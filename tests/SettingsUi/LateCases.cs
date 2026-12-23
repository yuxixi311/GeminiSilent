using System.Reflection;
using System.Runtime.CompilerServices;
using System.Runtime.Loader;
using GeminiSilent;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Modding;

static class LateCases
{
    internal static int Run()
    {
        int checks = 0;
        void Check(bool ok, string label) { if (!ok) throw new Exception(label); checks++; }
        static bool IsOptional(Assembly a) => a.GetName().Name == "BaseLib";
        Check(!AppDomain.CurrentDomain.GetAssemblies().Any(IsOptional), "runtime really starts without BaseLib loaded");
        using var fixture = new LegacyFixture();
        ModEntry.Initialize();
        var patchCount = Harmony.Patched.Count;
        Check(patchCount > 0 && GeminiSilentConfig.CutInTriggerChance == 100 && GeminiSilentConfig.ReplaceTeammateSilent, "default visuals first");
        Check(ModManager.Subscribers == 1 && GD.Warnings.Count == 1, "one pending host notification");
        // Actual CLR load event off the initializing thread; must not register yet.
        var library = Task.Run(() => AssemblyLoadContext.Default.LoadFromAssemblyPath(
            Path.Combine(AppContext.BaseDirectory, "BaseLib.dll"))).GetAwaiter().GetResult();
        Check(IsOptional(library) && !HasRegistered() && Callable.Queued == 0, "AssemblyLoad is not host readiness");
        ModManager.Notify(ModManager.Entry("BaseLib", ModLoadState.Failed, library));
        ModManager.Notify(ModManager.Entry("BaseLib", ModLoadState.Disabled, library));
        ModManager.Notify(ModManager.Entry("BaseLib", ModLoadState.None, library));
        ModManager.Notify(ModManager.Entry("Other", ModLoadState.Loaded, library));
        ModManager.Notify(ModManager.Entry("BaseLib", ModLoadState.Loaded, typeof(ModEntry).Assembly));
        Check(!HasRegistered() && Callable.Queued == 0, "failed/disabled/unready/foreign host notifications ignored");
        var ready = ModManager.Entry("BaseLib", ModLoadState.Loaded, library);
        // Race independent off-thread notifications and a subsequent on-thread one.
        Task.Run(() => Parallel.For(0, 32, _ => ModManager.Notify(ready))).GetAwaiter().GetResult();
        ModManager.Notify(ready);
        Check(!HasRegistered() && Callable.Queued == 1, "only one main-thread dispatch claimed");
        Callable.Pump();
        Check(HasRegistered() && UsesLegacyFile(fixture.ExpectedPath), "registered once and read exact prior path");
        Check(GeminiSilentConfig.CutInTriggerChance == 35 && !GeminiSilentConfig.ReplaceTeammateSilent, "existing player values restored");
        Check(GeminiSilent.Patches.CardFramePatch.Calls == 1 && ModManager.Subscribers == 0, "one refresh and detached host notification");
        ModManager.Notify(ready);
        ModEntry.Initialize();
        Callable.Pump();
        Check(HasRegistered() && Harmony.Patched.Count == patchCount && GeminiSilent.Patches.CardFramePatch.Calls == 1
            && GD.Warnings.Count == 1 && GD.Errors.Count == 0, "no repeated subscription, warning, visual setup, or error");
        Console.WriteLine($"  B: late BaseLib passed={checks}/{checks}; CLR load, host readiness, duplicate signals + main-thread apply");
        return 0;
    }

    [MethodImpl(MethodImplOptions.NoInlining)]
    static bool HasRegistered() => BaseLib.Config.ModConfigRegistry.Count == 1;
    [MethodImpl(MethodImplOptions.NoInlining)]
    static bool UsesLegacyFile(string expected) => BaseLib.Config.ModConfigRegistry.Registration is {} reg
        && reg.Id == ModEntry.ModId && reg.Config.FileRead == expected && reg.Config.LoadCount == 1;
}
