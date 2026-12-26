using System;
using System.Collections.Generic;
using System.Reflection;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Creatures;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Nodes.Combat;
using MegaCrit.Sts2.Core.Nodes.Rooms;

namespace GeminiSilent.Patches;

/// <summary>
/// 战斗角色视觉替换、联机归属隔离与 HakimiDirector 生命周期管理（"affects_gameplay": false）：
/// 1. 在 NCreature._Ready 的 [HarmonyPrefix] 中，赶在 STS2 构建 _spineAnimator 之前优先替换 Silent 的 skeleton_data_res；
/// 2. 在 [HarmonyPostfix] 中兜底补替、挂载 HakimiDirector、同步画质档位与 Module B-3 演出选项，并对已有初始能力立即执行一次持久光环同步；
/// 3. 提供共享只读辅助方法（IsEligibleLocalSilent / TryFindDirector / TryFindLocalSilentDirector / RefreshCinemaOptions），
///    供 CardActionPatch 与 PowerStatusSyncPatch 复用，严守 LocalPlayerOnly、try/catch 与 GodotObject.IsInstanceValid 铁律。
/// </summary>
[HarmonyPatch(typeof(NCreature), nameof(NCreature._Ready))]
public static class CreatureVisualsPatch
{
    public const string SkelDataResPath = "res://gemini_silent/skeleton/hakimi_skel_data.tres";
    public const string DirectorScriptPath = "res://gemini_silent/scripts/hakimi_director.gd";

    // A .tres is a small manifest; its 43.5 MB Spine JSON and atlas pages are the heavy dependency.
    // Godot calls below are initiated on the Godot thread. Do not start an independent .NET worker.
    private static Resource? _cachedSkeleton;
    private static GDScript? _cachedDirector;
    private static bool _skeletonRequested, _directorRequested, _closing;
    // These scripts pull in the signed stage/wardrobe art. Load them serially in spare
    // ticks rather than synchronously parsing the stage and all its imports during Ready.
    private static readonly string[] StagePaths =
    [
        "res://gemini_silent/scripts/hakimi_cinema_stage_vfx.gd",
        "res://gemini_silent/scripts/hakimi_cinema_auras.gd",
        "res://gemini_silent/scripts/hakimi_cinema_fullscreen_ult.gd",
    ];
    private static readonly GDScript?[] StageTemplates = new GDScript?[StagePaths.Length];
    private static readonly bool[] StageTickets = new bool[StagePaths.Length];
    private static int _nextStage;
    private const string WatchedMeta = "_gs_skin_resource_watch";
    private const string OriginalRigMeta = "_gs_vanilla_combat_rig";
    private const string OwnedDirectorMeta = "_gs_owned_director";
    private const string SkinActors = "_gs_silent_combat_actors";
    private static SceneTree? _skinTree;
    private static ulong _nextSelectionCheck;
    private static bool _otherSkinSelected;

    private static void Request<T>(string path, ref bool pending, ref T? slot) where T : Resource
    {
        if (GodotObject.IsInstanceValid(slot)) return;
        if (!pending)
        {
            if (!ResourceLoader.Exists(path)) return;
            // Both resources may already be resident. Obtain a strong reference even in that case.
            if (ResourceLoader.HasCached(path) && ResourceLoader.GetCachedRef(path) is T resident)
            { slot = resident; return; }
            pending = ResourceLoader.LoadThreadedRequest(path, "", false) == Error.Ok;
            return;
        }
        var status = ResourceLoader.LoadThreadedGetStatus(path);
        if (status == ResourceLoader.ThreadLoadStatus.Loaded || status == ResourceLoader.ThreadLoadStatus.Failed)
        {
            slot = ResourceLoader.LoadThreadedGet(path) as T;
            pending = false;
        }
    }

    public static void PrewarmSkeletonResource()
    {
        if (_closing || !GeminiSilentConfig.PresentationEnabled || !GeminiSilentConfig.EnableSkeleton) return;
        Request(SkelDataResPath, ref _skeletonRequested, ref _cachedSkeleton);
        Request(DirectorScriptPath, ref _directorRequested, ref _cachedDirector);
        if (_nextStage < StagePaths.Length && GodotObject.IsInstanceValid(_cachedDirector))
        {
            int i = _nextStage;
            if (!StageTickets[i] && !ResourceLoader.Exists(StagePaths[i])) { ++_nextStage; return; }
            Request(StagePaths[i], ref StageTickets[i], ref StageTemplates[i]);
            if (GodotObject.IsInstanceValid(StageTemplates[i])) ++_nextStage;
        }
    }

