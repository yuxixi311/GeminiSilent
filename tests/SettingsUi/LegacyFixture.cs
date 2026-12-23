using System.Text.Json;

// Synthetic player data in a fresh temp folder, never the OS/game user-data directory.
internal sealed class LegacyFixture : IDisposable
{
    private readonly DirectoryInfo dir = Directory.CreateTempSubdirectory("GeminiSilent-legacy-");
    public string ExpectedPath => Path.Combine(dir.FullName, "mod_configs", "GeminiSilent.cfg");
    public LegacyFixture()
    {
        Directory.CreateDirectory(Path.GetDirectoryName(ExpectedPath)!);
        File.WriteAllText(ExpectedPath, """{"CutInTriggerChance":"35","ReplaceTeammateSilent":"false"}""");
        AppContext.SetData("GeminiSilent.TestUserData", dir.FullName);
    }
    public void Dispose()
    {
        AppContext.SetData("GeminiSilent.TestUserData", null);
        dir.Delete(true);
    }
    internal static int CheckManifests()
    {
        var checks = 0;
        void Check(bool ok, string why) { if (!ok) throw new Exception(why); checks++; }
        foreach (var (name, release) in new[] {("dev.json", false), ("workshop.json", true)})
        {
            var path = Path.Combine(AppContext.BaseDirectory, "TestManifests", name);
            using var doc = JsonDocument.Parse(File.ReadAllText(path));
            var m = doc.RootElement;
            Check(m.GetProperty("dependencies").GetArrayLength() == 0, name + " must not gate startup");
            Check(!m.GetProperty("affects_gameplay").GetBoolean(), name + " must stay cosmetic");
            Check(m.GetProperty("version").GetString() == "1.0.9" && m.GetProperty("id").GetString() == "GeminiSilent", name + " ID & version");
            Check(m.GetProperty("has_pck").GetBoolean() && m.GetProperty("has_dll").GetBoolean(), name + " package & module");
            Check(!m.TryGetProperty("min_game_version", out _) && !m.TryGetProperty("min_version", out _), name + " no version lock");
            var hasExtra = m.TryGetProperty("extra_pcks", out var extras);
            Check(release ? hasExtra && extras.EnumerateArray().Select(p => p.GetString()).SequenceEqual(
                new[] {"GeminiSilentCards.pck", "GeminiSilentIcons.pck", "GeminiSilentText.pck"}) : !hasExtra, name + " original extra PCK contract");
        }
        Console.WriteLine($"  D: manifests passed={checks}/{checks}; legacy-path/key checks under A/B");
        return 0;
    }
}
