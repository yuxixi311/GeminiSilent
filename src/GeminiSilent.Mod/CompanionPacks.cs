using Godot;

namespace GeminiSilent;

// The flat Workshop layout puts the three companions beside our DLL. Older
// hosts ignore extra_pcks. A split/manual install belongs to the host loader.
internal static class CompanionPacks
{
    internal static void LoadMissing()
    {
        var dir = Path.GetDirectoryName(typeof(ModEntry).Assembly.Location);
        if (string.IsNullOrEmpty(dir)) return;

        Load("GeminiSilentCards.pck", "res://gemini_silent/cards/atlas/silent/strike_silent.png");
        Load("GeminiSilentIcons.pck", "res://gemini_silent_icons/ui_icons/map_marker_silent_49x64.png");
        Load("GeminiSilentText.pck", "res://gemini_silent_text/localization/zhs/characters.json");

        void Load(string filename, string sample)
        {
            try
            {
                string path = Path.Combine(dir, filename);
                if (!File.Exists(path) || Mounted(sample)) return;
                if (ProjectSettings.LoadResourcePack(path, false) && Mounted(sample))
                    GD.Print($"[{ModEntry.ModId}] Mounted {filename} for legacy loader.");
                else
                    GD.PushWarning($"[{ModEntry.ModId}] Companion missing after mount: {filename}");
            }
            catch (Exception ex)
            {
                GD.PushWarning($"[{ModEntry.ModId}] Companion {filename} unavailable: {ex.Message}");
            }
        }
    }

    private static bool Mounted(string path) => path.EndsWith(".json", StringComparison.Ordinal)
        ? Godot.FileAccess.FileExists(path) : ResourceLoader.Exists(path);
}