    internal static bool TryPrimeFirstDraw(SubViewport view, int pass)
    {
        // Do not synchronously compile/load a script just for the warm-up.
        if (!GodotObject.IsInstanceValid(_cachedDirector) || !_cachedDirector!.HasMethod("prime_first_draw")) return false;
        _cachedDirector.Call("prime_first_draw", view, pass).Dispose();
        return true;
    }

    private static T? OnDemand<T>(string path, ref bool pending, ref T? slot) where T : Resource
    {
        if (_closing) return null;
        if (GodotObject.IsInstanceValid(slot)) return slot;
        if (!ResourceLoader.Exists(path)) return null;
        // Only the first real consumer can wait for an unfinished load. Never wait in the load window.
        if (pending)
        {
            try { slot = ResourceLoader.LoadThreadedGet(path) as T; }
            finally { pending = false; }
        }
        return slot ??= ResourceLoader.Load<T>(path);
    }

    public static void DisposeCachedResources()
    {
        if (_closing) return;
        _closing = true;
        StopSkinWatch();
        try { FlaskWarmupPatch.DisposeCachedResources(); }
        finally
        {
            // Consume outstanding ResourceLoader tickets (including early quit before first combat).
            if (_skeletonRequested) _cachedSkeleton = ResourceLoader.LoadThreadedGet(SkelDataResPath);
            if (_directorRequested) _cachedDirector = ResourceLoader.LoadThreadedGet(DirectorScriptPath) as GDScript;
            _skeletonRequested = _directorRequested = false;
            if (GodotObject.IsInstanceValid(_cachedDirector) && _cachedDirector!.HasMethod("dispose_shared_resources"))
                _cachedDirector.Call("dispose_shared_resources").Dispose();
            for (int i = 0; i < StagePaths.Length; ++i)
            {
                if (StageTickets[i]) ResourceLoader.LoadThreadedGet(StagePaths[i]);
                StageTickets[i] = false;
                StageTemplates[i] = null;
            }
            ActiveDirectors.Clear();
            _cachedDirector = null;
            _cachedSkeleton = null;
        }
    }

    // Vanilla silent.skel height=980.38 * 0.29 = 284.3px; Hakimi height=840.0 * (0.29 * 1.16) = 282.6px (~0.6% match).
    public const float CombatVisualScaleMultiplier = 1.16f;
    private static readonly StringName OriginalVisualScaleMeta = new("_gemini_silent_orig_scale");
    internal static readonly StringName HakimiVisualAppliedMeta = new("_gemini_silent_hakimi_applied");

    private static readonly List<(WeakReference<Node> DirectorRef, bool IsRemote)> ActiveDirectors = new();

    private static readonly FieldInfo? RemotePlayerField =
        AccessTools.Field(typeof(NCreature), "_isRemotePlayerOrPet");

    public static void RegisterDirector(Node director, bool isRemote = false)
    {
        if (!GodotObject.IsInstanceValid(director)) return;
        PruneDirectors();
        for (int i = 0; i < ActiveDirectors.Count; i++)
        {
            if (ActiveDirectors[i].DirectorRef.TryGetTarget(out var existing) && ReferenceEquals(existing, director))
            {
                ActiveDirectors[i] = (ActiveDirectors[i].DirectorRef, isRemote);
                return;
            }
        }
        ActiveDirectors.Add((new WeakReference<Node>(director), isRemote));
    }

    // Teammate skins may be enabled, but the local finisher / cut-in must never use their card plays.
    internal static bool IsLocalSilentOwner(Player? player) =>
        player?.Character is Silent && LocalContext.NetId.HasValue && LocalContext.IsMe(player);

    internal static bool IsEligibleSilentPlayer(Player? player)
    {
        try
        {
            if (player?.Character is not Silent) return false;
            if (!GeminiSilentConfig.ReplaceTeammateSilent && !LocalContext.IsMe(player)) return false;
            return true;
        }
        catch
        {
            return false;
        }
    }

