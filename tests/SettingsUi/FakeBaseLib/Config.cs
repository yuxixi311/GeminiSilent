namespace BaseLib.Config;

// Test-only public contract. No game, actual config files or native Godot calls.
public class SimpleModConfig
{
    public event Action<string, object>? ConfigChanged;
    public event Action? OnConfigReloaded;
    public int LoadCount { get; private set; }
    public string? FileRead { get; private set; }
    public void Load()
    {
        LoadCount++;
        var root = AppContext.GetData("GeminiSilent.TestUserData") as string ?? throw new InvalidOperationException("test-only directory required");
        // For our ASCII namespace, the audited 3.4.10 ModConfig constructor's default path.
        var ns = GetType().Namespace!.Split('.')[0];
        FileRead = Path.Combine(root, "mod_configs", ns + ".cfg");
        var pairs = System.Text.Json.JsonSerializer.Deserialize<Dictionary<string, string>>(File.ReadAllText(FileRead))!;
        foreach (var pair in pairs)
        {
            var property = GetType().GetProperty(pair.Key) ?? throw new InvalidOperationException(pair.Key);
            property.SetValue(null, System.Text.Json.JsonSerializer.Deserialize(pair.Value, property.PropertyType));
        }
    }
    public void SignalEdit() => ConfigChanged?.Invoke("test", false);
    public void SignalReload() => OnConfigReloaded?.Invoke();
}
public static class ModConfigRegistry
{
    public static (string Id, SimpleModConfig Config)? Registration { get; private set; }
    public static int Count;
    public static void Register(string id, SimpleModConfig config)
    {
        if (Interlocked.Increment(ref Count) != 1) throw new InvalidOperationException("duplicate registration");
        Registration = (id, config);
    }
}
public class ConfigHoverTipsByDefaultAttribute : Attribute {}
public class ConfigIgnoreAttribute : Attribute {}
public class ConfigSectionAttribute(string name) : Attribute { public string Name => name; }
public class ConfigSliderAttribute(double min, double max, double step) : Attribute
{
    public (double Min, double Max, double Step) Range => (min, max, step);
    public string Format { get; set; } = "";
}
