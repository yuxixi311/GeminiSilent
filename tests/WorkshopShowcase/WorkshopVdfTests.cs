using System.Text;
using System.Text.RegularExpressions;

// Pure offline tests. The release fixture is supplied explicitly, so the
// parser test project never references Steamworks or an installed game.
internal static class WorkshopVdfTests
{
    internal const string Valid = """
        "workshopitem"
        {
            "appid" "2868840"
            "publishedfileid" "3856169758"
            "contentfolder" "content"
            "previewfile" "preview_cover.jpg"
            "visibility" "0"
            "title" "Title"
            "description" "[b]中文[/b]
        English https://example.org/test { braces }"
            "changenote" "Notes"
        }
        """;

    internal static void Run(string vdf, string markdown, string notes)
    {
        int passed = 0;
        void Check(bool ok, string name)
        {
            if (!ok) throw new InvalidOperationException("FAIL " + name);
            Console.WriteLine("PASS " + name);
            passed++;
        }

        static WorkshopVdf Parse(string text) => WorkshopVdf.Parse(Encoding.UTF8.GetBytes(text));
        void RejectBytes(string name, byte[] input)
        {
            try { WorkshopVdf.Parse(input); }
            catch (InvalidDataException) { Check(true, name); return; }
            throw new InvalidOperationException("Accepted malformed VDF: " + name);
        }
        void Reject(string name, string input) => RejectBytes(name, Encoding.UTF8.GetBytes(input));
        string valid = Valid.ReplaceLineEndings("\n");
        WorkshopVdf good = Parse(valid);
        Check(good.IsExpectedTarget && good.FitsTextLimits && good.Visibility == 0 &&
            good.Title == "Title" && good.Description == "[b]中文[/b]\nEnglish https://example.org/test { braces }" &&
            good.ChangeNote == "Notes", "flat UTF-8 fields and multiline BBCode");
        Check(Parse("\uFEFF\t" + valid.ReplaceLineEndings("\r\n") + "\r\n").Description ==
            good.Description.ReplaceLineEndings("\r\n"), "BOM and CRLF preserved inside values");
        Check(Parse(valid.Replace("appid", "AppID").Replace("Notes", "A \\\"quote\\\" \\\\ B\n第二行")).ChangeNote ==
            "A \"quote\" \\ B\n第二行", "escaped quotes, backslash and mixed case");
        Check(Parse(valid.Replace("Title", "“星夜”")).Title == "“星夜”", "typographic quotes preserved");
        foreach (int n in new[] { 0, 1, 2, 3 })
            Check(Parse(valid.Replace("\"0\"", $"\"{n}\"")).Visibility == n, "visibility " + n);

        const string oldLabel = "\"Show Skin on Other Silent Players (Co-op)\"";
        string broken = valid.Replace("English", "English " + oldLabel + " on by default");
        Reject("unescaped quote in description", broken);
        Reject("unescaped quote in changenote", valid.Replace("Notes", "Use " + oldLabel + " now"));
        Reject("two misplaced pairs passing the old token parity check", broken.Replace("Notes", "Use " + oldLabel + " now"));
        Reject("quote in title", valid.Replace("Title", "X\" \"Y"));
        Reject("misaligned key/value", valid.Replace("\"title\" \"Title\"", "\"title\"\n\"Title\""));
        Reject("missing delimiter", valid.Replace("\"title\" \"Title\"", "\"title\"\"Title\""));
        Reject("unterminated field", valid.Replace("Notes\"", "Notes"));
        Reject("truncated after escape", valid[..valid.IndexOf("Notes", StringComparison.Ordinal)] + "abc\\");
        Reject("unsupported escape", valid.Replace("Notes", "abc\\q"));
        Reject("unterminated root", valid[..^1]);
        Reject("missing open brace", valid.Remove(valid.IndexOf('{'), 1));
        Reject("unknown root", valid.Replace("workshopitem", "other"));
        Reject("unexpected suffix", valid + "x");
        Reject("multiple roots", valid + "\n" + valid);
        Reject("bare field", valid.Replace("\"Title\"", "Title"));
        Reject("extra field", valid.Insert(valid.Length - 1, "\"unknown\" \"value\"\n"));
        Reject("nested object", valid.Replace("\"Title\"", "{ \"a\" \"b\" }"));
        Reject("NUL truncation", valid.Replace("Notes", "ok\0lost"));
        Reject("interior BOM", valid.Replace("Notes", "ok\uFEFFlost"));
        Reject("empty input", "");
        Reject("invalid visibility", valid.Replace("\"0\"", "\"public\""));
        Reject("out of range visibility", valid.Replace("\"0\"", "\"4\""));
        RejectBytes("invalid UTF-8", [..Encoding.UTF8.GetBytes(valid), 0xFF]);
        RejectBytes("UTF-16", Encoding.Unicode.GetBytes(valid));

        foreach (string key in new[] { "appid", "publishedfileid", "contentfolder", "previewfile",
                                      "visibility", "title", "description", "changenote" }) {
            int start = valid.IndexOf($"\"{key}\"", StringComparison.Ordinal);
            int from = valid.IndexOf('"', start + key.Length + 2);
            int end = valid.IndexOf('"', from + 1);
            Reject("missing " + key, valid.Remove(start, end - start + 1));
            Reject("duplicate " + key, valid.Insert(start, $"\"{key.ToUpperInvariant()}\" \"x\"\n"));
            Reject("blank " + key, valid[..(from + 1)] + " \t" + valid[end..]);
            Reject("cut within " + key, valid[..end]);
        }

        foreach (var (from, to) in new[] { ("2868840", "2868841"), ("3856169758", "3856169759"),
                         ("2868840", "not-a-number"), ("content\"", "../content\""),
                         ("preview_cover.jpg", "other.jpg") })
            Check(!Parse(valid.Replace(from, to)).IsExpectedTarget, "refuse target " + to);

        foreach (var (marker, limit) in new[] { ("Title", 128), ("English", 8000) }) {
            int rest = marker == "Title" ? 0 : Encoding.UTF8.GetByteCount(good.Description) - marker.Length;
            string fit = "汉" + new string('x', limit - rest - 4);
            Check(Parse(valid.Replace(marker, fit)).FitsTextLimits, "UTF-8 below " + limit);
            Check(!Parse(valid.Replace(marker, fit + "x")).FitsTextLimits, "UTF-8 at " + limit);
        }

        var real = WorkshopVdf.Parse(File.ReadAllBytes(vdf));
        var utf8 = new UTF8Encoding(false, true);
        var blocks = Regex.Matches(File.ReadAllText(markdown, utf8), @"(?ms)^```text\r?\n(.*?)\r?\n```\r?$");
        Check(blocks.Count == 1, "single source BBCode block");
        Check(real.IsExpectedTarget && real.FitsTextLimits && real.Visibility == 0, "reviewed item and limits");
        Check(real.Description == blocks[0].Groups[1].Value, "description matches the complete BBCode block");
        Check(real.ChangeNote == File.ReadAllText(notes, utf8), "changenote matches the complete UTF-8 file");
        Check(real.ReviewedNote(File.ReadAllBytes(notes)) == real.ChangeNote, "reviewed note preserves quotes and line breaks");
        foreach (var (label, text) in new[] { ("description", real.Description), ("changenote", real.ChangeNote) }) {
            Check(utf8.GetByteCount(text.ReplaceLineEndings("\r\n")) < 8000, label + " fits Windows checkout");
            Check(!text.Contains('\u2726') && !Regex.IsMatch(text, @"(?i)\bENet\b|可用版本以工坊页面为准|Check the Workshop for availability"),
                label + " uses player-facing wording and supported glyphs");
            Check(text.Contains("ZipZipPipe") && text.Contains("胖次狐") && text.Contains("免费") &&
                text.Contains("非 Google") && text.Contains("非 Mega Crit") &&
                text.Contains("Free, non-commercial") && text.Contains("Unaffiliated with Google or Mega Crit"),
                label + " includes attribution and both fan-work notices");
        }
        foreach (var wrong in new[] { "", real.ChangeNote.TrimEnd() + "x", real.ChangeNote + "\n" }) {
            try { real.ReviewedNote(utf8.GetBytes(wrong)); }
            catch (InvalidDataException) { Check(true, "reject modified changelog"); continue; }
            throw new InvalidOperationException("A different changelog must never be sent.");
        }
        Console.WriteLine($"VDF_OFFLINE_OK {passed}");
    }
}