    public static bool IsEligibleLocalSilent(Creature? creature)
    {
        try
        {
            return creature?.Player != null && IsEligibleSilentPlayer(creature.Player);
        }
        catch
        {
            return false;
        }
    }

    internal static bool OwnsDirector(Node? node) => node != null && GodotObject.IsInstanceValid(node)
        && !node.IsQueuedForDeletion() && node.HasMeta(OwnedDirectorMeta);

    public static Node? TryFindDirector(NCreature? creatureNode)
    {
        try
        {
            if (creatureNode == null || !GodotObject.IsInstanceValid(creatureNode)) return null;
            var visuals = creatureNode.Visuals;
            if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return null;
            var dir = visuals.GetNodeOrNull<Node>("HakimiDirector");
            return OwnsDirector(dir) ? dir : null;
        }
        catch
        {
            return null;
        }
    }

    public static Node? TryFindLocalSilentDirector(Creature? creature)
    {
        try
        {
            if (!IsEligibleLocalSilent(creature)) return null;
            var combatRoom = NCombatRoom.Instance;
            if (combatRoom == null || !GodotObject.IsInstanceValid(combatRoom)) return null;
            var creatureNode = combatRoom.GetCreatureNode(creature!);
            return TryFindDirector(creatureNode);
        }
        catch
        {
            return null;
        }
    }

    // Card dispatch may run in the same stack as AddChild or a rig hand-back.
    // The deferred skin observer has not yet restored the director at that point.
    // Repair only a tracked, live actor on this path. Other lookups stay read-only.
    internal static Node? PrepareCardDirector(NCreature? actor)
    {
        if (_closing || actor == null || !GodotObject.IsInstanceValid(actor) ||
            !actor.IsInsideTree() || actor.IsQueuedForDeletion() || !actor.IsInGroup(SkinActors) ||
            actor.Entity?.IsAlive != true || !IsEligibleLocalSilent(actor.Entity)) return null;
        return ReconcileSkin(actor, validateBinding: true);
    }

    public static void ApplyCinemaOptions(Node director, bool isRemote = false)
    {
        if (!GodotObject.IsInstanceValid(director)) return;
        try
        {
            if (director.HasMethod("set_cinema_options"))
            {
                // Keep Space-3 fullscreen ultimate strictly local so a teammate's card play never hijacks our viewport.
                director.Call(
                    "set_cinema_options",
                    !isRemote && GeminiSilentConfig.EnableFullScreenFinisherEffects,
                    GeminiSilentConfig.EnablePersistentStatusAuras,
                    GeminiSilentConfig.EnableExtendedCombatVfx);
            }
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Director cinema options sync skipped: {ex.Message}");
        }
    }

    public static void RefreshQualityTier()
    {
        int tier = (int)GeminiSilentConfig.EffectQuality;
        PruneDirectors();
        foreach (var (wr, _) in ActiveDirectors)
        {
            if (wr.TryGetTarget(out var dir) && GodotObject.IsInstanceValid(dir))
            {
                try
                {
                    dir.Call("set_quality_tier", tier);
                }
                catch (Exception ex)
                {
                    GD.PushWarning($"[{ModEntry.ModId}] Director quality_tier hot-refresh skipped: {ex.Message}");
                }
            }
        }
    }

    public static void RefreshCinemaOptions()
    {
        // A setting can make a previously unskinned teammate eligible. Resolve
        // ownership before walking the list that attaching a director mutates.
        RefreshCombatSkins();
        PruneDirectors();
        foreach (var (wr, isRemote) in ActiveDirectors)
        {
            if (wr.TryGetTarget(out var dir) && GodotObject.IsInstanceValid(dir))
            {
                ApplyCinemaOptions(dir, isRemote);
            }
        }

        // Re-sync or clear active persistent status auras in live combat when toggles change
        PowerStatusSyncPatch.RefreshActiveCombatLocalSilentPowers();
    }

    private static void PruneDirectors()
    {
        for (int i = ActiveDirectors.Count - 1; i >= 0; i--)
        {
            if (!ActiveDirectors[i].DirectorRef.TryGetTarget(out var dir) || !GodotObject.IsInstanceValid(dir)
                || dir.IsQueuedForDeletion())
            {
                ActiveDirectors.RemoveAt(i);
            }
        }
    }

