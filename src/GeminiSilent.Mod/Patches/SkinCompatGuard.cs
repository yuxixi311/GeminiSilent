using System.Collections;
using System.Reflection;
using Godot;

namespace GeminiSilent.Patches;

/// <summary>Read-only negotiation. A manager's mere presence never vetoes our skin.</summary>
internal static class SkinCompatGuard
{
    private static readonly string[] SingleSlots =
        ["ActiveSilentSkin", "SelectedSilentSkin", "CurrentSilentSkin", "ActiveSilentSkinId", "SelectedSilentSkinId", "CurrentSilentSkinId"];
    private static readonly string[] CharacterMaps = ["ActiveSkins", "SelectedSkins", "CurrentSkins"];
    private static readonly List<Func<string?>> Readers = new();
    private static int _dirty = 1;
    private static bool _watching;

    internal static bool IsForeignResource(string? path) => !string.IsNullOrWhiteSpace(path)
        && !path.StartsWith("res://animations/characters/silent/", StringComparison.OrdinalIgnoreCase)
        && !path.StartsWith("res://gemini_silent/", StringComparison.OrdinalIgnoreCase);

    internal static bool IsForeignSelection(string? value)
    {
        if (string.IsNullOrWhiteSpace(value)) return false;
        string id = value.Trim();
        if (id.StartsWith("res://", StringComparison.OrdinalIgnoreCase)) return IsForeignResource(id);
        return id.ToLowerInvariant() is not ("silent" or "default" or "original" or "vanilla" or "none" or
            "base" or "geminisilent" or "gemini_silent" or "hakimi" or "0");
    }

    public static bool ShouldYield(Node spineNode, bool inShop = false)
    {
        try
        {
            if (!GodotObject.IsInstanceValid(spineNode)) return true;
            using var current = spineNode.Get("skeleton_data_res");
            if (current.AsGodotObject() is Resource resource && IsForeignResource(resource.ResourcePath))
            {
                // The stock shop actor does not live in the combat rig folder.
                if (!inShop || resource.ResourcePath != "res://animations/merchant/silent/silent_merchant_skel_data.tres")
                    return true;
            }
            return HasExplicitForeignSelection();
        }
        catch { return true; } // A malformed/unreadable rig is not ours to take over.
    }

    private static bool IsManager(Assembly assembly)
    {
        string? name = assembly.GetName().Name;
        return name != null && (name.Equals("Sts2SkinManager", StringComparison.OrdinalIgnoreCase)
            || name.Equals("SkinChanger", StringComparison.OrdinalIgnoreCase)
            || name.Equals("Skin Changer", StringComparison.OrdinalIgnoreCase)
            || name.Equals("Skin_Changer", StringComparison.OrdinalIgnoreCase));
    }

    private static void OnAssemblyLoad(object? sender, AssemblyLoadEventArgs args)
    {
        // AssemblyLoad may run under the loader lock. No Godot calls, getters or type enumeration.
        Interlocked.Exchange(ref _dirty, 1);
    }
    internal static void StopObserving()
    {
        if (_watching) AppDomain.CurrentDomain.AssemblyLoad -= OnAssemblyLoad;
        _watching = false;
        Readers.Clear();
        Interlocked.Exchange(ref _dirty, 1);
    }

    // Called on Godot's main thread. Re-discover metadata on assembly changes; never cache
    // the selected skin or the manager singleton (either may change during a session).
    internal static bool HasExplicitForeignSelection()
    {
        if (!_watching) { AppDomain.CurrentDomain.AssemblyLoad += OnAssemblyLoad; _watching = true; }
        if (Interlocked.Exchange(ref _dirty, 0) != 0)
        {
            Readers.Clear();
            foreach (var asm in AppDomain.CurrentDomain.GetAssemblies())
            {
                if (!IsManager(asm)) continue;
                Type?[] types;
                try { types = asm.GetTypes(); }
                catch (ReflectionTypeLoadException ex) { types = ex.Types; }
                catch { continue; }
                foreach (var type in types)
                {
                    if (type == null) continue;
                    try { AddReaders(type); } catch { /* Optional API drift. The live rig still wins. */ }
                }
            }
        }
        foreach (var read in Readers)
        {
            try { if (IsForeignSelection(read())) return true; } catch { /* One unsupported provider is not a global veto. */ }
        }
        return false;
    }

    private static void AddReaders(Type type)
    {
        const BindingFlags pub = BindingFlags.Public | BindingFlags.DeclaredOnly;
        Func<object?>? singleton = null;
        MemberInfo? member = ValueMember(type, "Instance", pub | BindingFlags.Static);
        if (member != null && type.IsAssignableFrom(MemberType(member))) singleton = () => Read(member, null);
        foreach (var name in SingleSlots.Concat(CharacterMaps))
        {
            var slot = ValueMember(type, name, pub | BindingFlags.Static);
            bool isStatic = slot != null;
            slot ??= ValueMember(type, name, pub | BindingFlags.Instance);
            if (slot == null || (!isStatic && singleton == null)) continue;
            var isMap = CharacterMaps.Contains(name);
            var t = MemberType(slot);
            if (isMap ? !typeof(IDictionary).IsAssignableFrom(t) : t != typeof(string)) continue;
            Readers.Add(() =>
            {
                var owner = isStatic ? null : singleton?.Invoke();
                if (!isStatic && owner == null) return null;
                var value = Read(slot, owner);
                if (!isMap) return value as string;
                if (value is IDictionary map)
                    foreach (var key in new[] { "Silent", "SILENT", "silent", "CHARACTER.SILENT" })
                        if (map.Contains(key) && map[key] is string id) return id;
                return null;
            });
        }
    }
    private static MemberInfo? ValueMember(Type type, string name, BindingFlags flags)
    {
        var prop = type.GetProperty(name, flags);
        if (prop?.GetMethod?.IsPublic == true && prop.GetIndexParameters().Length == 0) return prop;
        return type.GetField(name, flags);
    }
    private static Type MemberType(MemberInfo m) => m is PropertyInfo p ? p.PropertyType : ((FieldInfo)m).FieldType;
    private static object? Read(MemberInfo m, object? owner) => m is PropertyInfo p ? p.GetValue(owner) : ((FieldInfo)m).GetValue(owner);
}
