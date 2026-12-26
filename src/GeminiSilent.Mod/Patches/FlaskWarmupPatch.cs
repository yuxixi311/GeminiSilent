using System;
using System.Collections.Generic;
using System.Reflection;
using System.Threading.Tasks;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes;
using MegaCrit.Sts2.Core.Multiplayer.Game;
using MegaCrit.Sts2.Core.Runs;
using MegaCrit.Sts2.Core.Assets;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

// The menu is interactive while the game still streams common assets. Observe
// its existing task, without changing the queue or waiting on the game thread.
[HarmonyPatch(typeof(NAssetLoader), nameof(NAssetLoader.LoadInTheBackground))]
internal static class StartupAssetsPatch
{
    private static readonly FieldInfo? Name = typeof(AssetLoadingSession)
        .GetField("_name", BindingFlags.NonPublic | BindingFlags.Instance);
    private static volatile Task? common;

    [HarmonyPostfix]
    private static void Observe(AssetLoadingSession __0, Task<bool> __result)
    {
        try
        {
            if (Name?.GetValue(__0) is "Common") common = __result;
        }
        catch (Exception) { /* Optional observation. Leave the native loader untouched. */ }
    }

    internal static bool Busy => common is { IsCompleted: false };
    internal static void Clear() => common = null;
}

// A single-player run has a covered interval while its character assets load.
// Prime only resident, unmodified particle materials. Never load a card from
// the deck, instantiate a gameplay scene, or delay the transition.
[HarmonyPatch(typeof(NGame), nameof(NGame.StartNewSingleplayerRun))]
internal static class FlaskWarmupPatch
{
    private const string HitSpark = "res://scenes/vfx/hit_spark_vfx.tscn";
    private const string Buff = "res://scenes/vfx/ui/vfx_buff_applied.tscn";
    private static readonly string[] Scenes = {
        HitSpark,
        "res://scenes/vfx/vfx_splash.tscn",
        "res://scenes/vfx/vfx_gaseous_impact.tscn",
        "res://scenes/vfx/ui/vfx_debuff_applied.tscn"
    };
    // With stage effects off the game still draws its own buff particles. The
    // usual stage pass already covers their expensive first render on Vulkan.
    private static readonly string[] NativeBuff = { Buff, HitSpark };
    private static readonly bool Trace = System.Environment.GetEnvironmentVariable("GS_POISON_TRACE") == "1";
    // Low quality skips stage drawing, but still needs the game's poison,
    // debuff icon and Shiv exhaust pipelines. Use the resident native pass.
    private enum Scope { Native, Stage }
    private static Scope Requested => GeminiSilentConfig.EffectQuality != QualityPreset.Low
        && GeminiSilentConfig.EnableExtendedCombatVfx ? Scope.Stage : Scope.Native;
    private static bool busy;
    private static Session? activeSession;
    internal static void DisposeCachedResources()
    {
        StartupAssetsPatch.Clear();
        activeSession?.Stop();
        Session.ClearPaintCaches();
        prepared = peerPrepared = null;
    }
    private static Scope? prepared, peerPrepared;
    private static bool Prepared => prepared == Requested;
    private static bool Enabled => GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableSkeleton
        && GeminiSilentConfig.EnableCardDirector;
    private static bool Covered(NGame game) => GodotObject.IsInstanceValid(game) && game.IsInsideTree()
        && game.Transition is { } mask && mask.IsVisibleInTree()
        && mask.GetNodeOrNull<Control>("SimpleTransition") is { } cover && cover.IsVisibleInTree()
        && cover.Modulate.A >= .999f;

    [HarmonyPostfix]
    private static void OnStart(NGame __instance, object __0, Task<RunState> __result)
    {
        try
        {
            if (busy || !GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableSkeleton ||
                __0 is not (Silent or Player { Character: Silent }) ||
                __result == null || __result.IsCompleted || !__instance.IsInsideTree() ||
                !__instance.Transition.IsVisibleInTree() ||
                __instance.Transition.GetNodeOrNull<Control>("SimpleTransition") is not { } cover ||
                cover.Modulate.A <= 0f) return;
            if (!StartupAssetsPatch.Busy) CreatureVisualsPatch.PrewarmSkeletonResource();
            if (Prepared || !Enabled) return;
            var tree = __instance.GetTree();
            var session = new Session(tree, __instance, __result, Requested);
            session.Start();
        }
        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Particle preparation skipped: {ex.Message}"); }
    }

