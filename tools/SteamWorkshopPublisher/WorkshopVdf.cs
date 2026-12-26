using System;
using System.Collections.Generic;
using System.IO;
using System.Text;

// Strict subset used by the reviewed Workshop bundle: one flat, quoted
// key/value pair per line. Only the two long text fields can span lines.
internal sealed record WorkshopVdf(
    string AppId, string PublishedFileId, string ContentFolder, string PreviewFile,
    int Visibility, string Title, string Description, string ChangeNote)
{
    private static readonly UTF8Encoding Utf8 = new(false, true);
    private static readonly HashSet<string> Fields = new(StringComparer.OrdinalIgnoreCase) {
        "appid", "publishedfileid", "contentfolder", "previewfile",
        "visibility", "title", "description", "changenote"
    };

    internal bool IsExpectedTarget => AppId == "2868840" && PublishedFileId == "3856169758"
        && ContentFolder == "content" && PreviewFile == "preview_cover.jpg";

    internal bool FitsTextLimits => Utf8.GetByteCount(Title) < 128 && Utf8.GetByteCount(Description) < 8000;

    // The reviewed text path never sends a multiline note through shell quoting.
    internal string ReviewedNote(ReadOnlySpan<byte> bytes)
    {
        if (!bytes.SequenceEqual(Utf8.GetBytes(ChangeNote)))
            throw new InvalidDataException("Reviewed changelog differs from the Workshop VDF.");
        return ChangeNote;
    }

    internal static WorkshopVdf Parse(ReadOnlySpan<byte> bytes)
    {
        string text;
        try { text = Utf8.GetString(bytes); }
        catch (DecoderFallbackException e) { throw new InvalidDataException("Expected UTF-8 Workshop VDF.", e); }
        int i = text.StartsWith('\uFEFF') ? 1 : 0;

        InvalidDataException Error(string detail) => new($"Invalid Workshop VDF at offset {i}: {detail}.");
        bool Take(char c)
        {
            if (i >= text.Length || text[i] != c) return false;
            ++i;
            return true;
        }
        void Space(bool lines = true)
        {
            while (i < text.Length && (text[i] is ' ' or '\t' || (lines && text[i] is '\r' or '\n'))) ++i;
        }
        string ReadQuoted(bool multiline = false)
        {
            if (!Take('"')) throw Error("expected opening quote");
            var value = new StringBuilder();
            while (i < text.Length) {
                char c = text[i++];
                if (c == '"') return value.ToString();
                if (c == '\\') {
                    if (i == text.Length || text[i] is not ('"' or '\\')) throw Error("invalid escape");
                    c = text[i++];
                }
                if (c == '\uFEFF' || (char.IsControl(c) && c != '\t' && !(multiline && c is '\r' or '\n')))
                    throw Error("unexpected control character");
                value.Append(c);
            }
            throw Error("unterminated string");
        }

        Space();
        if (!ReadQuoted().Equals("workshopitem", StringComparison.OrdinalIgnoreCase))
            throw Error("unexpected root");
        Space();
        if (!Take('{')) throw Error("expected opening brace");
        var fields = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        while (true) {
            Space();
            if (Take('}')) break;
            string key = ReadQuoted();
            if (!Fields.Contains(key)) throw Error("unexpected key");
            if (fields.ContainsKey(key)) throw Error("duplicate key");
            if (i == text.Length || text[i] is not (' ' or '\t')) throw Error("expected key/value separator");
            Space(false);
            string value = ReadQuoted(key.Equals("description", StringComparison.OrdinalIgnoreCase)
                || key.Equals("changenote", StringComparison.OrdinalIgnoreCase));
            if (string.IsNullOrWhiteSpace(value)) throw Error("empty value");
            fields.Add(key, value);
            Space(false);
            if (i == text.Length || text[i] is not ('\r' or '\n' or '}'))
                throw Error("unexpected text after value, check embedded quotes");
        }
        Space();
        if (i != text.Length) throw Error("unexpected text after root");
        if (fields.Count != Fields.Count) throw Error("missing required field");
        if (fields["visibility"] is not ("0" or "1" or "2" or "3")) throw Error("invalid visibility");
        return new(fields["appid"], fields["publishedfileid"], fields["contentfolder"], fields["previewfile"],
            fields["visibility"][0] - '0', fields["title"], fields["description"], fields["changenote"]);
    }
}
