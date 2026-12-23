using System.Reflection;
using System.Collections.Concurrent;

namespace MegaCrit.Sts2.Core.Modding
{
    internal enum ModLoadState { None, Loaded, Failed, Disabled }
    internal class ModManifest { public string id = ""; }
    internal class Mod
    {
        public ModLoadState state;
        public ModManifest? manifest;
        public List<Assembly> assemblies = new();
    }
    internal static class ModManager
    {
        internal static List<Mod> Mods { get; } = new();
        internal static event Action<Mod>? OnModDetected;
        internal static int Subscribers => OnModDetected?.GetInvocationList().Length ?? 0;
        internal static void Notify(Mod m) => OnModDetected?.Invoke(m);
        internal static Mod Entry(string id, ModLoadState state, params Assembly[] assemblies) =>
            new() { state = state, manifest = new() { id = id }, assemblies = assemblies.ToList() };
    }
}
namespace Godot
{
    internal sealed class Callable(Action action)
    {
        private static readonly ConcurrentQueue<Action> Queue = new();
        public static int Queued => Queue.Count;
        public static Callable From(Action a) => new(a);
        public void CallDeferred() => Queue.Enqueue(action);
        public static void Pump() { while (Queue.TryDequeue(out var a)) a(); }
    }
}
