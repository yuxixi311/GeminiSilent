using System.Reflection;
using System.Reflection.Emit;
using System.Reflection.Metadata;
using System.Reflection.Metadata.Ecma335;
using System.Reflection.PortableExecutable;
using System.Runtime.InteropServices;

internal static class HostAudit
{
    private const BindingFlags All = BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Instance | BindingFlags.Static;
    private const BindingFlags Declared = All | BindingFlags.DeclaredOnly;
    private static IEnumerable<string> Dlls(string dir) => Directory.GetFiles(dir, "*.dll");
    private static readonly HashSet<string> Patches = ["HarmonyPrefix", "HarmonyPostfix", "HarmonyFinalizer", "HarmonyTranspiler"];
    private static readonly Dictionary<string,string[]> Dynamic = new()
    {
        ["MapVoteSkin"] = ["NMultiplayerVoteContainer.RefreshPlayerVotes(Boolean)"],
        ["RestSiteLocalSuccessPatch"] = ["NRestSiteRoom.AfterSelectingOption(RestSiteOption)"],
        ["RestSiteRemoteSuccessPatch"] = ["NRestSiteRoom.OnAfterPlayerSelectedRestSiteOption(RestSiteOption,Boolean,UInt64)"],
        ["PoisonCardScope"] = new[] {"DeadlyPoison","Haze","Snakebite","Shiv"}.Select(t => t + ".OnPlay(PlayerChoiceContext,CardPlay)").ToArray(),
        ["LivingEffectScope"] = ["AfterimagePower.AfterCardPlayed", "SneakyPower.AfterCardPlayed", "SpeedsterPower.AfterCardDrawn",
            "CorrosiveWavePower.AfterCardDrawn","ConcoctPower.AfterDamageGiven","NoxiousFumesPower.AfterSideTurnStart",
            "WraithFormPower.AfterSideTurnStart","PoisonPower.Trigger","AutomationPower.AfterCardDrawn","BeaconOfHopePower.AfterBlockGained",
            "CalamityPower.AfterCardPlayed","EntropyPower.AfterPlayerTurnStart","PlatingPower.BeforeSideTurnEndEarly",
            "MayhemPower.AfterAutoPrePlayPhaseEntered","PanachePower.AfterCardPlayed","PrepTimePower.AfterSideTurnStart","StratagemPower.AfterShuffle"]
    };