    // Multiplayer, scenario starts and restored runs may not call StartNewSingleplayerRun.
    // Only use the existing character load window. Never extend it or attach to combat.
    internal static void DuringCharacterLoad(Task load)
    {
        if (busy || !GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableSkeleton || load == null || load.IsCompleted) return;
        var game = NGame.Instance;
        // The runtime sets LocalContext.NetId only on Launch, after this load.
        // Inspect the existing service; never assign or override a network ID.
        var manager = RunManager.Instance;
        var state = manager?.DebugOnlyGetState();
        var localId = manager?.NetService?.NetId;
        if (game == null || !GodotObject.IsInstanceValid(game) || !game.IsInsideTree() ||
            NCombatRoom.Instance != null || state == null ||
            !localId.HasValue || !state.Players.Any(p => p.NetId == localId.Value && p.Character is Silent))
        {
            if (Trace) GD.Print("[GeminiSilent] No eligible local character load window.");
            return;
        }
        if (!StartupAssetsPatch.Busy) CreatureVisualsPatch.PrewarmSkeletonResource();
        if (!Enabled) return;
        var scope = Requested;
        bool peers = manager?.NetService?.Type is NetGameType.Host or NetGameType.Client;
        if (peers ? peerPrepared == scope : Prepared) return;
        new Session(game.GetTree(), game, load, scope, false, peers).Start();
    }

    private sealed class Session(SceneTree tree, NGame game, Task run, Scope scope, bool coveredOnly = true, bool multiplayer = false)
    {
        private readonly HashSet<string> remaining = new(scope == Scope.Stage ? Scenes : NativeBuff);
        private readonly HashSet<(ulong,ulong,ulong)> seen = new();
        private readonly Queue<(Material? paint, Texture2D? texture, Material kernel)> todo = new();
        private SubViewport? view;
        private int deferred, ticks, submitted, iconPass, trailPass, edgePass;
        private bool stackPending, sawCover, collectedPoison, collectedExhaust;
        private const string PoisonImpact = "res://scenes/vfx/vfx_poison_impact.tscn";
        private const string Exhaust = "res://scenes/vfx/ui/card/vfx_card_exhaust.tscn";
        public void Start()
        {
            activeSession = this;
            tree.ProcessFrame += Step;
            busy = true;
            if (Trace) GD.Print(coveredOnly ? "[GeminiSilent] Flask preparation started under transition."
                : "[GeminiSilent] Flask preparation started during character load.");
        }
        public void Stop()
        {
            if (ReferenceEquals(activeSession, this)) activeSession = null;
            busy = false;
            if (GodotObject.IsInstanceValid(tree)) tree.ProcessFrame -= Step;
            // Drop only our queue references. The game owns the resident materials.
            todo.Clear();
            if (view != null && GodotObject.IsInstanceValid(view) && !view.IsQueuedForDeletion())
                view.QueueFree();
            view = null;
            if (Trace) GD.Print($"[GeminiSilent] Flask preparation ended. drawn={submitted} remaining={remaining.Count} ticks={ticks}");
        }
        private static Resource? Read(SceneState state, int index, string prop, int depth = 0)
        {
            if (index < 0 || index >= state.GetNodeCount()) return null;
            int count = state.GetNodePropertyCount(index);
            for (int k = 0; k < count; ++k)
            {
                using var name = state.GetNodePropertyName(index, k);
                if (name != prop) continue;
                // The temporary Variant owns an extra reference, not the borrowed Resource.
                using var value = state.GetNodePropertyValue(index, k);
                return value.AsGodotObject() as Resource;
            }
            var sub = state.GetNodeInstance(index);
            return sub == null || depth >= 3 ? null : Read(sub.GetState(), 0, prop, depth + 1);
        }
        private void Collect(string path)
        {
            var state = (ResourceLoader.GetCachedRef(path) as PackedScene)?.GetState();
            if (state == null) return;
            for (int n = 0; n < state.GetNodeCount(); ++n)
            {
                // Measured separately. The other sparks and slash scene do not
                // remove the first-hit stall. Skip unknown scene revisions.
                if (path == HitSpark && state.GetNodeName(n) != "vfx_common_outward_streaks") continue;
                if (Read(state, n, "process_material") is not Material kernel) continue;
                var paint = Read(state, n, "material") as Material;
                var texture = Read(state, n, "texture") as Texture2D;
                if (!seen.Add((paint?.GetInstanceId() ?? 0, kernel.GetInstanceId(), texture?.GetInstanceId() ?? 0))) continue;
                todo.Enqueue((paint, texture, kernel));
                if (path == HitSpark) break;
            }
        }
        // Only during the existing load. A dummy canvas uses
        // the cached material, never the card, its SubViewport or its script.
        // Death dissolves can begin seconds after the killing strike. Sample
        // resident materials in the existing load viewport, never the dying
        // creature or its viewport texture. Do not extend the loading task.
        private bool deathSampled;
        private void PrimeDissolve()
        {
            const string path = "res://scenes/vfx/vfx_monster_death.tscn";
            if (view == null || !GodotObject.IsInstanceValid(view) || !view.IsInsideTree() ||
                !ResourceLoader.HasCached(path) || ResourceLoader.GetCachedRef(path) is not PackedScene packed)
                return;
            deathSampled = true;
            var state = packed.GetState();
            int count = 0;
            for (int n = 0; n < state.GetNodeCount(); n++)
            {
                if (Read(state, n, "material") is not Material paint) continue;
                string kind = state.GetNodeType(n).ToString();
                if (kind == "Sprite2D" && paint is ShaderMaterial)
                {
                    var sample = new Node2D { Material = paint };
                    sample.Draw += () => {
                        if (GodotObject.IsInstanceValid(sample)) sample.DrawRect(new Rect2(8, 8, 16, 16), Colors.White);
                    };
                    view.AddChild(sample);
                    count++;
                }
                else if (kind == "CPUParticles2D" && Read(state, n, "texture") is Texture2D texture)
                {
                    var fleck = new CpuParticles2D { Material = paint, Texture = texture,
                        Position = new Vector2(32, 32), Amount = 2, Lifetime = .12,
                        Gravity = Vector2.Zero, Emitting = false, OneShot = true,
                        UseFixedSeed = true, Seed = 32, Explosiveness = 1 };
                    view.AddChild(fleck);
                    fleck.Emitting = true;
                    count++;
                }
            }
            if (Trace) GD.Print($"[GeminiSilent] Resident dissolve samples={count} tick={ticks}.");
        }

