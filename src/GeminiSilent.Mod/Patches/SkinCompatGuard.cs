using System.Reflection;
using Godot;
using MegaCrit.Sts2.Core.Modding;

namespace GeminiSilent.Patches;

/// <summary>
/// A manager owns the choice, the player still owns EnableMod. No foreign setters, file
/// edits or Harmony patches on a manager. Only query an already loaded protocol.
/// </summary>
internal static class SkinCompatGuard
{
    // This literal is part of Gurio's DirectCharacterRuntimeTargetScanner contract.
    // Combined with our actual visual Harmony targets it registers exactly one character.
    internal const string TargetCharacterId = "silent";
    private const string Gurio = "Gurio.SkinChanger";
    private const string Ing = "Sts2SkinManager";
    private const BindingFlags Static = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static;
    private const string CombatRig = "animations/characters/silent/silent_skel_data.tres";
    private const string MerchantRig = "animations/merchant/silent/silent_merchant_skel_data.tres";
    private static int _dirty = 1;
    private static SceneTree? _tree;
    private static Action<bool>? _refresh;
    private static Func<bool?>? _gurio, _ing;
    private static bool _yield, _managedCharacter, _hasManagedGroup;
    private static MethodInvoker? _perPlayer;
    private static Func<string, Assembly?>? _activeAssembly;
    private static Func<string, string?>? _runtimeProvider;
    private static Func<string, Assembly, bool>? _registered;
    private static Action? _refreshSession;
    private static long _retryAfter;
    private static bool _warnedScope, _allowScope;
    internal static bool UsesManagedScenes => _gurio != null;
    internal static bool VanillaCards { get; private set; }
    private static bool Same(string? id) => string.Equals(id, ModEntry.ModId, StringComparison.OrdinalIgnoreCase);

    internal static bool IsForeignResource(string? path) => !string.IsNullOrWhiteSpace(path)
        && !path.StartsWith("res://animations/characters/silent/", StringComparison.OrdinalIgnoreCase)
        && !path.StartsWith("res://gemini_silent/", StringComparison.OrdinalIgnoreCase);

    // Gurio puts an isolated copy of the vanilla skeleton in a per-session resource
    // namespace. Never recognise another character, another file or a mere prefix match.
    internal static bool IsManagedStockPath(string? path, string canonicalPath) =>
        MatchesStock(path, canonicalPath, false);

    // remoteOwner is passed only after AllowsTeammate has resolved this particular player.
    internal static bool MatchesStock(string? path, string canonicalPath, bool remoteOwner)
    {
        const string prefix = "res://sts2_skin_runtime/";
        if (path == canonicalPath) return true;
        if (!(_managedCharacter || (remoteOwner && _allowScope)) || path == null || !path.StartsWith(prefix, StringComparison.Ordinal)
            || !canonicalPath.StartsWith("res://", StringComparison.Ordinal)) return false;
        ReadOnlySpan<char> value = path.AsSpan(prefix.Length);
        int split = value.IndexOf('/');
        if (split <= 0 || value[..split].Contains('.')) return false;
        value = value[(split + 1)..];
        int slot = value.IndexOf('/');
        return slot > 0 && !value[..slot].ContainsAnyExceptInRange('0', '9')
            && value[(slot + 1)..].SequenceEqual(canonicalPath.AsSpan("res://".Length));
    }

    public static bool ShouldYield(Node spineNode, bool inShop = false, bool remoteOwner = false)
    {
        try
        {
            if ((_yield && !(remoteOwner && _allowScope)) || !GodotObject.IsInstanceValid(spineNode)) return true;
            using var current = spineNode.Get("skeleton_data_res");
            if (current.AsGodotObject() is not Resource resource) return false;
            string path = resource.ResourcePath;
            return IsForeignResource(path) && !MatchesStock(path, inShop ? "res://" + MerchantRig : "res://" + CombatRig, remoteOwner);
        }
        catch { return true; }
    }

    internal static bool HasExplicitForeignSelection() => _yield;

    // A remote Silent can have a different visual owner. Ask the manager inside its
    // own player scope on binding a seat/rig, never cache one player's choice for another.
    internal static bool AllowsTeammate(object character, object player)
    {
        if (!_allowScope || _perPlayer == null) return !_yield;
        try { return (bool?)_perPlayer.Invoke(null, typeof(ModEntry).Assembly, character, player) ?? !_yield; }
        catch (Exception ex)
        {
            if (!_warnedScope) GD.PushWarning($"[GeminiSilent] Remote appearance left to manager: {ex.Message}");
            _warnedScope = true;
            return false;
        }
    }

