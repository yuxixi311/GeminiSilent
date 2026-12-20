using System.Linq;
using Godot;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Runs;

namespace GeminiSilent.Patches;

// Warm the two Canvas pipelines used on consecutive frames of the first buff.
// Called only from existing load passes. No native scene, gameplay node or
// texture is instantiated from disk and the cached materials are read-only.
internal static class PowerIconWarmup
{
    internal static void TryDraw(SubViewport view, int pass, bool covered = false)
    {
        var manager = RunManager.Instance;
        var net = manager?.NetService;
        var state = manager?.DebugOnlyGetState();
        if (net == null || state == null ||
            !(net.Type == NetGameType.Singleplayer && state.Players.Count == 1 ||
              covered && net.Type is NetGameType.Host or NetGameType.Client) ||
            !state.Players.Any(p => p.NetId == net.NetId && p.Character is Silent)) return;
        var (path, name) = pass == 1
            ? ("res://scenes/combat/power.tscn", "Icon")
            : ("res://scenes/vfx/power_applied_vfx.tscn", "IconEcho");
        if (!ResourceLoader.HasCached(path) ||
            ResourceLoader.GetCachedRef(path) is not PackedScene packed) return;
        var scene = packed.GetState();
        for (int n = 0; n < scene.GetNodeCount(); n++)
        {
            if (scene.GetNodeName(n) != name || scene.GetNodeType(n) != "TextureRect") continue;
            for (int i = 0; i < scene.GetNodePropertyCount(n); i++)
            {
                if (scene.GetNodePropertyName(n,i) != "material" ||
                    scene.GetNodePropertyValue(n,i).AsGodotObject() is not ShaderMaterial shader ||
                    !shader.ResourcePath.StartsWith(path+"::", StringComparison.Ordinal)) continue;
                view.AddChild(new TextureRect {
                    Size = new Vector2(16,16), Material = shader,
                    Texture = new GradientTexture2D { Width = 8, Height = 8, Gradient = new Gradient() }
                });
                return;
            }
        }
    }
}
