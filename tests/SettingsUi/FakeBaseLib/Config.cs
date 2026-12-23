namespace BaseLib.Config;

// Test-only public contract. No game, actual config files or native Godot calls.
public class SimpleModConfig
{
    public event Action<string, object>? ConfigChanged;
    public event Action? OnConfigReloaded;
    public int LoadCount { get; private set; }
    public void Load() { LoadCount++; }
    public void SignalEdit() => ConfigChanged?.Invoke("test", false);
    public void SignalReload() => OnConfigReloaded?.Invoke();
}
public static class ModConfigRegistry
{
    public static (string Id, SimpleModConfig Config)? Registration { get; private set; }
    public static void Register(string id, SimpleModConfig config) => Registration = (id, config);
}
public class ConfigHoverTipsByDefaultAttribute : Attribute {}
public class ConfigIgnoreAttribute : Attribute {}
public class ConfigSectionAttribute(string name) : Attribute { public string Name => name; }
public class ConfigSliderAttribute(double min, double max, double step) : Attribute
{
    public (double Min, double Max, double Step) Range => (min, max, step);
    public string Format { get; set; } = "";
}
