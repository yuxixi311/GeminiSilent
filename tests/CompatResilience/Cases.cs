using System.Reflection;
using System.Reflection.Emit;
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
n.Rig.ResourcePath = "res://gemini_silent/skeleton/hakimi_skel_data.tres";
Check(!SkinCompatGuard.ShouldYield(n), "own rig");
n.Rig.ResourcePath = "res://gemini_silent_other/silent.tres";
Check(SkinCompatGuard.ShouldYield(n), "no prefix spoofing");
n.Rig.ResourcePath = "res://some_other_skin/silent.tres";
Check(SkinCompatGuard.ShouldYield(n), "already applied external rig");
Check(n.Rig.ResourcePath == "res://some_other_skin/silent.tres", "rig never overwritten by observer");
n.Rig.ResourcePath = "res://animations/characters/silent/base.tres";
var asm = AssemblyBuilder.DefineDynamicAssembly(new AssemblyName("Sts2SkinManager"), AssemblyBuilderAccess.Run);
var builder = asm.DefineDynamicModule("manager").DefineType("Tests.PublicManager", TypeAttributes.Public);
builder.DefineField("ActiveSilentSkinId", typeof(string), FieldAttributes.Public | FieldAttributes.Static);
builder.DefineField("SelectedSkins", typeof(Dictionary<string,string>), FieldAttributes.Public | FieldAttributes.Static);
var provider = builder.CreateType()!;
var slot = provider.GetField("ActiveSilentSkinId")!;
var map = provider.GetField("SelectedSkins")!;
Check(!SkinCompatGuard.ShouldYield(n), "installed manager alone cannot veto");
slot.SetValue(null, "external.moth");
Check(SkinCompatGuard.ShouldYield(n), "explicit external selection wins before rig population");
slot.SetValue(null, "GeminiSilent");
Check(!SkinCompatGuard.ShouldYield(n), "hot return to Hakimi");
slot.SetValue(null, "Vanilla");
Check(!SkinCompatGuard.ShouldYield(n), "hot return to original");
var choices = new Dictionary<string,string> { ["Defect"] = "other" };
map.SetValue(null, choices);
Check(!SkinCompatGuard.ShouldYield(n), "non-Silent choice ignored");
choices["SILENT"] = "other";
Check(SkinCompatGuard.ShouldYield(n), "external Silent map choice");
choices.Clear();
Check(!SkinCompatGuard.ShouldYield(n), "map change observed without reload");
n.Rig.ResourcePath = "res://another/s.tres";
Check(SkinCompatGuard.ShouldYield(n), "manager saying vanilla cannot overwrite foreign live rig");
n.Rig.ResourcePath = "";
Check(!SkinCompatGuard.ShouldYield(n), "unclaimed empty path");
SkinCompatGuard.StopObserving();

var types = new[] { typeof(CardFramePatch), typeof(CreatureVisualsPatch), typeof(CardTrailPatch) };
Check(ModEntry.LoadableTypes(() => types, _ => throw new Exception()).SequenceEqual(types), "complete enumeration");
string? warning = null;
var partial = ModEntry.LoadableTypes(() => throw new ReflectionTypeLoadException([types[0], null, types[2]], [new TypeLoadException()]), s => warning = s);
Check(partial.SequenceEqual(new[] { types[0], types[2] }) && warning!.Contains("2/3"), "salvage loadable types");
var ran = new List<Type>();
ModEntry.InstallPatches(types, t => { ran.Add(t); if (t == types[1]) throw new MissingMethodException("renamed\r\nprivate target"); });
Check(ran.SequenceEqual(types), "bad middle target cannot stop later hook");
Check(GD.Warnings.Count == 1 && GD.Warnings[0].Contains("CreatureVisualsPatch") && GD.Warnings[0].Contains("MissingMethodException") && !GD.Warnings[0].Any(c => c is '\r' or '\n'), "actionable one-line warning");
ModEntry.Initialize();
Engine.Tree.Root.Exit(); Engine.Tree.Root.Exit();
Check(CardFramePatch.Releases == 1 && CardPortraitPatch.Count == 0, "real entry signal path releases exactly once");
Console.WriteLine($"CompatResilience passed={passed}/{passed}"); return 0;