        // Serpent Form can be the first blunt hit even in a skills-only hand.
        // Reuse the actual cached GPUParticles2D materials. A sprite sample
        // would warm a different Canvas pipeline. Do not instantiate the attack.
        private bool bluntQueued;
        private const string BluntCore = "res://scenes/vfx/common/vfx_common_blunt_impact_core.tscn";

        private void PrimeStackFlash()
        {
            const string path = "res://scenes/combat/power.tscn";
            if (view == null || !ResourceLoader.HasCached(path) ||
                ResourceLoader.GetCachedRef(path) is not PackedScene packed) return;
            var scene = packed.GetState();
            for (int n = 0; n < scene.GetNodeCount(); n++)
            {
                if (scene.GetNodeName(n) != "PowerFlash" || scene.GetNodeType(n) != "CPUParticles2D" ||
                    Read(scene, n, "material") is not ShaderMaterial paint) continue;
                var sparks = new CpuParticles2D {
                    Emitting = false, Amount = 2, Material = paint,
                    Texture = new GradientTexture2D { Width = 8, Height = 8, Gradient = new Gradient() },
                    Position = new Vector2(32,32), Gravity = Vector2.Zero, Lifetime = .15,
                    UseFixedSeed = true, Seed = 17, OneShot = true, Explosiveness = 1f
                };
                view.AddChild(sparks);
                sparks.Emitting = true;
                if (Trace) GD.Print("[GeminiSilent] Resident stack flash prepared.");
                return;
            }
        }
        private void CollectCardEffects()
        {
            if (Trace) GD.Print($"[GeminiSilent] Card load scope={scope} covered={Covered(game)} room={NCombatRoom.Instance != null} net={RunManager.Instance?.NetService?.Type}");
            if (NCombatRoom.Instance != null) return;
            var net = RunManager.Instance?.NetService?.Type;
            // A peer's native impact can appear before the local player's first card.
            // Only use resident scenes inside the existing opaque local load.
            bool peers = net is NetGameType.Host or NetGameType.Client;
            if (net != NetGameType.Singleplayer && !(peers && Covered(game))) return;
            if (peers != multiplayer) return;
            CheckResidentEffects();
            stackPending = true;
            if (Trace) GD.Print($"[GeminiSilent] Resident card materials queued={todo.Count}");
        }
        private void CheckResidentEffects()
        {
            // A network load can expose the card assets after the character's
            // first pass. Poll only until the existing preload session ends.
            if (!collectedPoison && (scope == Scope.Native || multiplayer) && ResourceLoader.HasCached(PoisonImpact))
            {
                collectedPoison = true;
                int before = todo.Count;
                Collect(PoisonImpact);
                if (Trace) GD.Print($"[GeminiSilent] Native poison prepared tick={ticks} queued={todo.Count - before}");
            }
            if (!collectedExhaust && ResourceLoader.HasCached(Exhaust) && ResourceLoader.GetCachedRef(Exhaust) is PackedScene packed)
            {
                var scene = packed.GetState();
                for (int n = 0; n < scene.GetNodeCount(); n++)
                {
                    if (scene.GetNodeType(n) != "SubViewportContainer" ||
                        Read(scene, n, "material") is not ShaderMaterial paint) continue;
                    // During co-op loading the exhaust scene can be resident
                    // before the first particle has created the warm-up target.
                    // Low quality also skips the earlier stage draw entirely.
                    EnsureViewport().AddChild(new ColorRect {
                        Size = new Vector2(16,16), Position = new Vector2(16,16), Material = paint
                    });
                    break;
                }
                collectedExhaust = true;
                int before = todo.Count;
                Collect(Exhaust);
                if (Trace) GD.Print($"[GeminiSilent] Native exhaust prepared tick={ticks} queued={todo.Count - before}");
            }
        }
        // First single-target poison draws the veil (mesh) and the body of
        // the fog (sprite) on the same frame. Prepare one pipeline per empty
        // pass, inside the existing load window. The three small shaders are
        // ours. Do not instantiate a combat scene or touch its live nodes.
        private static Shader? edge;
        private void PrimePartyEdge(int pass)
        {
            if (view == null) return;
            const string path = "res://gemini_silent/shaders/hakimi_party_edge.gdshader";
            if (!ResourceLoader.Exists(path)) return;
            edge ??= ResourceLoader.Load<Shader>(path);
            if (edge == null) return;
            // Match the texture, fill and antialiased edge at the first drop.
            // The live costume owns its bounds and centre for each player.
            var paint = new ShaderMaterial { Shader = edge };
            paint.SetShaderParameter("bounds", new Vector2(-96, 96));
            paint.SetShaderParameter("center", new Vector2(16, 1));
            var sample = new Node2D { Material = paint };
            if (pass == 0)
                sample.Draw += () => sample.DrawRect(new Rect2(6, 6, 8, 8), Colors.White);
            else
                sample.Draw += () => sample.DrawCircle(new Vector2(16, 16), 4, Colors.White, true, -1, true);
            view.AddChild(sample);
            if (Trace) GD.Print($"[GeminiSilent] Party boundary prepared pass={pass}.");
        }