    public static int Run(string moduleFile, string managedDir)
    {
        var scopes = new[] { "BulletTimeSource", "PassiveDoseScope", "PoisonApplicationScope" };
        foreach (var name in scopes) Dynamic[name] = ["PowerCmd.Apply(PlayerChoiceContext,PowerModel,Creature,Decimal,Creature,CardModel,Boolean)",
            "PowerCmd.ModifyAmount(PlayerChoiceContext,PowerModel,Decimal,Creature,CardModel,Boolean)"];
        // BaseLib may be absent on the game machine. The audit must not
        // enumerate an unrelated Workshop installation in that case.
        var optionalLib = Environment.GetEnvironmentVariable("BaseLibDir");
        var paths = Dlls(RuntimeEnvironment.GetRuntimeDirectory()).Concat(Dlls(managedDir))
            .Concat(Dlls(Path.GetDirectoryName(Path.GetFullPath(moduleFile))!))
            .Concat(Directory.Exists(optionalLib) ? Dlls(optionalLib) : Enumerable.Empty<string>())
            .DistinctBy(f => Path.GetFileName(f), StringComparer.OrdinalIgnoreCase);
        using var context = new MetadataLoadContext(new PathAssemblyResolver(paths), "System.Private.CoreLib");
        var hostFile = Path.GetFullPath(Path.Combine(managedDir,"sts2.dll"));
        var host = context.LoadFromAssemblyPath(hostFile);
        var mod = context.LoadFromAssemblyPath(Path.GetFullPath(moduleFile));
        var byName = host.GetTypes().Where(x=> !x.IsNested).ToLookup(x => x.Name);
        Dynamic["CardPortraitPatch"] = byName["CardModel"].Single().GetProperty("BigPortrait")?.GetMethod == null
            ? ["CardModel.get_Portrait()"]
            : ["CardModel.get_Portrait()", "CardModel.get_BigPortrait()"];
        var allTargets = new HashSet<string>();
        var unexpected = new HashSet<string>();
        CheckHostReferences(moduleFile, host, unexpected);
        var owners = new Dictionary<string,SortedSet<string>>();
        var providers = new HashSet<string>();
        static string Typename(Type t) => !t.IsGenericType ? t.Name : t.Name.Split('`')[0] + "<" + string.Join(",", t.GenericTypeArguments.Select(Typename)) + ">";
        static string Key(MethodInfo m) => m.DeclaringType!.Name + "." + m.Name + "(" + string.Join(",",m.GetParameters().Select(p=>Typename(p.ParameterType))) + ")";
        void Record(Type owner, string label, IEnumerable<MethodInfo> candidate)
        {
            var list = candidate.ToList();
            // Harmony's default method resolution is not a safe promise for multiple overloads.
            if (list.Count != 1) unexpected.Add($"{owner.Name}: {label} => {list.Count} matches");
            if (!owners.TryGetValue(owner.Name,out var names)) owners.Add(owner.Name,names=new(StringComparer.Ordinal));
            foreach (var m in list) { names.Add(Key(m) + (m.IsPublic ? " [P]" : " [N]")); allTargets.Add(m.MetadataToken.ToString("X8")); }
        }
        foreach (var cls in mod.GetTypes().Where(t=>t.Namespace=="GeminiSilent.Patches"))
        {
            var clsAttrs = cls.GetCustomAttributesData().Where(a=>a.AttributeType.Name=="HarmonyPatch").ToArray();
            if (clsAttrs.Length==0) continue;
            foreach (var method in cls.GetMethods(Declared))
            {
                var ma = method.GetCustomAttributesData();
                if (ma.Any(a=>a.AttributeType.Name is "HarmonyTargetMethod" or "HarmonyTargetMethods"))
                {
                    providers.Add(cls.Name);
                    if (!Dynamic.TryGetValue(cls.Name,out var targets)) { unexpected.Add("Unreviewed target provider: "+cls.Name); continue; }
                    foreach (var s in targets)
                    {
                        var parts=s.Split('(')[0].Split('.');
                        var ms=byName[parts[0]].SelectMany(t=>t.GetMethods(Declared).Where(m=>m.Name==parts[1]));
                        if (s.Contains('(')) ms=ms.Where(m=>Key(m)==s);
                        Record(cls,s,ms);
                    }
                }
                if (!ma.Any(a=>Patches.Contains(a.AttributeType.Name))) continue;
                Type? target=null; string? name=null; string mode=""; List<Type>? arguments=null;
                foreach (var a in clsAttrs.Concat(ma.Where(a=>a.AttributeType.Name=="HarmonyPatch")))
                {
                    foreach(var p in a.ConstructorArguments)
                    {
                        if (p.ArgumentType.FullName=="System.Type") target=(Type?)p.Value;
                        if (p.ArgumentType.FullName=="System.String") name=p.Value as string;
                        if (p.ArgumentType.FullName=="HarmonyLib.MethodType") mode=Convert.ToInt32(p.Value) switch {1=>"get_",2=>"set_",_=>""};
                        if (p.ArgumentType.FullName=="System.Type[]") arguments=((IEnumerable<CustomAttributeTypedArgument>)p.Value!).Select(x=>(Type)x.Value!).ToList();
                    }
                }
                if (target==null || name==null) continue; // Resolved by target provider above.
                var methods=target.GetMethods(Declared).Where(m=>m.Name==mode+name);
                if (arguments!=null) methods=methods.Where(m=>m.GetParameters().Select(p=>p.ParameterType).SequenceEqual(arguments));
                var matches = methods.ToArray();
                Record(cls,target.Name+"."+mode+name,matches);
                if (matches.Length == 1 && !ma.Any(a=>a.AttributeType.Name=="HarmonyTranspiler"))
                {
                    var args = matches[0].GetParameters();
                    foreach (var arg in method.GetParameters())
                    {
                        // Harmony injects __instance, __result etc. Explicit
                        // positional parameters survive host parameter renames.
                        if (arg.Name is not string key) continue;
                        if (key.StartsWith("__", StringComparison.Ordinal))
                        {
                            if (int.TryParse(key.AsSpan(2), out int index) && (uint)index >= (uint)args.Length)
                                unexpected.Add($"{cls.Name}.{method.Name}: no {key} in {Key(matches[0])}");
                            continue;
                        }
                        if (arg.GetCustomAttributesData().Any(a=>a.AttributeType.Name=="HarmonyArgument")) continue;
                        if (!args.Any(a=>a.Name==key))
                            unexpected.Add($"{cls.Name}.{method.Name}: no argument '{key}' in {Key(matches[0])}");
                    }
                }
            }
        }
        foreach(var (owner,set) in owners.OrderBy(x=>x.Key,StringComparer.Ordinal)) Console.WriteLine($"{owner} | {string.Join("; ",set)}");
        foreach(var warning in unexpected) Console.WriteLine("REVIEW: "+warning);
        Console.WriteLine($"HOST MVID={host.ManifestModule.ModuleVersionId}; groups={owners.Count}, unique method definitions={allTargets.Count}, dynamic providers={providers.Count}, review={unexpected.Count}");
        var manifest=byName["ModManifest"].Single(); var manager=byName["ModManager"].Single();
        foreach (var m in manifest.GetMembers(Declared).Where(m=>m.Name.Contains("pck",StringComparison.OrdinalIgnoreCase)))
            Console.WriteLine("MANIFEST "+m.Name+" "+string.Join("|",m.GetCustomAttributesData().Select(a=>a.AttributeType.Name+"("+string.Join(",",a.ConstructorArguments.Select(v=>v.Value))+ ")")));
        LoaderEdges(hostFile,manifest,manager);
        return unexpected.Count==0?0:1;
    }