    // A remote player's selection can briefly be the active scope while Gurio builds
    // that player's scene. Ask the manager to reconcile its own provider set *after*
    // the scope has ended, only if we still own the local selection but have lost
    // the runtime. Never choose a skin, patch a manager, or reinstate hooks ourselves.
    internal static bool ReconcileSelectedSession()
    {
        if (!GeminiSilentConfig.PresentationEnabled || !_managedCharacter || _yield ||
            _activeAssembly == null || _refreshSession == null || _registered == null ||
            _runtimeProvider == null || System.Environment.TickCount64 < _retryAfter) return false;
        try
        {
            if (_activeAssembly(ModEntry.ModId) != null || !Same(_runtimeProvider(TargetCharacterId)) ||
                !_registered(ModEntry.ModId, typeof(ModEntry).Assembly)) return false;
            _retryAfter = System.Environment.TickCount64 + 1500;
            _refreshSession();
            if (_activeAssembly(ModEntry.ModId) != typeof(ModEntry).Assembly) return false;
            GD.Print("[GeminiSilent] Manager restored the selected Silent session after a scoped refresh.");
            return true;
        }
        catch (Exception ex)
        {
            _refreshSession = null;
            GD.PushWarning($"[GeminiSilent] Optional provider refresh unavailable: {ex.Message}");
            return false;
        }
    }

    internal static bool StartObserving(Action<bool> refresh)
    {
        StopObserving();
        _refresh = refresh;
        AppDomain.CurrentDomain.AssemblyLoad += OnAssemblyLoad;
        if (Engine.GetMainLoop() is SceneTree tree)
        {
            _tree = tree;
            tree.ProcessFrame += CheckSelection;
        }
        ReadSelection();
        return !_yield;
    }

    private static void OnAssemblyLoad(object? sender, AssemblyLoadEventArgs args)
    {
        // Can run under the assembly loader lock. Bind on the next Godot main-thread tick.
        if (args.LoadedAssembly.GetName().Name is Gurio or Ing) Interlocked.Exchange(ref _dirty, 1);
    }

    internal static void StopObserving()
    {
        AppDomain.CurrentDomain.AssemblyLoad -= OnAssemblyLoad;
        if (_tree != null) _tree.ProcessFrame -= CheckSelection;
        _tree = null;
        _refresh = null;
        _gurio = _ing = null;
        _perPlayer = null;
        _activeAssembly = null;
        _runtimeProvider = null;
        _registered = null;
        _refreshSession = null;
        _retryAfter = 0;
        _warnedScope = _allowScope = false;
        _yield = _managedCharacter = _hasManagedGroup = VanillaCards = false;
        Interlocked.Exchange(ref _dirty, 1);
    }

    // The manager removes Harmony callbacks on deselection. This observer deliberately
    // belongs to the SceneTree, so already-visible nodes can still be returned to stock.
    private static void CheckSelection()
    {
        if (_gurio == null && _ing == null && Volatile.Read(ref _dirty) == 0) return;
        bool previous = _yield;
        bool managed = _managedCharacter, cardOverride = VanillaCards, known = UsesManagedScenes;
        ReadSelection();
        if (previous != _yield || managed != _managedCharacter || cardOverride != VanillaCards || known != UsesManagedScenes)
            _refresh?.Invoke(!_yield);
    }

    private static void ReadSelection()
    {
        if (Interlocked.Exchange(ref _dirty, 0) != 0)
        {
            foreach (var assembly in AppDomain.CurrentDomain.GetAssemblies())
            {
                try
                {
                    switch (assembly.GetName().Name)
                    {
                        case Gurio: _gurio ??= BindGurio(assembly); break;
                        case Ing: _ing ??= BindIng(assembly); break;
                    }
                }
                catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Optional skin adapter unavailable: {ex.Message}"); }
            }
        }
        var gurio = Read(ref _gurio);
        var ing = Read(ref _ing);
        _allowScope = _gurio != null && ing != false && _hasManagedGroup;
        _managedCharacter = gurio == true;
        _yield = gurio == false || ing == false;
    }

    private static bool? Read(ref Func<bool?>? reader)
    {
        try { return reader?.Invoke(); }
        catch (Exception ex)
        {
            reader = null;
            GD.PushWarning($"[GeminiSilent] Optional skin protocol unavailable: {ex.Message}");
            return null;
        }
    }