        private static GDScript? poisonImpact;
        private static readonly Shader?[] PaintShaders = new Shader?[8];
        public static void ClearPaintCaches()
        {
            edge = null;
            poisonImpact = null;
            Array.Clear(PaintShaders);
            nextMethod = firstDrawPass = 0;
        }

        private void PrimeCanvas(int index)
        {
            if (view == null) return;
            string path = index == 3 ? "res://gemini_silent/shaders/hakimi_ghost_holo.gdshader"
                : index == 2 ? "res://gemini_silent/shaders/hakimi_sonic_ink.gdshader"
                : "res://gemini_silent/shaders/vfx_toxic_" +
                (index == 0 ? "haze_veil" : "fog_bank") + ".gdshader";
            if (!ResourceLoader.Exists(path)) return;
            var shader = PaintShaders[index] ??= ResourceLoader.Load<Shader>(path);
            if (shader == null) return;
            var paint = new ShaderMaterial { Shader = shader };
            if (index < 2) paint.SetShaderParameter("u_alpha_scale", 0.1f);
            if (index >= 2)
            {
                // Spine submits indexed Canvas triangles with vertex colours.
                // A MeshInstance2D alone leaves the polygon variant cold.
                var ink = new Node2D { Material = paint };
                ink.Draw += () => ink.DrawPolygon(
                    new Vector2[] { new(2,2), new(18,2), new(2,18) },
                    new Color[] { Colors.White, Colors.White, Colors.White },
                    new Vector2[] { Vector2.Zero, Vector2.Right, Vector2.Down });
                view.AddChild(ink);
            }
            else if (index == 0)
                PrimeVeilMesh(view, paint);
            else
            {
                view.AddChild(new Sprite2D {
                    Position = new Vector2(16,16), Material = paint,
                    Texture = new GradientTexture2D { Width = 8, Height = 8, Gradient = new Gradient() }
                });
            }
            if (Trace) GD.Print(index == 3 ? "[GeminiSilent] Ghost canvas prepared."
                : index == 2 ? "[GeminiSilent] Shiv ink prepared."
                : $"[GeminiSilent] Mist pipeline prepared pass={index}.");
        }

        // Match the indexed 2D vertex/UV format of both stage veils.
        private static void PrimeVeilMesh(SubViewport target, ShaderMaterial paint)
        {
            using var data = new Godot.Collections.Array();
            data.Resize((int)Mesh.ArrayType.Max);
            data[(int)Mesh.ArrayType.Vertex] = new Vector2[] { new(2,2), new(18,2), new(2,18) };
            data[(int)Mesh.ArrayType.TexUV] = new Vector2[] { Vector2.Zero, Vector2.Right, Vector2.Down };
            data[(int)Mesh.ArrayType.Index] = new int[] { 0, 1, 2 };
            var mesh = new ArrayMesh();
            mesh.AddSurfaceFromArrays(Mesh.PrimitiveType.Triangles, data);
            target.AddChild(new MeshInstance2D { Mesh = mesh, Material = paint });
        }

