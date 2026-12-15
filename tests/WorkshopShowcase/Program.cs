int passed=0;
void Good(string test,bool ok) {
  if(!ok)throw new Exception("FAIL "+test);
  Console.WriteLine("PASS "+test);passed++;
}
void Bad(string test,Action input){
 try {input();}
 catch(Exception ex)when(ex is IOException or InvalidDataException or ArgumentException or UnauthorizedAccessException){Good(test,true);return;}
 throw new Exception("Expected rejection: "+test);
}
// Compile the image helper only. No Steam runtime or Workshop submission code.
string path = Path.GetFullPath(args.Single());
string[] opt(string file) => ["--update-showcase", file];
Good("content-only", ShowcaseImage.Open([]) == null);
Bad("missing value", () => ShowcaseImage.Open(["--update-showcase"]));
Bad("conflicting flags", () => ShowcaseImage.Open([..opt(path), "--replace-gallery"]));
Bad("duplicate flag", () => ShowcaseImage.Open([..opt(path), ..opt(path)]));
Bad("relative path", () => ShowcaseImage.Open(opt("07_update.gif")));
using var lease = File.Open(path, FileMode.Open, FileAccess.Read, FileShare.Read);
using var gif = ShowcaseImage.Open(opt(path))!;
Good("can decode approved media", gif.FileName == "07_update.gif");
var original = new[]{"01_hakimi.jpg","02_cards.jpg","03_combat.jpg","04_expressions.jpg","05_relics.jpg","06_campfire.jpg"}.Select(n=>(n,true)).ToArray();
Good("append only",gif.ResolveSlot(original)==null);
Good("update slot 6",gif.ResolveSlot([..original,("07_update.gif",true)])==6);
Good("moved update slot",gif.ResolveSlot([original[0],("07_update.gif",true),..original.Skip(1)])==1);
Bad("empty",()=>gif.ResolveSlot([]));
Bad("partial",()=>gif.ResolveSlot(original[1..]));
Bad("unknown entry",()=>gif.ResolveSlot([..original,("extra.jpg",true)]));
Bad("reordered history",()=>gif.ResolveSlot(original.Reverse().ToList()));
Bad("wrong type",()=>gif.ResolveSlot([..original,("07_update.gif",false)]));
Bad("different extension",()=>gif.ResolveSlot([..original,("07_update.png",true)]));
Bad("near match",()=>gif.ResolveSlot([..original,("07_Update.gif",true)]));
Bad("ambiguous",()=>gif.ResolveSlot([..original,("07_update.gif",true),("07_update.gif",true)]));
Bad("duplicate history",()=>gif.ResolveSlot([..original,original[0]]));
Bad("missing name",()=>gif.ResolveSlot([..original,("",true)]));
Bad("partial with update",()=>gif.ResolveSlot([..original.Skip(1),("07_update.gif",true)]));
Console.WriteLine($"SHOWCASE_OFFLINE_OK {passed}");