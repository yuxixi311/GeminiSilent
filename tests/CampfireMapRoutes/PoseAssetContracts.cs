using System.Buffers.Binary;
using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;

internal static class PoseAssetContracts
{
    const string Scenes = "res://gemini_silent_icons/scenes/";
    static readonly string[] Standing = ["KINDLE","LIFT","SMITH","MEND","DIG","COOK","CLONE","RESTORE","HATCH","EVOLVE"];

    // Keep the engine-free suite portable: read the actual production constants, not the art
    // planning catalog or an expected filename found elsewhere in a comment or another row.
    static JsonElement LiteralAfter(string source, string declaration)
    {
        var match = Regex.Match(source, declaration, RegexOptions.Multiline);
        if (!match.Success) throw new InvalidDataException("Missing GDScript literal: " + declaration);
        var reader = new Utf8JsonReader(Encoding.UTF8.GetBytes(source[(match.Index+match.Length)..]),
            new JsonReaderOptions { AllowTrailingCommas = true });
        using var doc = JsonDocument.ParseValue(ref reader);
        return doc.RootElement.Clone();
    }
    static string ProjectRoot()
    {
        for (var d=new DirectoryInfo(AppContext.BaseDirectory); d!=null; d=d.Parent)
        {
            var root=Path.Combine(d.FullName,"godot","GeminiSilentIcons");
            if(File.Exists(Path.Combine(root,"project.godot"))) return root;
        }
        throw new DirectoryNotFoundException("Run CampfireMapRoutes from its built output in the GeminiSilent checkout.");
    }

    internal static void Verify(Action<bool,string> check)
    {
        var root=ProjectRoot();
        var gd=File.ReadAllText(Path.Combine(root,"gemini_silent_icons","scripts","hakimi_rest_site_sprite.gd"));
        var rows=LiteralAfter(gd,@"^const\s+REACTIONS\s*:?=\s*").EnumerateObject()
            .ToDictionary(p=>p.Name,p=>p.Value,StringComparer.Ordinal);
        check(rows.Keys.ToHashSet(StringComparer.Ordinal).SetEquals(Standing.Append("HEAL")), "exact R7 options");
        var paths=new HashSet<string>(StringComparer.Ordinal);
        var pixels=new HashSet<string>(StringComparer.Ordinal);
        foreach(var id in Standing)
        {
            string? file=rows[id][0].GetString();
            check(file==Scenes+"b06_camp_"+id.ToLowerInvariant()+"_body.png", id+" maps to its own signed pose name");
            check(paths.Add(file!), id+" must not share a resource URI");
            check(pixels.Add(Decode(file!,1024)), id+" must not share decoded pixels with another pose");
        }

        check(rows["HEAL"][0].GetString()=="", "HEAL keeps the currently displayed sleep pose");
        string[] sleeps=LiteralAfter(gd,@"^const\s+SLEEP_POSE_PATHS\s*:?=\s*")
            .EnumerateArray().Select(p=>p.GetString()!).ToArray();
        check(sleeps.Length==2 && sleeps.ToHashSet(StringComparer.Ordinal).SetEquals(
            [Scenes+"rest_site_hakimi.png",Scenes+"rest_site_hakimi_sleep3.png"]), "both original sleep variants");
        foreach(var file in sleeps) check(pixels.Add(Decode(file,1024)), "sleep art differs from every standing pose: "+file);

        // Retain the exposed egg and all four distinct plates used by the staged hatch builder.
        // Timing, visibility transitions and geometry are verified by the independent Godot tests.
        string egg=rows["HATCH"][1].GetString()!;
        check(egg==Scenes+"b06_camp_hatch_egg.png","HATCH starts from the signed intact egg");
        var hatchPixels=new HashSet<string> { Decode(egg,256) };
        var build=Regex.Match(gd,@"(?ms)^func\s+_build_hatch_parts\([^\n]*\n.*?(?=^func\s|\z)").Value;
        var keys=LiteralAfter(build,@"^[ \t]+for\s+key\s+in\s+").EnumerateArray().Select(k=>k.GetString()!).ToArray();
        check(keys.Length==4 && keys.ToHashSet(StringComparer.Ordinal).SetEquals(
            ["egg_crack","shell_top","shell_bottom","spirit"]), "four staged hatch pieces");
        var template=Regex.Match(build,"_load_opt\\(\\s*\"([^\"]+)\"\\s*%\\s*key\\s*\\)").Groups[1].Value;
        check(template==Scenes+"b06_camp_hatch_%s.png","HATCH resolves each stage's real texture URI");
        foreach(var key in keys) check(hatchPixels.Add(Decode(template.Replace("%s",key),256)),"distinct HATCH plate "+key);

        string Decode(string uri,int size) => PixelDigest(Path.Combine(root,uri["res://".Length..]),size);
    }

