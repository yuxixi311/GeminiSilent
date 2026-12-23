using System;
using System.Linq;
using System.Reflection;
using System.Reflection.Emit;
using System.Runtime.CompilerServices;
using System.Runtime.Serialization;
using BaseLib.Config;
using Godot;

namespace GeminiSilent;

// The game's own mod discovery calls Assembly.GetTypes before Initialize. A statically
// declared subclass of SimpleModConfig would break that discovery on a BaseLib-free install,
// even behind a no-inline registration method. Only construct the UI type after detection.
internal static class BaseLibConfigBridge
{
    [MethodImpl(MethodImplOptions.NoInlining)]
    internal static void Register(Action refresh)
    {
        var config = (SimpleModConfig)Activator.CreateInstance(BuildSettingsType())!;
        ModConfigRegistry.Register(ModEntry.ModId, config);
        try { config.Load(); }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Non-fatal config reload skipped: {ex.Message}"); }
        config.ConfigChanged += (_, _) => refresh();
        config.OnConfigReloaded += refresh;
        refresh(); // Apply already-loaded saved values, including when the host loaded BaseLib late.
    }

    private static Type BuildSettingsType()
    {
        var assembly = AssemblyBuilder.DefineDynamicAssembly(
            new AssemblyName("GeminiSilent.OptionalSettings"), AssemblyBuilderAccess.Run);
        var module = assembly.DefineDynamicModule("Settings");
        // BaseLib ModConfig derives mod_configs/GeminiSilent.cfg and GEMINISILENT- from
        // the first namespace segment, not the dynamic assembly name or later Register key.
        var type = module.DefineType(typeof(GeminiSilentConfig).FullName!,
            TypeAttributes.Public | TypeAttributes.Sealed, typeof(SimpleModConfig));
        type.SetCustomAttribute(new CustomAttributeBuilder(
            typeof(ConfigHoverTipsByDefaultAttribute).GetConstructor(Type.EmptyTypes)!, Array.Empty<object>()));
        type.DefineDefaultConstructor(MethodAttributes.Public);

        foreach (var source in typeof(GeminiSilentConfig).GetProperties(
                     BindingFlags.Static | BindingFlags.Public | BindingFlags.DeclaredOnly).OrderBy(p => p.MetadataToken))
        {
            if (source.IsDefined(typeof(IgnoreDataMemberAttribute))) continue;
            var prop = type.DefineProperty(source.Name, PropertyAttributes.None, source.PropertyType, Type.EmptyTypes);
            const MethodAttributes flags = MethodAttributes.Public | MethodAttributes.Static
                | MethodAttributes.SpecialName | MethodAttributes.HideBySig;
            var getter = type.DefineMethod("get_" + source.Name, flags, source.PropertyType, Type.EmptyTypes);
            var il = getter.GetILGenerator();
            il.Emit(OpCodes.Call, source.GetMethod!);
            il.Emit(OpCodes.Ret);
            prop.SetGetMethod(getter);
            var setter = type.DefineMethod("set_" + source.Name, flags, typeof(void), new[] { source.PropertyType });
            il = setter.GetILGenerator();
            il.Emit(OpCodes.Ldarg_0);
            il.Emit(OpCodes.Call, source.SetMethod!);
            il.Emit(OpCodes.Ret);
            prop.SetSetMethod(setter);

            var section = source.Name switch
            {
                nameof(GeminiSilentConfig.EnableMod) => "CoreModules",
                nameof(GeminiSilentConfig.EnableCardDirector) => "PerformanceAndPresentation",
                nameof(GeminiSilentConfig.ReplaceTeammateSilent) => "Multiplayer",
                _ => null
            };
            if (section != null)
                prop.SetCustomAttribute(new CustomAttributeBuilder(
                    typeof(ConfigSectionAttribute).GetConstructor(new[] { typeof(string) })!, new object[] { section }));
            (double min, double max, double step, string format)? slider = source.Name switch
            {
                nameof(GeminiSilentConfig.CutInTriggerChance) => (0, 100, 5, "{0:0}%"),
                nameof(GeminiSilentConfig.ShivKillChainThreshold) => (2, 8, 1, "{0:0}"),
                nameof(GeminiSilentConfig.PoisonLethalDamageThreshold) => (10, 120, 5, "{0:0}"),
                nameof(GeminiSilentConfig.CardFrameShimmerSpeed) => (0, 2, 0.1, "{0:0.0}x"),
                _ => null
            };
            if (slider is {} s)
                prop.SetCustomAttribute(new CustomAttributeBuilder(
                    typeof(ConfigSliderAttribute).GetConstructor(new[] { typeof(double), typeof(double), typeof(double) })!,
                    new object[] { s.min, s.max, s.step },
                    new[] { typeof(ConfigSliderAttribute).GetProperty(nameof(ConfigSliderAttribute.Format))! },
                    new object[] { s.format }));
        }
        return type.CreateType()!;
    }
}
