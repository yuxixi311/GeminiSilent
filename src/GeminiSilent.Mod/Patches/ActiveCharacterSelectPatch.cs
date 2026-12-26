using Godot;
using HarmonyLib;
using MegaCrit.Sts2.addons.mega_text;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Models.Characters;
using MegaCrit.Sts2.Core.Models.Relics;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;

namespace GeminiSilent.Patches;

// SelectCharacter changes the lobby's player choice, SFX and animations. Never
// invoke it during a skin change. Only reconcile the already-rendered slots.
[HarmonyPatch(typeof(NCharacterSelectScreen))]
internal static class ActiveCharacterSelectPatch
{
    internal const string StockBackground = "res://scenes/screens/char_select/char_select_bg_silent.tscn";
    private static readonly System.Reflection.FieldInfo? Buttons = AccessTools.Field(typeof(NCharacterSelectScreen), "_charButtonContainer");
    private static readonly System.Reflection.FieldInfo? Selected = AccessTools.Field(typeof(NCharacterSelectScreen), "_selectedButton");
    private static readonly System.Reflection.FieldInfo? Background = AccessTools.Field(typeof(NCharacterSelectScreen), "_bgContainer");
    private static readonly System.Reflection.FieldInfo? Title = AccessTools.Field(typeof(NCharacterSelectScreen), "_name");
    private static readonly System.Reflection.FieldInfo? Description = AccessTools.Field(typeof(NCharacterSelectScreen), "_description");
    private static readonly System.Reflection.FieldInfo? Relic = AccessTools.Field(typeof(NCharacterSelectScreen), "_relicIcon");
    private static readonly System.Reflection.FieldInfo? Outline = AccessTools.Field(typeof(NCharacterSelectScreen), "_relicIconOutline");

    // The two hosts use different SelectCharacter signatures. _Ready also
    // tracks screens on which an external manager handles selection itself.
    [HarmonyPostfix, HarmonyPatch(nameof(NCharacterSelectScreen._Ready))]
    private static void Ready(NCharacterSelectScreen __instance) => SceneCharacterPatch.Track(__instance);

    [HarmonyPostfix, HarmonyPatch(nameof(NCharacterSelectScreen.SelectCharacter))]
    private static void SelectedCharacter(NCharacterSelectScreen __instance)
    {
        try
        {
            SceneCharacterPatch.Track(__instance);
            Refresh(__instance);
        }
        catch (Exception ex) { GD.PushWarning($"[{ModEntry.ModId}] Selection refresh skipped: {ex.Message}"); }
    }

    private static bool Live(Node? node) => node != null && GodotObject.IsInstanceValid(node) &&
        node.IsInsideTree() && !node.IsQueuedForDeletion();

    internal static void Refresh(NCharacterSelectScreen screen)
    {
        if (!Live(screen)) return;
        if (Buttons?.GetValue(screen) is Control buttons && Live(buttons))
            foreach (var child in buttons.GetChildren())
                if (child is NCharacterSelectButton button && Live(button) && button.Character is Silent silent)
                    CharacterUiPatch.RefreshSelectIcon(button.GetNodeOrNull<TextureRect>("%Icon")
                        ?? button.GetNodeOrNull<TextureRect>("MarginContainer/Mask/Icon"), silent, button.IsLocked);
        if (Selected?.GetValue(screen) is not NCharacterSelectButton selected || !Live(selected) ||
            selected.IsRandom || selected.Character is not Silent model) return;

        if (model.StartingRelics.FirstOrDefault() is RingOfTheSnake starter)
            RelicIconPatch.RefreshStarter(starter, Relic?.GetValue(screen) as TextureRect, Outline?.GetValue(screen) as TextureRect);
        if (selected.IsLocked) return;
        if (Title?.GetValue(screen) is MegaLabel title && Live(title) &&
            LocalizationPatch.KnownCharacterText(model.CharacterSelectTitle, title.Text))
        {
            var next = new LocString("characters", model.CharacterSelectTitle).GetFormattedText();
            if (next != title.Text) title.SetTextAutoSize(next);
        }
        if (Description?.GetValue(screen) is MegaRichTextLabel desc && Live(desc) &&
            LocalizationPatch.KnownCharacterText(model.CharacterSelectDesc, desc.Text))
        {
            var next = new LocString("characters", model.CharacterSelectDesc).GetFormattedText();
            if (next != desc.Text) desc.Text = next;
        }
        if (Background?.GetValue(screen) is Control host && Live(host))
            SyncBackground(host, model);
    }

    private static void SyncBackground(Control host, Silent model)
    {
        bool enabled = SceneCharacterPatch.IsSceneReplacementEnabled();
        var old = host.GetNodeOrNull<Node>(model.Id.Entry + "_bg");
        var ours = SceneCharacterPatch.CharSelectBgScenePath;
        if (!Live(old) || old!.GetParent() != host ||
            (enabled ? !SkinCompatGuard.IsManagedStockPath(old.SceneFilePath, StockBackground) : old.SceneFilePath != ours)) return;
        var path = model.CharacterSelectBg;
        if (enabled)
        {
            // Some managers filter the path getter and replay only the display callback.
            if (path != ours && !SkinCompatGuard.IsManagedStockPath(path, StockBackground)) return;
            path = ours;
        }
        if (path == old.SceneFilePath || !ResourceLoader.Exists(path) ||
            ResourceLoader.Load<PackedScene>(path) is not { } scene || !scene.CanInstantiate()) return;
        var fresh = scene.Instantiate();
        if (!Live(host) || !Live(old) || old.GetParent() != host ||
            enabled != SceneCharacterPatch.IsSceneReplacementEnabled())
        {
            fresh.QueueFree();
            return;
        }
        var index = old.GetIndex();
        fresh.Name = old.Name;
        host.RemoveChild(old);
        host.AddChild(fresh);
        if (Live(fresh) && fresh.GetParent() == host)
        {
            host.MoveChild(fresh, index);
            if (GodotObject.IsInstanceValid(old)) old.QueueFree();
        }
        else if (Live(host) && GodotObject.IsInstanceValid(old) && old.GetParent() == null)
        {
            host.AddChild(old);
            host.MoveChild(old, index);
            if (GodotObject.IsInstanceValid(fresh)) fresh.QueueFree();
        }
    }
}