        // One primitive per idle solo loading tick. Only the existing offscreen
        // viewport owns these samples; Stop releases them with the other passes.
        private int openingPass;
        private static void PrimeStageOpening(SubViewport target, int pass)
        {
            bool finale = pass == 1;
            if (finale && !GeminiSilentConfig.EnableFullScreenFinisherEffects) return;
            string path = pass switch {
                0 => "res://gemini_silent/shaders/vfx_wraith_atmosphere.gdshader",
                1 => "res://gemini_silent/shaders/vfx_grand_finale_moonlight_aurora.gdshader",
                _ => "res://gemini_silent/shaders/vfx_polar_aurora_ring.gdshader"
            };
            if (!ResourceLoader.Exists(path)) return;
            // Keep the compiled shaders with the other canvas passes so
            // releasing the sample viewport cannot evict them before combat.
            var shader = PaintShaders[4 + pass] ??= ResourceLoader.Load<Shader>(path);
            if (shader == null) return;
            var paint = new ShaderMaterial { Shader = shader };
            paint.SetShaderParameter("u_quality_tier", (int)GeminiSilentConfig.EffectQuality);
            if (pass == 2)
            {
                var tex = new GradientTexture2D { Width = 8, Height = 8, Gradient = new Gradient() };
                target.AddChild(new Sprite2D { Position = new Vector2(8, 8), Texture = tex, Material = paint });
                return;
            }
            if (!finale)
            {
                paint.SetShaderParameter("u_alpha_scale", 0.1f);
                PrimeVeilMesh(target, paint);
                return;
            }
            paint.SetShaderParameter("u_immersion", 0.1f);
            target.AddChild(new ColorRect {
                Size = new Vector2(8, 8), Material = paint, MouseFilter = Control.MouseFilterEnum.Ignore
            });
        }

        // The first Defend shows a textured Sprite2D using prism shine at
        // 14% of card_defend. Match only its canvas variant, after liquid.
        private bool wardTried;
        private static void PrimeWard(SubViewport target)
        {
            const string path = "res://gemini_silent/shaders/vfx_prism_shine.gdshader";
            if (!ResourceLoader.Exists(path)) return;
            var shader = PaintShaders[7] ??= ResourceLoader.Load<Shader>(path);
            if (shader == null) return;
            var paint = new ShaderMaterial { Shader = shader };
            paint.SetShaderParameter("u_alpha_scale", 0.1f);
            target.AddChild(new Sprite2D {
                Position = new Vector2(16, 16), Material = paint,
                Texture = new GradientTexture2D { Width = 8, Height = 8, Gradient = new Gradient() }
            });
            if (Trace) GD.Print("[GeminiSilent] Defend prism sprite queued.");
        }

        // Bouncing Flask changes the enemy's normal Spine material one frame
        // before its first liquid draw. Warm one UV/colour Canvas polygon.
        // Never attach an overlay to a creature or mutate the borrowed material.
        private bool liquidTried;
        private static void PrimeLiquidOverlay(SubViewport target)
        {
            const string path = "res://materials/vfx/potion/potion_liquid_overlay.tres";
            if (!ResourceLoader.Exists(path) ||
                ResourceLoader.Load<ShaderMaterial>(path) is not { } paint ||
                !GodotObject.IsInstanceValid(paint) || paint.Shader == null) return;

            var sample = new Node2D { Material = paint };
            sample.Draw += () => sample.DrawPolygon(
                new Vector2[] { new(2, 2), new(18, 2), new(2, 18) },
                new Color[] { Colors.White, Colors.White, Colors.White },
                new Vector2[] { Vector2.Zero, Vector2.Right, Vector2.Down });
            target.AddChild(sample);
            if (Trace) GD.Print("[GeminiSilent] Liquid overlay polygon queued.");
        }

        private bool foilTried, ghostTried;
        private int visualPass;

