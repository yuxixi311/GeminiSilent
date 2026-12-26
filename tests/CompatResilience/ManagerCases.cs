using System.Reflection;
using System.Reflection.Emit;
using GeminiSilent;
using GeminiSilent.Patches;
using Godot;
using MegaCrit.Sts2.Core.Modding;

// Minimal protocol surfaces from Gurio e77cfec and Sts2SkinManager 25b1a62.
// No game or third-party binary is needed for these lifecycle/negative tests.
public static class ManagerCases
{
    public static object? Catalog { get; set; }
    private static string _display = "__base__";
    private static bool _hasGroup;
    public static string GetDisplayedSelection(string group) => group == "silent" ? _display : "__base__";
    public static bool? IsCharacterBehaviorSelected(Assembly assembly, object character, object player) =>
        assembly == typeof(ModEntry).Assembly && player is "local-copy";
    public static IReadOnlyList<Mod> SkinProvidersBeforeSelf { get; set; } = [];
    public static IReadOnlyList<Mod> SkinProvidersInLoadOrder { get; set; } = [];
    private static int _refreshes;
    private static Assembly? _active;
    public static string GetSelectedRuntimeProvider(string group) => GetDisplayedSelection(group);
    public static Assembly? GetActiveProviderAssembly(string id) => id == ModEntry.ModId ? _active : null;
    public static bool IsProviderAssemblyFor(string id, Assembly assembly) =>
        id == ModEntry.ModId && assembly == typeof(ModEntry).Assembly;
    public static void RefreshSessionRuntimeProviders()
    {
        _refreshes++;
        _active = typeof(ModEntry).Assembly;
    }

    private static Mod Provider(string id) => new() { manifest = new Manifest { id = id } };
    public static object[] GetRawCharacterSkinOptions(string group) =>
        _hasGroup && group == "silent" ? [new object()] : [];
    public static bool IsDirectCharacterRuntimeProviderSelected(string provider, string character) =>
        character == "silent" && provider == "GeminiSilent" && _display == provider;

    private static ModuleBuilder AssemblyFor(string name) =>
        AssemblyBuilder.DefineDynamicAssembly(new AssemblyName(name), AssemblyBuilderAccess.Run).DefineDynamicModule("test");

    private static void LoadGurio()
    {
        var module = AssemblyFor("Gurio.SkinChanger");
        var loader = module.DefineType("STS2SkinChanger.Core.ManagedSkinModLoader", TypeAttributes.Public);
        foreach (var key in new[] { nameof(SkinProvidersBeforeSelf), nameof(SkinProvidersInLoadOrder) })
        {
            var getter = typeof(ManagerCases).GetProperty(key)!.GetMethod!;
            var method = loader.DefineMethod(getter.Name, MethodAttributes.Static | MethodAttributes.Public,
                getter.ReturnType, []);
            var il = method.GetILGenerator();
            il.Emit(OpCodes.Call, getter);
            il.Emit(OpCodes.Ret);
            loader.DefineProperty(key, PropertyAttributes.None, getter.ReturnType, null).SetGetMethod(method);
        }
        foreach (var key in new[] { nameof(GetActiveProviderAssembly), nameof(IsProviderAssemblyFor) })
            Forward(loader, key);
        loader.CreateType();
        var type = module.DefineType("STS2SkinChanger.Core.SkinService", TypeAttributes.Public);
        foreach (var name in new[] { "get_Catalog", nameof(GetRawCharacterSkinOptions), nameof(IsDirectCharacterRuntimeProviderSelected),
            nameof(GetDisplayedSelection), nameof(IsCharacterBehaviorSelected), nameof(RefreshSessionRuntimeProviders),
            nameof(GetSelectedRuntimeProvider) })
            Forward(type, name);
        type.CreateType();

        static void Forward(TypeBuilder type, string name)
        {
            var method = typeof(ManagerCases).GetMethod(name)!;
            var forward = type.DefineMethod(name, MethodAttributes.Static | MethodAttributes.Public, method.ReturnType,
                method.GetParameters().Select(p => p.ParameterType).ToArray());
            var il = forward.GetILGenerator();
            for (int i = 0; i < method.GetParameters().Length; ++i) il.Emit(OpCodes.Ldarg, (short)i);
            il.Emit(OpCodes.Call, method);
            il.Emit(OpCodes.Ret);
            if (name == "get_Catalog") type.DefineProperty("Catalog", PropertyAttributes.None, typeof(object), null)
                .SetGetMethod(forward);
        }
    }