    // The approved export format is non-interlaced 8-bit RGBA. Hash reconstructed pixels,
    // not filenames, compression settings, metadata chunks, or invisible colors under alpha 0.
    static string PixelDigest(string path,int size)
    {
        var data=File.ReadAllBytes(path);
        void Require(bool ok) { if(!ok) throw new InvalidDataException("Invalid or empty RGBA pose/plate: "+path); }
        Require(data.Length>=33 && data.AsSpan(0,8).SequenceEqual(new byte[]{137,80,78,71,13,10,26,10}));
        Require(data.AsSpan(12,4).SequenceEqual("IHDR"u8) && BinaryPrimitives.ReadInt32BigEndian(data.AsSpan(8))==13
            && BinaryPrimitives.ReadInt32BigEndian(data.AsSpan(16))==size && BinaryPrimitives.ReadInt32BigEndian(data.AsSpan(20))==size
            && data.AsSpan(24,5).SequenceEqual(new byte[]{8,6,0,0,0}));
        using var packed=new MemoryStream();
        bool end=false;
        for(int i=8; i<=data.Length-12;)
        {
            int n=BinaryPrimitives.ReadInt32BigEndian(data.AsSpan(i));
            Require(n>=0 && n<=data.Length-i-12);
            var type=data.AsSpan(i+4,4);
            if(type.SequenceEqual("IDAT"u8)) packed.Write(data,i+8,n);
            if(type.SequenceEqual("IEND"u8)) { end=true; break; }
            i+=12+n;
        }
        Require(end && packed.Length!=0);
        packed.Position=0;
        using var png=new ZLibStream(packed,CompressionMode.Decompress);
        using var hash=IncrementalHash.CreateHash(HashAlgorithmName.SHA256);
        byte[] prev=new byte[size*4],row=new byte[size*4],visible=new byte[size*4];
        bool ink=false, transparent=false;
        for(int y=0;y<size;y++)
        {
            int filter=png.ReadByte(); Require(filter is >=0 and <=4); png.ReadExactly(row);
            for(int x=0;x<row.Length;x++)
            {
                int a=x<4?0:row[x-4], b=prev[x], c=x<4?0:prev[x-4];
                int predictor=filter switch {1=>a,2=>b,3=>(a+b)/2,4=>Paeth(a,b,c),_=>0};
                row[x]=unchecked((byte)(row[x]+predictor));
            }
            row.CopyTo(visible,0);
            for(int x=0;x<row.Length;x+=4)
                if(row[x+3]==0) { transparent=true; visible.AsSpan(x,3).Clear(); } else ink=true;
            hash.AppendData(visible); (prev,row)=(row,prev);
        }
        Require(png.ReadByte()==-1 && ink && transparent);
        return Convert.ToHexString(hash.GetHashAndReset());
    }

    static int Paeth(int a,int b,int c)
    {
        int p=a+b-c, da=Math.Abs(p-a), db=Math.Abs(p-b), dc=Math.Abs(p-c);
        return da<=db && da<=dc ? a : db<=dc ? b : c;
    }
}
