using GeminiSilent;
using Godot;

namespace Godot
{
    internal static class ProjectSettings
    {
        public static readonly List<string> Calls = new();
        public static readonly HashSet<string> Mounted = new();
        public static string? Fail;

        internal static bool LoadResourcePack(string file, bool replaceFiles)
        {
            if (replaceFiles) throw new Exception("replaced existing resources");
            var name = Path.GetFileName(file);
            Calls.Add(name);
            if (name == Fail) throw new IOException("broken companion");
            Mounted.Add(name);
            return true;
        }
    }

    internal static class ResourceLoader
    {
        internal static bool Exists(string path) => path switch
        {
            "res://gemini_silent/cards/atlas/silent/strike_silent.png" => ProjectSettings.Mounted.Contains("GeminiSilentCards.pck"),
            "res://gemini_silent_icons/ui_icons/map_marker_silent_49x64.png" => ProjectSettings.Mounted.Contains("GeminiSilentIcons.pck"),
            _ => false
        };
    }

    internal static class FileAccess
    {
        internal static bool FileExists(string path) =>
            path == "res://gemini_silent_text/localization/zhs/characters.json" && ProjectSettings.Mounted.Contains("GeminiSilentText.pck");
    }
}

internal static class CompanionCases
{
    internal static void Run(Action<bool, string> check)
    {
        string[] packs = ["GeminiSilentCards.pck", "GeminiSilentIcons.pck", "GeminiSilentText.pck"];
        var dir = Path.GetDirectoryName(typeof(CompanionCases).Assembly.Location)!;
        // CreateNew + DeleteOnClose never overwrites or deletes an existing file.
        var fixtures = new List<FileStream>();
        var calls = ProjectSettings.Calls;
        var loaded = ProjectSettings.Mounted;
        int warnings = GD.Warnings.Count;
        try
        {
            CompanionPacks.LoadMissing();
            check(calls.Count == 0, "split installs are owned by the native loader");
            foreach (string name in packs)
                fixtures.Add(new FileStream(Path.Combine(dir, name), FileMode.CreateNew, System.IO.FileAccess.Write,
                    FileShare.Read | FileShare.Delete, 1, FileOptions.DeleteOnClose));
            using var other = new FileStream(Path.Combine(dir, "not-ours.pck"), FileMode.CreateNew, System.IO.FileAccess.Write,
                FileShare.Read | FileShare.Delete, 1, FileOptions.DeleteOnClose);
            CompanionPacks.LoadMissing();
            check(calls.SequenceEqual(packs) && loaded.SetEquals(packs), "legacy loader mounts only the three companions");
            calls.Clear();
            CompanionPacks.LoadMissing();
            check(calls.Count == 0 && GD.Warnings.Count == warnings, "modern loader and reentry do not remount");
            loaded.Remove(packs[1]);
            CompanionPacks.LoadMissing();
            check(calls.SequenceEqual([packs[1]]), "partial install loads only the missing pack");
            calls.Clear();
            loaded.Clear();
            ProjectSettings.Fail = packs[0];
            CompanionPacks.LoadMissing();
            check(calls.SequenceEqual(packs) && loaded.SetEquals(packs.Skip(1)), "a broken pack cannot block its siblings");
            check(GD.Warnings.Count == warnings + 1 && GD.Warnings.Last().Contains(packs[0]), "failure names its pack");
        }
        finally
        {
            foreach (var stream in fixtures) stream.Dispose();
            calls.Clear();
            loaded.Clear();
            ProjectSettings.Fail = null;
        }
    }
}
