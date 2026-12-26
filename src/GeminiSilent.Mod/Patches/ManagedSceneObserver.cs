using Godot;
using MegaCrit.Sts2.Core.Nodes.Combat;

namespace GeminiSilent.Patches;

/// <summary>
/// Gurio can suspend the provider's Harmony endpoints. Follow the nodes it creates,
/// not the manager's private patch list. Never replay host Ready or player actions.
/// </summary>
internal static class ManagedSceneObserver
{
    private static SceneTree? _tree;
    private static readonly HashSet<ulong> Pending = new();

    internal static void Start()
    {
        if (_tree != null || !SkinCompatGuard.UsesManagedScenes || Engine.GetMainLoop() is not SceneTree tree) return;
        _tree = tree;
        tree.NodeAdded += Queue;
        // A first selection can load our assembly with the menu or combat already open.
        Callable.From(() =>
        {
            if (_tree == tree) Visit(tree.Root);
        }).CallDeferred();
    }

    private static void Visit(Node node)
    {
        Queue(node);
        for (int i = 0, n = node.GetChildCount(); i < n; i++) Visit(node.GetChild(i));
    }

    private static void Queue(Node node)
    {
        if (_tree == null || !(node is NCreature || SceneCharacterPatch.IsManagedNode(node))) return;
        if (Pending.Add(node.GetInstanceId()) && Pending.Count == 1) Callable.From(Flush).CallDeferred();
    }

    private static void Flush()
    {
        if (_tree == null || Pending.Count == 0) return;
        var ids = Pending.ToArray();
        Pending.Clear();
        try
        {
            // Only mixed-player sessions can lose our hooks to another player's
            // scope. Leave a single-player preview or an unrelated hero alone.
            if (SceneCharacterPatch.LocalSilentInCoop() && SkinCompatGuard.ReconcileSelectedSession())
                CardClassHintPatch.RefreshManagedCards();
        }
        catch (Exception e) { GD.PushWarning($"[GeminiSilent] Co-op refresh skipped: {e.Message}"); }
        foreach (var id in ids)
        {
            try
            {
                if (GodotObject.InstanceFromId(id) is not Node node || !node.IsInsideTree() ||
                    node.IsQueuedForDeletion() || !node.IsNodeReady()) continue;
                if (node is NCreature actor) CreatureVisualsPatch.ObserveManagedActor(actor);
                else SceneCharacterPatch.RefreshAddedNode(node);
            }
            catch (Exception e) { GD.PushWarning($"[GeminiSilent] Managed node skipped: {e.Message}"); }
        }
    }

    internal static void Stop()
    {
        if (_tree != null) _tree.NodeAdded -= Queue;
        _tree = null;
        Pending.Clear();
    }
}