    // Patch targets alone miss failures inside callbacks. Check the names
    // emitted by this exact DLL against the selected game, including direct
    // property getters. This cannot prove overload compatibility or JIT success.
    private static void CheckHostReferences(string dll, Assembly host, HashSet<string> errors)
    {
        using var file = File.OpenRead(dll);
        using var pe = new PEReader(file);
        var md = pe.GetMetadataReader();
        var types = new Dictionary<TypeReferenceHandle, Type>();
        foreach (var id in md.TypeReferences)
        {
            var r = md.GetTypeReference(id);
            if (r.ResolutionScope.Kind != HandleKind.AssemblyReference) continue;
            var dependency = md.GetAssemblyReference((AssemblyReferenceHandle)r.ResolutionScope);
            if (md.GetString(dependency.Name) != host.GetName().Name) continue;
            var name = md.GetString(r.Namespace) + "." + md.GetString(r.Name);
            if (host.GetType(name) is { } type) types[id] = type;
            else errors.Add("Missing game type " + name);
        }
        int members = 0;
        foreach (var id in md.MemberReferences)
        {
            var r = md.GetMemberReference(id);
            if (r.Parent.Kind != HandleKind.TypeReference ||
                !types.TryGetValue((TypeReferenceHandle)r.Parent, out var type)) continue;
            string name = md.GetString(r.Name);
            var kind = r.GetKind() == MemberReferenceKind.Field ? MemberTypes.Field :
                name is ".ctor" or ".cctor" ? MemberTypes.Constructor : MemberTypes.Method;
            if (type.GetMember(name, kind, All | BindingFlags.FlattenHierarchy).Length == 0)
                errors.Add($"Missing game member {type.FullName}.{name}");
            members++;
        }
        Console.WriteLine($"HOST REFERENCES types={types.Count}, members={members}");
    }

    // PEReader + decoded IL operands, never invoking a game or mod method.
    private static void LoaderEdges(string path, Type manifest, Type manager)
    {
        var ops = typeof(OpCodes).GetFields(BindingFlags.Public|BindingFlags.Static).Select(f=>(OpCode)f.GetValue(null)!).ToDictionary(op=>op.Value);
        using var file=File.OpenRead(path); using var pe=new PEReader(file);
        var reader=pe.GetMetadataReader();
        var fields=manifest.GetFields(Declared).Where(f=>f.Name.Contains("Pck",StringComparison.OrdinalIgnoreCase)).ToDictionary(f=>f.MetadataToken,f=>f.Name);
        foreach(var t in new[]{manager,manifest}.Concat(manager.GetNestedTypes(All)).Concat(manifest.GetNestedTypes(All)))
        foreach(var m in t.GetMethods(Declared))
        {
            var def=reader.GetMethodDefinition((MethodDefinitionHandle)MetadataTokens.Handle(m.MetadataToken));
            if (def.RelativeVirtualAddress==0) continue;
            var il=pe.GetMethodBody(def.RelativeVirtualAddress).GetILBytes()!;
            var hits=new SortedSet<string>();
            for(int i=0;i<il.Length;)
            {
                short n=il[i++]; if(n==0xfe)n=unchecked((short)(0xfe00|il[i++]));
                var op=ops[n];
                int sz=op.OperandType switch {
                    OperandType.InlineNone=>0, OperandType.ShortInlineBrTarget or OperandType.ShortInlineI or OperandType.ShortInlineVar=>1,
                    OperandType.InlineVar=>2, OperandType.InlineI8 or OperandType.InlineR=>8,
                    OperandType.InlineSwitch=>4+4*BitConverter.ToInt32(il,i), _=>4};
                if(op.OperandType==OperandType.InlineField && fields.TryGetValue(BitConverter.ToInt32(il,i), out var f)) hits.Add(f);
                if(op.OperandType==OperandType.InlineMethod)
                {
                    var h=MetadataTokens.Handle(BitConverter.ToInt32(il,i));
                    string name=h.Kind switch {HandleKind.MethodDefinition=>reader.GetString(reader.GetMethodDefinition((MethodDefinitionHandle)h).Name),
                         HandleKind.MemberReference=>reader.GetString(reader.GetMemberReference((MemberReferenceHandle)h).Name), _=>""};
                    if(name.Contains("Pck",StringComparison.OrdinalIgnoreCase)||name.Contains("ResourcePack",StringComparison.OrdinalIgnoreCase))hits.Add(name+"()");
                }
                i+=sz;
            }
            if(hits.Count>0)Console.WriteLine("LOADER "+t.Name+"."+m.Name+" => "+string.Join(", ",hits));
        }
    }
}