        // The first foil accent uses the default, untextured Canvas AA
        // primitives. Match its two draw commands without instantiating a
        // card, touching the player's hand or drawing on the live viewport.
        private static void PrimeFoil(SubViewport target)
        {
            var foil = new Node2D();
            foil.Draw += () => {
                var box = new Rect2(12, 10, 20, 30);
                foil.DrawRect(box, Colors.White, false, 2.8f, true);
                foil.DrawLine(box.Position, new Vector2(21, 10), Colors.White, 3.3f, true);
            };
            target.AddChild(foil);
            if (Trace) GD.Print("[GeminiSilent] Backflip foil prepared.");
        }
        // Prepare only code, one named method on a spare solo loading tick.
        // No invocation, patch installation, card construction or extra wait.
        private static readonly (Type type, string name)[] FirstPlay = [
            (typeof(MegaCrit.Sts2.Core.Models.CardModel), "OnPlayWrapper"),
            (typeof(MegaCrit.Sts2.Core.Commands.Builders.AttackCommand), "ExecuteInternal"),
            (typeof(CardActionPatch), "BeforeCardPlayedPostfix"),
            (typeof(MegaCrit.Sts2.Core.GameActions.PlayCardAction), "ExecuteAction"),
            (typeof(MegaCrit.Sts2.Core.Nodes.Combat.NCardPlayQueue), "TweenAllToQueuePosition"),
            (typeof(MegaCrit.Sts2.Core.Nodes.Cards.NCard), "SetPreviewTarget"),
            (typeof(MegaCrit.Sts2.Core.Commands.Builders.AttackCommand), "Execute"),
            (typeof(MegaCrit.Sts2.Core.Commands.CardPileCmd), "AddDuringManualCardPlay"),
            (typeof(CardActionPatch), "PlayAction"),
            (typeof(CardActionPatch), "SetAnimationTriggerPrefix"),
            (typeof(MegaCrit.Sts2.Core.GameActions.GameAction), "Execute"),
            (typeof(MegaCrit.Sts2.Core.Combat.CombatState), "GetCreatureAsync"),
            (typeof(MegaCrit.Sts2.Core.Hooks.Hook), "BeforeCardPlayed"),
            (typeof(MegaCrit.Sts2.Core.Hooks.Hook), "AfterModifyingCardPlayCount"),
            (typeof(MegaCrit.Sts2.Core.Hooks.Hook), "BeforeAttack"),
            (typeof(MegaCrit.Sts2.Core.Hooks.Hook), "AfterEnergySpent"),
            (typeof(MegaCrit.Sts2.Core.Commands.CreatureCmd), "TriggerAnim"),
            (typeof(CardActionPatch), "EnterAttack"),
            (typeof(DaggerFlurryPatch), "Begin"),
            (typeof(DaggerFlurryPatch), "Capture"),
            (typeof(DaggerFlurryPatch), "ReadBeat"),
            (typeof(DaggerFlurryPatch), "Confirm")
        ];
        private static int nextMethod;
        private static void PrepareNext()
        {
            var (type, name) = FirstPlay[nextMethod++];
            long start = System.Diagnostics.Stopwatch.GetTimestamp();
            try
            {
                const System.Reflection.BindingFlags flags = System.Reflection.BindingFlags.Public |
                    System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.DeclaredOnly |
                    System.Reflection.BindingFlags.Static | System.Reflection.BindingFlags.Instance;
                var method = type.GetMethod(name, flags);
                if (method == null || method.ContainsGenericParameters || method.IsAbstract) return;
                var state = System.Reflection.CustomAttributeExtensions.GetCustomAttribute<System.Runtime.CompilerServices.AsyncStateMachineAttribute>(method)?.StateMachineType;
                if (state != null) method = state.GetMethod("MoveNext", flags);
                if (method == null || method.ContainsGenericParameters || method.IsAbstract) return;
                System.Runtime.CompilerServices.RuntimeHelpers.PrepareMethod(method.MethodHandle);
                if (Trace) GD.Print($"[GeminiSilent] First play prepared {type.Name}.{name} us={System.Diagnostics.Stopwatch.GetElapsedTime(start).TotalMicroseconds:F0}");
            }
            catch (Exception) { /* Missing or ambiguous methods stay on the usual JIT path. */ }
        }


        private static int firstDrawPass;
        private SubViewport EnsureViewport()
        {
            if (view != null) return view;
            view = new SubViewport {
                Size = new Vector2I(64,64), World2D = new World2D(), Disable3D = true,
                GuiDisableInput = true, Msaa2D = tree.Root.Msaa2D, UseHdr2D = tree.Root.UseHdr2D,
                RenderTargetUpdateMode = SubViewport.UpdateMode.Always
            };
            tree.Root.AddChild(view);
            return view;
        }