    internal static void Run(Node node, Action<bool, string> expect)
    {
        var tree = Engine.Tree;
        int updates = 0;
        void Update(bool allowed)
        {
            ++updates;
            GeminiSilentConfig.ManagerAllowsSkin = allowed;
            GeminiSilentConfig.ManagerAllowsCardArt = !SkinCompatGuard.VanillaCards;
        }
        expect(SkinCompatGuard.StartObserving(Update), "no installed manager");
        expect(tree.Observers == 1 && !SkinCompatGuard.ShouldYield(node), "observer on game thread");
        var impostor = AssemblyFor("SkinChanger").DefineType("Fake.PublicManager", TypeAttributes.Public);
        impostor.DefineField("ActiveSilentSkinId", typeof(string), FieldAttributes.Public | FieldAttributes.Static);
        impostor.CreateType()!.GetField("ActiveSilentSkinId")!.SetValue(null, "other");
        tree.Step();
        expect(updates == 0 && !SkinCompatGuard.ShouldYield(node), "similarly named assembly ignored");

        LoadGurio();
        tree.Step();
        expect(!SkinCompatGuard.ShouldYield(node), "no decision before catalog is ready");
        Catalog = new object();
        tree.Step();
        expect(!SkinCompatGuard.ShouldYield(node), "empty catalog is not a choice");
        SkinProvidersInLoadOrder = [ Provider("GeminiSilentCards") ];
        Catalog = new object();
        tree.Step();
        expect(!GeminiSilentConfig.PresentationEnabled, "isolated companion cannot leave an unowned split skin");
        SkinProvidersInLoadOrder = [ Provider("GeminiSilent") ];
        _hasGroup = true;
        Catalog = new object();
        tree.Step();
        expect(SkinCompatGuard.ShouldYield(node) && !GeminiSilentConfig.PresentationEnabled, "explicit stock means yield");
        expect(!SkinCompatGuard.ReconcileSelectedSession(), "never activate on stock");
        expect(SkinCompatGuard.AllowsTeammate("silent", "local-copy"), "owner-specific remote body allowed over local stock");
        expect(!SkinCompatGuard.AllowsTeammate("silent", "foreign"), "do not force foreign peer into local choice");
        int previous = updates;
        tree.Step();
        expect(updates == previous, "stable selection does not refresh");
        _display = "GeminiSilent";
        tree.Step();
        expect(!SkinCompatGuard.ShouldYield(node) && GeminiSilentConfig.PresentationEnabled, "activate by actual provider");
        expect(SkinCompatGuard.ReconcileSelectedSession() && _refreshes == 1, "restore dropped selected session via manager");
        expect(!SkinCompatGuard.ReconcileSelectedSession() && _refreshes == 1, "no repeated runtime refresh");
        expect(!SkinCompatGuard.AllowsTeammate("silent", "stock"), "remote vanilla wins over local selection");
        expect(SkinCompatGuard.AllowsTeammate("silent", "local-copy"), "explicit provider still allowed");
        SkinProvidersBeforeSelf = [ Provider("GeminiSilent") ];
        Catalog = new object();
        tree.Step();
        expect(!GeminiSilentConfig.PresentationEnabled, "misordered manager cannot expose a partial skin");
        SkinProvidersBeforeSelf = [ Provider("BaseLib") ];
        Catalog = new object();
        tree.Step();
        expect(GeminiSilentConfig.PresentationEnabled, "other earlier providers do not suppress us");
        const string ns = "res://sts2_skin_runtime/session/012/";
        const string rig = "animations/characters/silent/silent_skel_data.tres";
        node.Rig!.ResourcePath = ns + rig;
        expect(!SkinCompatGuard.ShouldYield(node), "selected manager's isolated stock skeleton");
        foreach (var bad in new[] { ns + "private/" + rig, ns + rig + ".bak", ns + "../" + rig,
            "res://sts2_skin_runtime/session/mod/" + rig, "res://some_other_skin/" + rig })
        {
            node.Rig.ResourcePath = bad;
            expect(SkinCompatGuard.ShouldYield(node), "never claim " + bad);
        }
        node.Rig.ResourcePath = ns + "animations/merchant/silent/silent_merchant_skel_data.tres";
        expect(!SkinCompatGuard.ShouldYield(node, true) && SkinCompatGuard.ShouldYield(node), "merchant alias scoped to shop");
        _display = "another";
        tree.Step();
        expect(SkinCompatGuard.ShouldYield(node, true) && !GeminiSilentConfig.PresentationEnabled, "external selected at shop");
        expect(GeminiSilentConfig.EnableMod, "temporary yield never writes preferences");
        node.Rig.ResourcePath = ns + rig;
        expect(!SkinCompatGuard.IsManagedStockPath(node.Rig.ResourcePath, "res://" + rig), "external path not ours");
        _display = "GeminiSilent";
        GeminiSilentConfig.EnableMod = false;
        tree.Step();
        expect(!GeminiSilentConfig.PresentationEnabled, "explicit user disable wins on return");
        GeminiSilentConfig.EnableMod = true;
        node.Rig.ResourcePath = "";

        var module = AssemblyFor("Sts2SkinManager");
        const BindingFlags fields = BindingFlags.NonPublic | BindingFlags.Static;
        var b = module.DefineType("Sts2SkinManager.Runtime.SkinSelectorOverlay", TypeAttributes.Public);
        var active = new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase) { ["defect"] = "Other" };
        var pending = new Dictionary<string,string> { ["silent"] = "Other" };
        var vanilla = new HashSet<string>();
        var cards = new HashSet<string>();
        const FieldAttributes member = FieldAttributes.Static | FieldAttributes.Private;
        b.DefineField("_bootSnapshotActive", active.GetType(), member);
        b.DefineField("_bootSnapshotVanillaBody", vanilla.GetType(), member);
        b.DefineField("_pendingActiveByCharacter", pending.GetType(), member);
        var overlay = b.CreateType()!;
        overlay.GetField("_bootSnapshotActive", fields)!.SetValue(null, active);
        overlay.GetField("_bootSnapshotVanillaBody", fields)!.SetValue(null, vanilla);
        overlay.GetField("_pendingActiveByCharacter", fields)!.SetValue(null, pending);
        var c = module.DefineType("Sts2SkinManager.Patches.CardVanillaPortraitPatch", TypeAttributes.Public);
        c.DefineField("_vanillaPools", cards.GetType(), member);
        c.CreateType()!.GetField("_vanillaPools", fields)!.SetValue(null, cards);
        tree.Step();
        expect(GeminiSilentConfig.PresentationEnabled, "other character and pending choices ignored");
        active["SILENT"] = "default";
        tree.Step();
        expect(!GeminiSilentConfig.PresentationEnabled, "kept DLL with default chosen yields");
        active["silent"] = "Other";
        tree.Step();
        expect(SkinCompatGuard.ShouldYield(node), "kept DLL with other skin yields");
        active["silent"] = "GeminiSilent";
        tree.Step();
        expect(GeminiSilentConfig.PresentationEnabled, "actual boot selection resumes");
        vanilla.Add("GeminiSilent");
        tree.Step();
        expect(!GeminiSilentConfig.PresentationEnabled, "body reverted explicitly");
        vanilla.Clear();
        cards.Add("silent");
        tree.Step();
        expect(GeminiSilentConfig.PresentationEnabled && !GeminiSilentConfig.CardArtEnabled, "separate stock card request");
        cards.Clear();
        tree.Step();
        expect(GeminiSilentConfig.CardArtEnabled, "stock-card request cleared");
        SkinCompatGuard.StopObserving();
        expect(tree.Observers == 0 && SkinCompatGuard.StartObserving(Update), "stop and reconnect");
        expect(SkinCompatGuard.StartObserving(Update) && tree.Observers == 1, "no duplicate subscription");
        SkinCompatGuard.StopObserving();
    }
}