    private static bool IsRemoteTeammate(NCreature creature)
    {
        // Primary check: LocalContext.IsMe works reliably in ReadyPrefix BEFORE NCreature._Ready sets _isRemotePlayerOrPet
        try
        {
            var entity = creature.Entity;
            if (entity != null)
            {
                if (entity.IsPlayer)
                {
                    return !LocalContext.IsMe(entity);
                }
                if (entity.PetOwner != null)
                {
                    return !LocalContext.IsMe(entity.PetOwner);
                }
            }
        }
        catch
        {
            // Fall through to cached field fallback
        }

        try
        {
            if (RemotePlayerField != null && RemotePlayerField.GetValue(creature) is bool isRemote)
            {
                return isRemote;
            }
        }
        catch
        {
            // Safe fallback
        }
        return false;
    }

    private static bool IsSilentCreature(NCreature creature)
    {
        try
        {
            var entity = creature.Entity;
            if (entity?.Player?.Character is Silent) return true;
        }
        catch
        {
            // Fallback check by visuals scene name
        }

        try
        {
            var visuals = creature.Visuals;
            return visuals != null
                   && GodotObject.IsInstanceValid(visuals)
                   && visuals.Name.ToString().Equals("Silent", StringComparison.OrdinalIgnoreCase);
        }
        catch
        {
            return false;
        }
    }

    private static void ApplyCombatScaleCalibration(Node spineNode)
    {
        if (spineNode is not Node2D spine2D || !GodotObject.IsInstanceValid(spine2D)) return;

        // Snapshot original vanilla Visuals scale once so repeated Prefix/Postfix calls NEVER double-multiply!
        if (!spine2D.HasMeta(OriginalVisualScaleMeta))
        {
            spine2D.SetMeta(OriginalVisualScaleMeta, spine2D.Scale);
        }

        var origScale = spine2D.GetMeta(OriginalVisualScaleMeta).AsVector2();
        if (origScale != Vector2.Zero)
        {
            spine2D.Scale = origScale * CombatVisualScaleMultiplier;
        }
    }

    internal static void ObserveManagedActor(NCreature actor)
    {
        if (_closing || !IsSilentCreature(actor)) return;
        TrackActor(actor);
        if (actor.Visuals?.GetNodeOrNull<Node>("Visuals") is { } spine) WatchSkin(actor, spine);
        ReconcileSkin(actor, validateBinding: true);
    }

    private static void TrackActor(NCreature actor)
    {
        if (!actor.IsInsideTree() || actor.IsQueuedForDeletion()) return;
        if (!actor.IsInGroup(SkinActors))
        {
            actor.AddToGroup(SkinActors);
            // Group membership survives detaching a node. _Ready does not run
            // a second time, but the director has already torn down its layers.
            ulong id = actor.GetInstanceId();
            actor.Connect("tree_entered", Callable.From(() =>
            {
                if (!_closing && GodotObject.InstanceFromId(id) is NCreature n)
                    ReconcileSkin(n, validateBinding: true);
            }), (uint)GodotObject.ConnectFlags.Deferred);
        }
        if (_skinTree != null || Engine.GetMainLoop() is not SceneTree tree) return;
        // The tree owns membership, including Silent actors initially excluded
        // by settings. No strong actor reference survives a room change.
        _skinTree = tree;
        _otherSkinSelected = SkinCompatGuard.HasExplicitForeignSelection();
        _nextSelectionCheck = Time.GetTicksMsec() + 250;
        tree.ProcessFrame += CheckSkinSelection;
    }

    private static void StopSkinWatch()
    {
        if (_skinTree is { } tree) tree.ProcessFrame -= CheckSkinSelection;
        _skinTree = null;
    }

    private static void CheckSkinSelection()
    {
        // Some managers publish a selection without exchanging the rig.
        // Sample once per scene, not per actor, and never from a loader thread.
        if (_closing || _skinTree is not { } tree) return;
        ulong now = Time.GetTicksMsec();
        if (now < _nextSelectionCheck) return;
        _nextSelectionCheck = now + 250;
        if (!tree.HasGroup(SkinActors)) { StopSkinWatch(); return; }
        bool selected = SkinCompatGuard.HasExplicitForeignSelection();
        if (selected == _otherSkinSelected) return;
        _otherSkinSelected = selected;
        RefreshCombatSkins();
    }