        private void Step()
        {
            try
            {
                // A fast start can queue the character load behind Common.
                // Spend no warm-up budget until the shared loader has yielded.
                if (StartupAssetsPatch.Busy)
                {
                    if (++deferred == 1 && Trace) GD.Print("[GeminiSilent] Deferring preparation during Common.");
                    if (run.IsCompleted || !Enabled || deferred > 1800 || !GodotObject.IsInstanceValid(game)
                        || !game.IsInsideTree() || !GodotObject.IsInstanceValid(tree)) Stop();
                    return;
                }
                if (deferred > 0 && ticks == 0 && Trace)
                    GD.Print($"[GeminiSilent] Common finished after {deferred} deferred ticks.");
                // FadeOut can resolve one render tick before the opaque overlay settles.
                ++ticks;
                if (coveredOnly && ticks <= 3 && !run.IsCompleted && !Covered(game)) return;
                // A slow character load can still be collecting the debuff material
                // at tick 240. Give an active solo pass up to 30 more two-tick
                // submissions, without keeping the transition or task alive.
                int tickLimit = !multiplayer && !coveredOnly && submitted > 0 ? 300 : 240;
                if (ticks > tickLimit || !Enabled || scope != Requested ||
                    run.IsCompleted || !GodotObject.IsInstanceValid(game) ||
                    !game.IsInsideTree() || !GodotObject.IsInstanceValid(tree) ||
                    (view != null && (!GodotObject.IsInstanceValid(view) || view.IsQueuedForDeletion() || !view.IsInsideTree())) ||
                    (coveredOnly ? !Covered(game) : NCombatRoom.Instance != null))
                {
                    Stop();
                    return;
                }
                // In a lobby the first few load ticks can precede the fade.
                // Wait for the opaque cover, but never await or extend loading.
                if (multiplayer)
                {
                    if (!Covered(game))
                    {
                        if (sawCover) Stop();
                        return;
                    }
                    sawCover = true;
                }
                // Never await or extend the native load task. Poll only while its existing window is open.
                CreatureVisualsPatch.PrewarmSkeletonResource();
                // Keep this separate from the native GPU particle budget. A work coupon
                // is tiny, draw-only and disappears after one draw; no combat actor is constructed.
                if (scope == Scope.Stage && firstDrawPass < 3 && (ticks & 1) != 0 && Covered(game))
                {
                    if (CreatureVisualsPatch.TryPrimeFirstDraw(EnsureViewport(), firstDrawPass))
                    { ++firstDrawPass; return; }
                }
                if (ticks % 2 != 0)
                {
                    // Use only the empty ticks between native particle passes.
                    if (stackPending)
                    {
                        stackPending = false;
                        PrimeStackFlash();
                        return;
                    }
                    if (iconPass == 3 && view != null)
                    {
                        // The first additive wave on a thrown knife uses a
                        // separate shader, even when the stage is disabled.
                        iconPass++;
                        try { PrimeCanvas(2); }
                        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Shiv preparation skipped: {ex.Message}"); }
                        return;
                    }
                    if (scope == Scope.Stage && iconPass is 4 or 5 && view != null)
                    {
                        try { PrimeCanvas(iconPass++ - 4); }
                        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Mist preparation skipped: {ex.Message}"); }
                        return;
                    }
                    if (iconPass == 2 && view != null)
                    {
                        iconPass++;
                        CollectCardEffects();
                        return;
                    }
                    if (scope == Scope.Stage && iconPass == 6 && view != null)
                    {
                        // Keep the script resident. Setup and hit creation still run only on impact.
                        iconPass++;
                        const string path = "res://gemini_silent/scripts/hakimi_poison_impact.gd";
                        if (ResourceLoader.Exists(path))
                            poisonImpact ??= ResourceLoader.Load<GDScript>(path);
                        return;
                    }
                    if (iconPass >= 4 && view != null && multiplayer && edgePass < 2)
                    {
                        try { PrimePartyEdge(edgePass++); }
                        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Party boundary skipped: {ex.Message}"); }
                        return;
                    }
                    if (iconPass >= 4 && view != null && trailPass < 3)
                    {
                        try { CardTrailPatch.PrepareMask(view, trailPass++); }
                        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Trail preparation skipped: {ex.Message}"); }
                        return;
                    }
                    // The two blades use the first Spine afterimage at 320 ms. Prime
                    // its Canvas polygon on a spare load tick, outside combat.
                    if (!ghostTried && !multiplayer && scope == Scope.Stage && iconPass >= 7 && view != null)
                    {
                        ghostTried = true;
                        try { PrimeCanvas(3); }
                        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Ghost preparation skipped: {ex.Message}"); }
                        return;
                    }
                    if (!foilTried && scope == Scope.Native && view != null && iconPass >= 4)
                    {
                        foilTried = true;
                        try { PrimeFoil(view); }
                        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Foil preparation skipped: {ex.Message}"); }
                        return;
                    }
                    if (!multiplayer && scope == Scope.Stage && iconPass >= 7 && visualPass < 5)
                    {
                        try
                        {
                            PoisonImpactPatch.PrepareVisual(visualPass++);
                            if (Trace) GD.Print($"[GeminiSilent] Poison visual ready pass={visualPass}.");
                        }
                        catch (Exception ex)
                        {
                            visualPass = 5;
                            if (Trace) GD.Print($"[GeminiSilent] Poison preparation skipped: {ex.GetType().Name}");
                        }
                        return;
                    }
                    // Only use an idle render slot during solo character loading.
                    if (iconPass >= 2 && !deathSampled && !multiplayer && scope == Scope.Stage &&
                        view != null && NCombatRoom.Instance == null &&
                        RunManager.Instance?.NetService?.Type == NetGameType.Singleplayer)
                    {
                        try { PrimeDissolve(); }
                        catch (Exception ex)
                        {
                            deathSampled = true;
                            if (Trace) GD.Print($"[GeminiSilent] Dissolve preparation skipped: {ex.GetType().Name}");
                        }
                    }
                    else if (iconPass >= 7 && !multiplayer && scope == Scope.Stage && view != null &&
                        nextMethod < FirstPlay.Length && NCombatRoom.Instance == null &&
                        RunManager.Instance?.NetService?.Type == NetGameType.Singleplayer &&
                        System.Runtime.CompilerServices.RuntimeFeature.IsDynamicCodeCompiled)
                        PrepareNext();
                    else if (openingPass < 3 && iconPass >= 7 && !multiplayer && scope == Scope.Stage &&
                        view != null && NCombatRoom.Instance == null &&
                        RunManager.Instance?.NetService?.Type == NetGameType.Singleplayer)
                        PrimeStageOpening(view, openingPass++);
                    else if (!liquidTried && openingPass == 3 && !multiplayer && scope == Scope.Stage &&
                        view != null && NCombatRoom.Instance == null &&
                        RunManager.Instance?.NetService?.Type == NetGameType.Singleplayer)
                    {
                        liquidTried = true;
                        try { PrimeLiquidOverlay(view); }
                        catch (Exception ex)
                        {
                            if (Trace) GD.Print($"[GeminiSilent] Liquid preparation skipped: {ex.GetType().Name}");
                        }
                    }
                    else if (liquidTried && !wardTried && !multiplayer && scope == Scope.Stage &&
                        view != null && NCombatRoom.Instance == null &&
                        RunManager.Instance?.NetService?.Type == NetGameType.Singleplayer)
                    {
                        wardTried = true;
                        try { PrimeWard(view); }
                        catch (Exception ex)
                        {
                            if (Trace) GD.Print($"[GeminiSilent] Defend prism skipped: {ex.GetType().Name}");
                        }
                    }
                    if (iconPass < 2 && view != null)
                    {
                        try { PowerIconWarmup.TryDraw(view, ++iconPass, Covered(game)); }
                        catch (Exception ex) { GD.PushWarning($"[GeminiSilent] Power icon preparation skipped: {ex.Message}"); }
                    }
                    return;
                }
                // Some cached materials arrive after the first scan, even in a solo run.
                // Limit any retry to the existing load pass, without forcing scene loads.
                // Late arrivals only. Stop polling when the ordinary load pass ends.
                if (!bluntQueued && !multiplayer && scope == Scope.Stage && view != null &&
                    NCombatRoom.Instance == null && RunManager.Instance?.NetService?.Type == NetGameType.Singleplayer &&
                    ResourceLoader.HasCached(BluntCore))
                {
                    bluntQueued = true;
                    int prior = todo.Count;
                    Collect(BluntCore);
                    if (Trace) GD.Print($"[GeminiSilent] Resident blunt core queued={todo.Count - prior} tick={ticks}.");
                }
                if (multiplayer && (!collectedPoison || !collectedExhaust)) CheckResidentEffects();
                else if (!multiplayer && !collectedExhaust && view != null && ticks % 8 == 0
                    && RunManager.Instance?.NetService?.Type == NetGameType.Singleplayer
                    && NCombatRoom.Instance == null && ResourceLoader.HasCached(Exhaust))
                    CheckResidentEffects();
                foreach (var path in scope == Scope.Stage ? Scenes : NativeBuff)
                {
                    if (!remaining.Contains(path) || !ResourceLoader.HasCached(path)) continue;
                    remaining.Remove(path);
                    Collect(path);
                }
                if (!todo.TryDequeue(out var item))
                {
                    if (remaining.Count == 0)
                    {
                        if (submitted > 0)
                        {
                            if (multiplayer)
                            {
                                if (collectedPoison && collectedExhaust) peerPrepared = scope;
                            }
                            else prepared = scope;
                        }
                        Stop();
                    }
                    return;
                }
                var target = EnsureViewport();
                var particles = new GpuParticles2D {
                    Emitting = false, Amount = 2, Material = item.paint, Texture = item.texture,
                    ProcessMaterial = item.kernel, Position = new Vector2(32,32), OneShot = true,
                    UseFixedSeed = true, Seed = 30, Explosiveness = 1f, Lifetime = 0.15,
                    VisibilityRect = new Rect2(-64,-64,128,128)
                };
                target.AddChild(particles);
                particles.Emitting = true;
                submitted++;
                if (Trace) GD.Print($"[GeminiSilent] Flask preparation frame={Engine.GetProcessFrames()} pass={submitted}");
            }
            catch (Exception ex)
            {
                Stop();
                GD.PushWarning($"[GeminiSilent] Particle preparation skipped: {ex.Message}");
            }
        }
    }
}

// This optional hook fails independently of the regular single-player path.
[HarmonyPatch(typeof(PreloadManager), nameof(PreloadManager.LoadRunAssets))]
internal static class CharacterLoadWarmupPatch
{
    [HarmonyPostfix]
    private static void AfterLoadStarted(Task __result)
    {
        try
        {
            // Give the covered solo path the first chance to own the session.
            if (__result == null || __result.IsCompleted) return;
            Callable.From(() =>
            {
                try { FlaskWarmupPatch.DuringCharacterLoad(__result); }
                catch (Exception e) { GD.PushWarning($"[GeminiSilent] Character load preparation skipped: {e.Message}"); }
            }).CallDeferred();
        }
        catch (Exception e) { GD.PushWarning($"[GeminiSilent] Character load preparation unavailable: {e.Message}"); }
    }
}
