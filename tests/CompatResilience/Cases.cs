using System.Reflection;
using GeminiSilent;
using GeminiSilent.Patches;
using Godot;

if (args.Length == 3 && args[0] == "--host-audit")
    return HostAudit.Run(args[1], args[2]);

int passed = 0;
void Check(bool ok, string name) { if (!ok) throw new Exception(name); passed++; }

var n = new Node();
Check(!SkinCompatGuard.ShouldYield(n), "no manager + null rig");
n.Rig = new Resource { ResourcePath = "res://animations/characters/silent/silent.tres" };
Check(!SkinCompatGuard.ShouldYield(n), "vanilla Silent");
n.Rig.ResourcePath = "res://animations/merchant/silent/silent_merchant_skel_data.tres";
Check(!SkinCompatGuard.ShouldYield(n, inShop: true), "stock merchant rig in the shop");
Check(SkinCompatGuard.ShouldYield(n), "stock merchant is not a combat rig");
n.Rig.ResourcePath = "res://animations/merchant/silent/custom.tres";
Check(SkinCompatGuard.ShouldYield(n, inShop: true), "private shop skins remain untouched");
n.Rig.ResourcePath = "res://gemini_silent/skeleton/hakimi_skel_data.tres";
Check(!SkinCompatGuard.ShouldYield(n), "own rig");
n.Rig.ResourcePath = "res://gemini_silent_other/silent.tres";
Check(SkinCompatGuard.ShouldYield(n), "no prefix spoofing");
n.Rig.ResourcePath = "res://some_other_skin/silent.tres";
Check(SkinCompatGuard.ShouldYield(n), "already applied external rig");
Check(n.Rig.ResourcePath == "res://some_other_skin/silent.tres", "rig never overwritten by observer");
n.Rig.ResourcePath = "res://animations/characters/silent/base.tres";
ManagerCases.Run(n, Check);
Check(GD.Warnings.Count == 2 && GD.Warnings[0].Contains("single-folder") && GD.Warnings[1].Contains("before GeminiSilent"),
    "split layout and load order get distinct instructions");
GD.Warnings.Clear();

var types = new[] { typeof(CardFramePatch), typeof(CreatureVisualsPatch), typeof(CardTrailPatch) };
Check(ModEntry.LoadableTypes(() => types, _ => throw new Exception()).SequenceEqual(types), "complete enumeration");
string? warning = null;
var partial = ModEntry.LoadableTypes(() => throw new ReflectionTypeLoadException([types[0], null, types[2]], [new TypeLoadException()]), s => warning = s);
Check(partial.SequenceEqual(new[] { types[0], types[2] }) && warning!.Contains("2/3"), "salvage loadable types");
var ran = new List<Type>();
ModEntry.InstallPatches(types, t => { ran.Add(t); if (t == types[1]) throw new MissingMethodException("renamed\r\nprivate target"); });
Check(ran.SequenceEqual(types), "bad middle target cannot stop later hook");
Check(GD.Warnings.Count == 1 && GD.Warnings[0].Contains("CreatureVisualsPatch") && GD.Warnings[0].Contains("MissingMethodException") && !GD.Warnings[0].Any(c => c is '\r' or '\n'), "actionable one-line warning");
CompanionCases.Run(Check);
ModEntry.Initialize();
Engine.Tree.Root.Exit(); Engine.Tree.Root.Exit();
Check(Engine.Tree.Observers == 0, "real exit releases the skin observer");
Check(CardFramePatch.Releases == 1 && CardPortraitPatch.Count == 0, "real entry signal path releases exactly once");
Console.WriteLine($"CompatResilience passed={passed}/{passed}"); return 0;