    private static Func<bool?>? BindGurio(Assembly assembly)
    {
        var service = assembly.GetType("STS2SkinChanger.Core.SkinService");
        var catalog = service?.GetProperty("Catalog", Static)?.GetMethod?.CreateDelegate<Func<object?>>();
        var owns = service?.GetMethod("IsDirectCharacterRuntimeProviderSelected", Static, [typeof(string), typeof(string)])
            ?.CreateDelegate<Func<string, string, bool>>();
        var options = service?.GetMethod("GetRawCharacterSkinOptions", Static, [typeof(string)])
            ?.CreateDelegate<Func<string, System.Collections.IEnumerable>>();
        if (catalog == null || owns == null || options == null) return null;
        var loader = assembly.GetType("STS2SkinChanger.Core.ManagedSkinModLoader");
        var earlier = loader?.GetProperty("SkinProvidersBeforeSelf", Static)?.GetMethod
            ?.CreateDelegate<Func<IReadOnlyList<Mod>>>();
        var providers = loader?.GetProperty("SkinProvidersInLoadOrder", Static)?.GetMethod
            ?.CreateDelegate<Func<IReadOnlyList<Mod>>>();
        var display = service?.GetMethod("GetDisplayedSelection", Static, [typeof(string)])
            ?.CreateDelegate<Func<string, string>>();
        var scoped = service?.GetMethod("IsCharacterBehaviorSelected", Static);
        if (scoped?.ReturnType == typeof(bool?) && scoped.GetParameters() is [{ ParameterType: var first }, _, _]
            && first == typeof(Assembly)) _perPlayer = MethodInvoker.Create(scoped);
        _activeAssembly = loader?.GetMethod("GetActiveProviderAssembly", Static, [typeof(string)])
            ?.CreateDelegate<Func<string, Assembly?>>();
        _registered = loader?.GetMethod("IsProviderAssemblyFor", Static, [typeof(string), typeof(Assembly)])
            ?.CreateDelegate<Func<string, Assembly, bool>>();
        _runtimeProvider = service?.GetMethod("GetSelectedRuntimeProvider", Static, [typeof(string)])
            ?.CreateDelegate<Func<string, string?>>();
        _refreshSession = service?.GetMethod("RefreshSessionRuntimeProviders", Static, Type.EmptyTypes)
            ?.CreateDelegate<Action>();
        object? last = null;
        string? lastId = null;
        bool hasGroup = false, incompatible = false, selected = false;
        return () =>
        {
            var current = catalog();
            if (current == null) { last = null; _hasManagedGroup = false; return null; }
            if (!ReferenceEquals(last, current))
            {
                // With no Silent group, Gurio's default selection is also "__base__".
                // That is absence of a protocol decision, not an instruction to turn off.
                hasGroup = options(TargetCharacterId).Cast<object>().Any();
                // In reversed load order Gurio removes only some of the already-installed
                // hooks. In a legacy split install it may isolate just the companions.
                // In both cases a partial skin would misrepresent the dropdown choice.
                bool late = earlier?.Invoke().Any(m => Same(m.manifest?.id)) == true;
                var known = providers?.Invoke();
                bool split = known != null && !known.Any(m => Same(m.manifest?.id)) &&
                    known.Any(m => m.manifest?.id is "GeminiSilentCards" or "GeminiSilentIcons" or "GeminiSilentText");
                if (late || split)
                    GD.PushWarning(late
                        ? "[GeminiSilent] Move Gurio.SkinChanger before GeminiSilent and restart. Using game visuals for this session."
                        : "[GeminiSilent] Use the single-folder package with Gurio.SkinChanger and restart. Split providers left untouched.");
                incompatible = late || split;
                _hasManagedGroup = hasGroup && !incompatible;
                last = current;
                lastId = null;
            }
            if (incompatible) return false;
            if (!hasGroup) return null;
            var id = display?.Invoke(TargetCharacterId);
            if (id == null || id != lastId)
            {
                selected = owns(ModEntry.ModId, TargetCharacterId);
                lastId = id;
            }
            return selected;
        };
    }

    private static Func<bool?>? BindIng(Assembly assembly)
    {
        // 0.28 keeps unsaved edits and next-launch choices separate from running DLLs.
        // Respect the boot snapshot. A split install's reverse dependency can keep
        // our DLL loaded even when the dropdown says "default" or another provider.
        var overlay = assembly.GetType("Sts2SkinManager.Runtime.SkinSelectorOverlay");
        var choices = overlay?.GetField("_bootSnapshotActive", Static);
        var vanilla = overlay?.GetField("_bootSnapshotVanillaBody", Static);
        var stockArt = assembly.GetType("Sts2SkinManager.Patches.CardVanillaPortraitPatch")
            ?.GetField("_vanillaPools", Static);
        if (choices?.GetValue(null) is not IReadOnlyDictionary<string, string> active) return null;
        return () =>
        {
            VanillaCards = stockArt?.GetValue(null) is ISet<string> pools && pools.Contains(TargetCharacterId);
            if (!active.TryGetValue(TargetCharacterId, out var id) || string.IsNullOrWhiteSpace(id)) return null;
            return Same(id) && (vanilla?.GetValue(null) is not ISet<string> body || !body.Contains(ModEntry.ModId));
        };
    }
}
