using System.Reflection;
using System.Text;
using System.Text.Json;

internal static class Program
{
    delegate bool Route(string? id, ulong owner, ulong? localId, ulong? notifyingPlayer, bool remote,
        bool success, bool mod, bool icons, bool silent, bool replaceTeammate);
    static int passed;
    static void Check(bool ok, string name)
    {
        if (!ok) throw new InvalidOperationException(name);
        passed++;
    }

    public static void Main()
    {
        var dll = Path.Combine(AppContext.BaseDirectory, "GeminiSilent.dll");
        var assembly = Assembly.LoadFrom(dll);
        MethodInfo Method(string type, string method) => assembly.GetType("GeminiSilent.Patches."+type,true)!
            .GetMethod(method, BindingFlags.Static|BindingFlags.NonPublic)!;
        var route = Method("RestSiteReactionPolicy","TryRoute").CreateDelegate<Route>();
        var flip = Method("RestSiteReactionPolicy","FlipX").CreateDelegate<Func<float,float>>();
        var vote = Method("VoteLayerPolicy","Decide");
        using var catalog = JsonDocument.Parse(File.ReadAllText(Path.Combine(AppContext.BaseDirectory,"catalog.json")));
        var options = catalog.RootElement.GetProperty("options").EnumerateObject().Select(x=>x.Name).ToArray();
        Check(options.Length == 11 && options.Distinct().Count() == 11,"11 catalog entries");
        foreach(var opt in options)
        {
            foreach (bool remote in new[]{false,true})
            foreach (bool success in new[]{false,true})
            foreach (bool mod in new[]{false,true})
            foreach (bool icons in new[]{false,true})
            foreach (bool silent in new[]{false,true})
            foreach (bool replace in new[]{false,true})
            {
                ulong owner = remote ? 22UL : 11UL;
                bool expect = success && mod && icons && silent && (!remote || replace);
                Check(route(opt,owner,11,remote ? owner : null,remote,success,mod,icons,silent,replace) == expect,
                      $"route {opt} remote={remote} success={success} mod={mod} icons={icons} silent={silent} replace={replace}");
                // Feed the same commit to both success hooks: the alternate path must never replay it.
                Check(!route(opt,owner,11,remote ? null : owner,!remote,success,mod,icons,silent,replace),
                      $"{opt} local/remote cross-delivery must not replay");
            }
            Check(!route(opt,22,11,33,true,true,true,true,true,true), $"{opt} remote ID mismatch");
            Check(!route(opt,22,11,null,true,true,true,true,true,true), $"{opt} absent sender");
            Check(!route(opt,11,11,11,false,true,true,true,true,true), $"{opt} invalid local envelope");
            Check(!route(opt,11,null,null,false,true,true,true,true,true), $"{opt} no local player");
        }
        foreach(var id in new string?[]{null,"","UNKNOWN","HEAL ","lift","Heal"})
            Check(!route(id,11,11,null,false,true,true,true,true,true) && !route(id,22,11,22,true,true,true,true,true,true),
                  "unknown option ignored");
        foreach(bool eligible in new[]{false,true})
        foreach(bool both in new[]{false,true})
        foreach(bool owns in new[]{false,true})
        {
            var got = vote.Invoke(null,new object[]{eligible,both,owns})!.ToString();
            Check(got == (eligible && both ? "Apply" : owns ? "Restore" : "Leave"),
                  $"vote hot off/incomplete pair/foreign layer eligible={eligible} both={both} owns={owns}");
        }
        for(int seat=1;seat<=4;seat++)
        {
            float initial=1.35f, actual=seat%2==0?flip(initial):initial;
            Check((actual<0)==(seat is 2 or 4) && Math.Abs(actual)==initial,$"seat {seat} mirror");
            Check(flip(flip(actual))==actual,$"seat {seat} flip round trip");
        }
        var bubbleLocale = Method("RestSiteReactionPolicy","BubbleLocale").CreateDelegate<Func<string?,Func<string?>,string>>();
        int beforeLocale=passed;
        foreach(var (tag, expected) in new (string,string)[]{
            ("zhs","zh"),("zht","zh"),("zh","zh"),("zh_CN","zh"),("zh_TW","zh"),("zh-HK","zh"),
            ("zh-Hans-CN","zh"),("ZH_hAnt_Tw","zh"),(" Chinese ","zh"),("SCHINESE","zh"),("tchinese","zh"),
            ("eng","en"),("en","en"),("en_US","en"),("EN-gB","en"),
            ("ara","en"),("deu","en"),("esp","en"),("fra","en"),("ind","en"),("ita","en"),("jpn","en"),
            ("kor","en"),("pol","en"),("ptb","en"),("rus","en"),("spa","en"),("tha","en"),("tur","en"),
            ("zhx","en"),("prefix-zh","en"),("unknown","en")})
        {
            Check(bubbleLocale(tag,()=>throw new Exception("unexpected engine fallback"))==expected,
                "game language "+tag+" -> "+expected);
        }
        foreach(string? game in new string?[]{null,""," \t "})
        foreach(var (engine,expected) in new (string?,string)[]{
            ("  ZH_tW  ","zh"),("schinese","zh"),("eng","en"),("en_US","en"),("jpn","en"),("unknown","en"),
            (null,"en"),("","en"),("  ","en")})
        {
            int calls=0;
            Check(bubbleLocale(game,()=>{calls++; return engine;})==expected && calls==1,
                $"blank game -> engine '{engine}' -> {expected}");
        }
        int localeChecks=passed-beforeLocale;
        int policyChecks=passed;
        using var il=new CompiledBindings(dll);
        const string scene="SceneCharacterPatch", ui="CharacterUiPatch", votes="MapVoteSkin";
        foreach(var (type,target,call) in new[]{
            ("RestSiteLocalSuccessPatch","AfterSelectingOption","React"),
            ("RestSiteRemoteSuccessPatch","OnAfterPlayerSelectedRestSiteOption","React"),
            (votes,"RefreshPlayerVotes","Update")})
        {
            Check(il.Attributes(type,"Postfix").Contains("HarmonyPostfix"),type+" postfix");
            Check(il.Attributes(type,"Prepare").Contains("HarmonyPrepare"),type+" optional prepare");
            Check(il.Attributes(type,"TargetMethod").Contains("HarmonyTargetMethod"),type+" explicit target");
            Check(il.Tokens(type,".cctor").Contains(target),type+" exact confirmed callback");
            Check(il.Tokens(type,"Postfix").Contains(call),type+" connected handler");
            Check(!il.MethodNames(type).Any(x=>il.Attributes(type,x).Any(a=>a is "HarmonyPrefix" or "HarmonyTranspiler" or "HarmonyFinalizer")),
                type+" no alteration of selection, task or result");
        }
        void Requires(string type,string method,params string[] expected)
        {
            var code=il.Tokens(type,method);
            foreach(var s in expected) Check(code.Contains(s),type+"."+method+" -> "+s);
        }
        void Ordered(string type,string method,params string[] expected)
        {
            var code=il.Tokens(type,method); int index=-1;
            foreach(var s in expected)
            {
                index=code.FindIndex(index+1,x=>x==s);
                Check(index>=0,type+"."+method+" order -> "+s);
            }
        }
        Requires(scene,"React","RoomExiting","OptionOwner","TryRoute","get_OptionId","get_NetId","GetCharacterForPlayer",
            "get_Player","Live","play_rest_option_reaction","get_EnableTextOverride","get_Language","GetLocale");
        Ordered(scene,"React","TryRoute","GetCharacterForPlayer","get_Player","play_rest_option_reaction","get_EnableTextOverride","Call");
        Ordered(scene,"React","get_Language","GetLocale","BubbleLocale","get_EnableTextOverride","Call");
        Requires(scene,"Live","IsInstanceValid","IsQueuedForDeletion","IsInsideTree");
        Requires("GeminiSilentConfig","get_PresentationEnabled","get_EnableMod","get_ManagerAllowsSkin");
        Requires(scene,"ApplyRestSiteHakimi","Eligible","get_PresentationEnabled","get_EnableIcons","get_ReplaceTeammateSilent",
            "clear_reaction","hide_reaction_bubble","CanInstantiate","GetMeta","RemoveMeta","set_Visible");
        Ordered(scene,"ApplyRestSiteHakimi","clear_reaction","RemoveChild","QueueFree","GetMeta","set_Visible","RemoveMeta");
        Ordered(scene,"FlipRestSiteHakimi","SetMeta","FlipX","set_Scale","set_Position","sync_mirror_state","Call");
        Requires(scene,"RefreshRestSiteVisuals","get_Characters","Live","ApplyRestSiteHakimi");
        Requires(scene,"RefreshActiveScenes","RefreshRestSiteVisuals");
        Requires(ui,"RefreshActivePortraits","RefreshActive");
        Requires(votes,"IsMapVote","Live","GetParent","get_VoteContainer");
        Requires(votes,".cctor","VoteIcon","_votes","_iconsAnimatingOut","player","node");
        var rowType=il.MethodNames(votes).Single(m=>m.Contains("g__ApplyRows"));
        Requires(votes,rowType,"Eligible","get_ReplaceTeammateSilent","get_Character","Outline","GetParent","IsCachedTexture",
            "Decide","get_IconTexture","get_IconOutlineTexture","set_Texture");
        foreach(string getter in new[]{"MapMarkerPathPostfix","MapMarkerPostfix"})
            Ordered(ui,getter,"res://gemini_silent_icons/ui_icons/map_marker_silent_49x64.png",
                              "res://gemini_silent_icons/ui_icons/map_marker_silent_46x60.png");
        int bindingChecks=passed-policyChecks;

        // Check the shipping specification, not a second copy of the translated captions.
        // The Godot acceptance run checks the actual Label text against this same catalog.
        const string banner = "BONFIRE LIT";
        foreach(var entry in catalog.RootElement.GetProperty("options").EnumerateObject())
        {
            var zh = entry.Value.GetProperty("bubble_zhs").GetString() ?? "";
            var en = entry.Value.GetProperty("bubble_eng").GetString() ?? "";
            if(entry.Name == "KINDLE")
            {
                Check(zh == banner,"KINDLE Chinese banner: exact spelling, spacing and case");
                Check(en == banner,"KINDLE English banner: exact spelling, spacing and case");
                continue;
            }
            // Digits, apostrophes, punctuation, etc. are allowed; the words may not mix scripts.
            var zhLetters = zh.EnumerateRunes().Where(Rune.IsLetter).ToArray();
            var enLetters = en.EnumerateRunes().Where(Rune.IsLetter).ToArray();
            Check(zhLetters.Length > 0 && zhLetters.All(IsHan),entry.Name+" must have a Chinese caption");
            Check(enLetters.Length > 0 && enLetters.All(r=>r.IsAscii && char.IsAsciiLetter((char)r.Value)),
                entry.Name+" must have an English caption");
            Check(en != banner,entry.Name+" may not reuse the KINDLE banner");
        }
        int captionChecks=passed-policyChecks-bindingChecks;
        int beforePose=passed;
        PoseAssetContracts.Verify(Check);
        Console.WriteLine($"CampfireMapRoutes PASS {passed}/{passed} (production policies={policyChecks} including locale={localeChecks}, compiled adapter contracts={bindingChecks}, catalog caption contracts={captionChecks}, pose/plate contracts={passed-beforePose}; no running game)");
    }

    static bool IsHan(Rune r) => r.Value is >= 0x3400 and <= 0x4DBF or >= 0x4E00 and <= 0x9FFF
        or >= 0xF900 and <= 0xFAFF or >= 0x20000 and <= 0x2FA1F or >= 0x30000 and <= 0x3347F;
}