    private static void RefreshCombatSkins()
    {
        if (_closing || _skinTree is not { } tree) return;
        foreach (var node in tree.GetNodesInGroup(SkinActors))
            if (node is NCreature creature) ReconcileSkin(creature);
    }

    private static bool CanUseSkin(NCreature creature, NCreatureVisuals visuals, Node spine, bool remote)
    {
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton ||
            (!remote && !GeminiSilentConfig.PresentationEnabled) ||
            (remote && (GeminiSilentConfig.LocalPlayerOnly ||
                (creature.Entity?.Player ?? creature.Entity?.PetOwner) is not { } player ||
                !SkinCompatGuard.AllowsTeammate(player.Character, player)))) return false;
        if (SkinCompatGuard.ShouldYield(spine, remoteOwner: remote)) return false;
        var existing = visuals.GetNodeOrNull<Node>("HakimiDirector");
        return existing == null || existing.HasMeta(OwnedDirectorMeta);
    }

    private static Node? ReconcileSkin(NCreature creature, bool spineInvalidated = false, bool validateBinding = false)
    {
        try
        {
            if (_closing || !GodotObject.IsInstanceValid(creature) || !creature.IsInsideTree() ||
                creature.IsQueuedForDeletion() || !IsSilentCreature(creature)) return null;
            if (validateBinding && _skinTree == null) TrackActor(creature);
            var visuals = creature.Visuals;
            if (visuals == null || !GodotObject.IsInstanceValid(visuals) || visuals.IsQueuedForDeletion()) return null;
            var body = visuals.GetNodeOrNull<Node>("Visuals");
            if (body == null || !body.IsInsideTree() || body.IsQueuedForDeletion()) return null;
            if (!CanUseSkin(creature, visuals, body, IsRemoteTeammate(creature))) { YieldSkin(visuals, body); return null; }
            var director = TryFindDirector(creature);
            if (validateBinding && director != null)
            {
                // AddChild emits child_entered_tree before Ready and setup_director.
                // A synchronous listener must not tear down the node we're installing.
                if (!director.IsNodeReady()) return null;
                // A settings callback may have already replaced the director.
                // Only discard an owned script that really ran _exit_tree.
                using var owner = director.Get("_visuals");
                if (!GodotObject.IsInstanceValid(owner.AsGodotObject()))
                {
                    director.QueueFree();
                    visuals.RemoveChild(director);
                    director = null;
                }
                else if (!ReferenceEquals(owner.AsGodotObject(), visuals) || !director.IsInsideTree()) return null;
            }
            using var res = body.Get("skeleton_data_res");
            if (!GodotObject.IsInstanceValid(res.AsGodotObject())) return null;
            if (_cachedSkeleton != null && ReferenceEquals(res.AsGodotObject(), _cachedSkeleton)
                && visuals.HasMeta(HakimiVisualAppliedMeta) && director != null)
            {
                // A repeated assignment of the same resource recreates Spine's
                // native state. Never restart a live track or poll it per frame.
                if (spineInvalidated && creature.Entity?.IsAlive == true) TryRefreshIdleAnimation(visuals);
                return director;
            }
            ReadyPostfix(creature, false);
            using var restored = body.Get("skeleton_data_res");
            return _cachedSkeleton != null && ReferenceEquals(restored.AsGodotObject(), _cachedSkeleton)
                && visuals.HasMeta(HakimiVisualAppliedMeta) ? TryFindDirector(creature) : null;
        }
        catch (Exception e) { GD.PushWarning($"[GeminiSilent] Combat skin change skipped: {e.Message}"); }
        return null;
    }

    // The Spine extension invalidates its wrappers when its skeleton resource is exchanged.
    // Defer the reconciliation until the new animation state exists, and retain no actor in a static list.
    private static void WatchSkin(NCreature creature, Node spine)
    {
        const string signal = "_internal_spine_objects_invalidated";
        if (spine.HasMeta(WatchedMeta) || !spine.HasSignal(signal)) return;
        ulong id = creature.GetInstanceId();
        var cb = Callable.From(() =>
        {
            if (!_closing && GodotObject.InstanceFromId(id) is NCreature n) ReconcileSkin(n, spineInvalidated: true);
        });
        if (spine.Connect(signal, cb, (uint)GodotObject.ConnectFlags.Deferred) == Error.Ok)
            spine.SetMeta(WatchedMeta, true);
    }

    private static void YieldSkin(NCreatureVisuals visuals, Node spine)
    {
        var dir = visuals.GetNodeOrNull<Node>("HakimiDirector");
        if (dir != null && dir.HasMeta(OwnedDirectorMeta))
        {
            dir.QueueFree();
            visuals.RemoveChild(dir); // immediate material and layer teardown before the next draw
        }
        if (!visuals.HasMeta(HakimiVisualAppliedMeta)) return;
        visuals.RemoveMeta(HakimiVisualAppliedMeta);
        if (spine is Node2D n && n.HasMeta(OriginalVisualScaleMeta))
        {
            using var scale = n.GetMeta(OriginalVisualScaleMeta);
            var original = scale.AsVector2();
            if (n.Scale.IsEqualApprox(original * CombatVisualScaleMultiplier)) n.Scale = original;
            n.RemoveMeta(OriginalVisualScaleMeta);
        }
        if (spine.HasMeta(OriginalRigMeta))
        {
            using var current = spine.Get("skeleton_data_res");
            using var original = spine.GetMeta(OriginalRigMeta);
            spine.RemoveMeta(OriginalRigMeta);
            if (GodotObject.IsInstanceValid(_cachedSkeleton) && ReferenceEquals(current.AsGodotObject(), _cachedSkeleton))
            {
                spine.Set("skeleton_data_res", original);
                TryRefreshIdleAnimation(visuals);
            }
        }
    }

    private static bool TryApplyHakimiSkeleton(NCreature creature, bool isRemote, string stage, out bool alreadyApplied)
    {
        alreadyApplied = false;
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton) return false;
        if (!ResourceLoader.Exists(SkelDataResPath)) return false;

        NCreatureVisuals? visuals = null;
        try
        {
            visuals = creature.Visuals;
        }
        catch
        {
            return false;
        }

        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return false;

        try
        {
            var spineNode = visuals.GetNodeOrNull<Node>("Visuals");
            if (spineNode == null || !GodotObject.IsInstanceValid(spineNode)) return false;

            WatchSkin(creature, spineNode);
            if (!CanUseSkin(creature, visuals, spineNode, isRemote)) { YieldSkin(visuals, spineNode); return false; }
            // Wait for the host's real rig. WatchSkin will retry on assignment.
            // Taking over an empty slot would leave nothing to restore on disable.
            using var prior = spineNode.Get("skeleton_data_res");
            var current = prior.AsGodotObject();
            if (!GodotObject.IsInstanceValid(current)) return false;
            var skelData = OnDemand(SkelDataResPath, ref _skeletonRequested, ref _cachedSkeleton);
            if (skelData == null || !GodotObject.IsInstanceValid(skelData)) return false;

            if (ReferenceEquals(current, skelData))
            {
                ApplyCombatScaleCalibration(spineNode);
                visuals.SetMeta(HakimiVisualAppliedMeta, true);
                alreadyApplied = true;
                return true;
            }

            if (!spineNode.HasMeta(OriginalRigMeta)) spineNode.SetMeta(OriginalRigMeta, prior);
            spineNode.Set("skeleton_data_res", skelData);
            ApplyCombatScaleCalibration(spineNode);
            visuals.SetMeta(HakimiVisualAppliedMeta, true);
            GD.Print($"[{ModEntry.ModId}] Applied Hakimi Spine 4.2.43 skeleton to Silent creature ({stage}, remote={isRemote}).");
            return true;
        }
        catch (Exception ex)
        {
            GD.PushError($"[{ModEntry.ModId}] Failed applying Hakimi skeleton ({stage}): {ex}");
            return false;
        }
    }

    private static void TryRefreshIdleAnimation(NCreatureVisuals visuals)
    {
        if (!GodotObject.IsInstanceValid(visuals)) return;
        try
        {
            var spineBody = visuals.SpineBody;
            if (spineBody == null) return;
            if (!spineBody.HasAnimation("idle_loop")) return;

            // Spine owns the animation state. Only the temporary track wrapper
            // is ours to dispose.
            var animState = spineBody.TryGetAnimationState();
            if (animState == null) return;
            using var current = animState.GetCurrent(0);
            if (current == null) animState.SetAnimation("idle_loop", true, 0);
        }
        catch (Exception ex)
        {
            GD.PushWarning($"[{ModEntry.ModId}] Safe idle_loop refresh skipped: {ex.Message}");
        }
    }

    [HarmonyPrefix]
    public static void ReadyPrefix(NCreature __instance, out bool __state)
    {
        __state = false;
        if (!GeminiSilentConfig.EnableMod || !GeminiSilentConfig.EnableSkeleton) return;
        if (!GodotObject.IsInstanceValid(__instance)) return;
        if (!IsSilentCreature(__instance)) return;

        bool isRemote = IsRemoteTeammate(__instance);
        if (GeminiSilentConfig.LocalPlayerOnly && isRemote) return;

        __state = TryApplyHakimiSkeleton(__instance, isRemote, "Prefix", out _);
    }

    [HarmonyPostfix]
    public static void ReadyPostfix(NCreature __instance, bool __state)
    {
        if (_closing) return;
        if (!GodotObject.IsInstanceValid(__instance)) return;
        if (!IsSilentCreature(__instance)) return;

        bool isRemote = IsRemoteTeammate(__instance);

        var visuals = __instance.Visuals;
        if (visuals == null || !GodotObject.IsInstanceValid(visuals)) return;

        var body = visuals.GetNodeOrNull<Node>("Visuals");
        if (body == null || !GodotObject.IsInstanceValid(body)) return;
        TrackActor(__instance);
        WatchSkin(__instance, body);
        if (!CanUseSkin(__instance, visuals, body, isRemote)) { YieldSkin(visuals, body); return; }

        // Postfix fallback if Visuals was not yet ready during Prefix
        if (GeminiSilentConfig.EnableSkeleton && !__state)
        {
            bool appliedInPostfix = TryApplyHakimiSkeleton(__instance, isRemote, "PostfixFallback", out bool alreadyApplied);
            if (appliedInPostfix && !alreadyApplied)
            {
                TryRefreshIdleAnimation(visuals);
            }
        }

        // Attach GDScript director for every eligible Hakimi rig (local + co-op teammates when ReplaceTeammateSilent is on).
        // Remote teammates get rim-light, card animations, and status auras, with Space-3 fullscreen ultimate locked off.
        if (GeminiSilentConfig.EnableSkeleton && visuals.HasMeta(HakimiVisualAppliedMeta) && ResourceLoader.Exists(DirectorScriptPath))
        {
            try
            {
                Node? director = visuals.GetNodeOrNull<Node>("HakimiDirector");
                if (director == null || !GodotObject.IsInstanceValid(director))
                {
                    var script = OnDemand(DirectorScriptPath, ref _directorRequested, ref _cachedDirector);
                    if (script != null && GodotObject.IsInstanceValid(script))
                    {
                        director = new Node { Name = "HakimiDirector" };
                        director.SetMeta(OwnedDirectorMeta, true);
                        director.SetScript(script);
                        visuals.AddChild(director);
                        director.Call("setup_director", visuals, (int)GeminiSilentConfig.EffectQuality);
                        ApplyCinemaOptions(director, isRemote);
                        RegisterDirector(director, isRemote);
                    }
                }
                else
                {
                    ApplyCinemaOptions(director, isRemote);
                    RegisterDirector(director, isRemote);
                }

                // Initial power sync for mid-combat reloads or start-of-combat relic powers
                var entity = __instance.Entity;
                if (director != null && GodotObject.IsInstanceValid(director) && entity != null && entity.Powers.Count > 0)
                {
                    PowerStatusSyncPatch.SyncCreaturePowers(entity, director);
                }
            }
            catch (Exception ex)
            {
                GD.PushError($"[{ModEntry.ModId}] Failed attaching HakimiDirector: {ex}");
            }
        }
    }
}
