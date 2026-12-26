using System;
using System.Collections.Generic;
using Godot;
using HarmonyLib;
using MegaCrit.Sts2.Core.Entities.Cards;
using MegaCrit.Sts2.Core.Entities.UI;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.CardPools;
using MegaCrit.Sts2.Core.Nodes.Cards;

namespace GeminiSilent.Patches;

/// <summary>Optional visual-only B3 inlay. The host still draws and localizes every type label.</summary>
[HarmonyPatch]
public static class CardClassHintPatch
{
    internal enum Hint { Attack, Power, Poison, Block, Utility }
    private enum Part { Outer, Plaque, Portrait }
    internal const string FrameShader = "res://gemini_silent/shaders/hakimi_card_b3_frame.gdshader";
    internal const string BorderShader = "res://gemini_silent/shaders/hakimi_card_portrait_border_b3.gdshader";
    private const string Tracked = "gemini_silent_b3_cards";
    private const string VisibleHints = "gemini_silent_b3_hinted";
    private const string Inlay = "GeminiSilentB3Inlay";
    private const string InlayOwner = "_gs_hint_overlay";
    private const string Original = "gemini_silent_b3_prior_plaque";
    private const string LabelTinted = "gemini_silent_b3_label_tinted";
    private const string PriorLabelColor = "gemini_silent_b3_prior_font_color";
    private const string FontColor = "font_color";
    private static readonly Color ReadableLabelColor = new(1f, 0.975f, 0.94f, 1f);
    private const string BorrowedFrame = "gemini_silent_b3_shiv_frame";
    private const string PriorFrame = "gemini_silent_b3_prior_shiv_frame";
    private static readonly string[] Glow = { "f46492", "ffd264", "45e696", "5cd2ff", "b482ff" };
    private static readonly string[] Jewel = { "6e2440", "503c14", "174a32", "1d4b6e", "432a6b" };
    private readonly record struct Key(Part Part, Hint Class, Rect2 Region, Vector2 Scale);
    private static readonly Dictionary<Key, ShaderMaterial> Materials = new();
    private static readonly HashSet<ulong> Owned = new();
    private static Shader? frameShader, borderShader;
    private static bool missingFrame, missingBorder, warned;
    private static ulong clockTree, lastTick;
    private static float phase;
    private static bool? lastArtEnabled, lastIconsEnabled;

    // CardType is authoritative even when a card's ID or vars also match a skill.
    internal static Hint Classify(CardType type, string? key, bool hasBlock)
    {
        if (type == CardType.Attack) return Hint.Attack;
        if (type == CardType.Power) return Hint.Power;
        return key?.ToLowerInvariant() switch
        {
            "deadly_poison" or "bouncing_flask" or "bubble_bubble" or "corrosive_wave"
                or "haze" or "outbreak" or "snakebite" or "concoct" => Hint.Poison,
            "defend_silent" or "backflip" or "blur" or "cloak_and_dagger" or "deflect"
                or "dodge_and_roll" or "escape_plan" or "hand_trick" or "leg_sweep"
                or "mirage" or "shadowmeld" or "survivor" or "untouchable" => Hint.Block,
            _ => hasBlock ? Hint.Block : Hint.Utility
        };
    }

    [HarmonyPostfix, HarmonyPatch(typeof(NCard), "Reload")]
    private static void Reloaded(NCard __instance, bool __runOriginal)
    {
        if (__runOriginal) Sync(__instance, false);
    }

    [HarmonyPostfix, HarmonyPatch(typeof(NCard), nameof(NCard.UpdateVisuals))]
    private static void Updated(NCard __instance, bool __runOriginal)
    {
        if (__runOriginal) Sync(__instance, false);
    }

    [HarmonyPrefix, HarmonyPatch(typeof(NCard), nameof(NCard.OnFreedToPool))]
    private static void Returning(NCard __instance)
    {
        try { Remove(__instance); Leave(__instance, Tracked); }
        catch (Exception ex) { Warn(ex); }
    }

    private static bool Live(GodotObject? obj) => obj != null && GodotObject.IsInstanceValid(obj);
    private static void Join(Node n, string group) { if (!n.IsInGroup(group)) n.AddToGroup(group); }
    private static void Leave(Node n, string group) { if (n.IsInGroup(group)) n.RemoveFromGroup(group); }
    private static void Warn(Exception ex)
    {
        if (warned) return;
        warned = true;
        GD.PushWarning($"[{ModEntry.ModId}] Card class accents skipped: {ex.Message}");
    }

    private static bool IsShiv(CardModel model) =>
        string.Equals(model.Id?.Entry, "SHIV", StringComparison.OrdinalIgnoreCase);

    internal static void AttachIfMissing(NCard card)
    {
        if (!card.IsInGroup(Tracked)) Sync(card, true, true, true);
    }

    private static void Sync(NCard card, bool refreshFrame, bool refreshArt = false, bool refreshIcons = false)
    {
        try
        {
            if (!Live(card) || !card.IsNodeReady() || card.IsQueuedForDeletion()) return;
            var model = card.Model;
            if (model == null || !(model.VisualCardPool is SilentCardPool || IsShiv(model)))
            {
                Remove(card);
                Leave(card, Tracked);
                return;
            }
            // Track eligible active cards even when disabled so a hot toggle works both ways.
            Join(card, Tracked);
            lastArtEnabled ??= CardPortraitPatch.Enabled;
            lastIconsEnabled ??= EnergyOrbPatch.IsEnabled();
            var frame = card.GetNodeOrNull<TextureRect>("%Frame");
            bool hintEnabled = GeminiSilentConfig.PresentationEnabled && GeminiSilentConfig.EnableCardFrame
                && GeminiSilentConfig.EnableCardClassHint && card.Visibility == ModelVisibility.Visible
                && model.Rarity != CardRarity.Ancient;
            if (!hintEnabled) Present(card, default, false, model.Rarity == CardRarity.Ancient);
            if (frame != null && refreshFrame && model.VisualCardPool is SilentCardPool &&
                (CardFramePatch.Owns(frame.Material) || CardFramePatch.Stock(frame.Material)))
            {
                var shown = frame.Material;
                var next = model.FrameMaterial;
                if (Live(frame) && frame.Material == shown && Live(card) && ReferenceEquals(card.Model, model))
                    frame.Material = next;
            }
            if (frame?.Material is { } existing && !CardFramePatch.Owns(existing) &&
                !CardFramePatch.Stock(existing, IsShiv(model)))
            {
                Remove(card);
                hintEnabled = false;
            }
            if (refreshArt) CardPortraitPatch.Refresh(card, model);
            if (refreshIcons) EnergyOrbPatch.RefreshCardIcon(card, model);
            if (!hintEnabled) return;

            // Shiv can use a token pool instead of SilentCardPool. While hinted,
            // give it the same night-sky base, without changing its pool globally.
            if (frame != null && model.VisualCardPool is not SilentCardPool && IsShiv(model)
                && CardFramePatch.GetOrLoadMaterial() is {} sky && frame.Material != sky)
            {
                Remember(frame, PriorFrame, frame.Material);
                frame.SetMeta(BorrowedFrame, true);
                frame.Material = sky;
            }
            var type = model.Type;
            var hint = Classify(type, model.Id?.Entry, type == CardType.Skill && model.DynamicVars.ContainsKey("Block"));
            Present(card, hint, true, false);
        }
        catch (Exception ex) { Warn(ex); }
    }

    // Same binding for the real card and a read-only instance of card.tscn in the GPU fixture.
    internal static void Present(Control card, Hint hint, bool enabled, bool ancient)
    {
        if (!enabled || ancient) { Remove(card); return; }
        var frame = card.GetNodeOrNull<TextureRect>("%Frame");
        var border = card.GetNodeOrNull<TextureRect>("%PortraitBorder");
        var plaque = card.GetNodeOrNull<NinePatchRect>("%TypePlaque");
        ApplyInlay(frame, Part.Outer, hint);
        ApplyInlay(border, Part.Portrait, hint);
        if (plaque?.Visible == true && plaque.Texture != null &&
            (plaque.Material == null || IsOwned(plaque.Material)) &&
            MaterialFor(Part.Plaque, hint, default, Vector2.One) is {} material)
        {
            if (!IsOwned(plaque.Material)) Remember(plaque, Original, plaque.Material);
            plaque.Material = material;
            SetLabelContrast(card.GetNodeOrNull<Control>("%TypeLabel"), true);
        }
        else
        {
            SetLabelContrast(card.GetNodeOrNull<Control>("%TypeLabel"), false);
        }
        Join(card, VisibleHints);
        BindClock();
    }

    private static void ApplyInlay(TextureRect? slot, Part part, Hint hint)
    {
        if (slot == null) return;
        if (!slot.Visible || slot.Texture is not {} tex) { RemoveInlay(slot); return; }
        // The official frame/border are AtlasTextures. UV/TEXTURE_PIXEL_SIZE refer
        // to the full atlas; clamp samples to the subtexture, not to its neighbours.
        Rect2 rect = tex is AtlasTexture atlas && atlas.Region.HasArea()
            ? atlas.Region : new Rect2(Vector2.Zero, tex.GetSize());
        var scale = TexelsPerUnit(tex.GetSize(), slot.Size, slot.StretchMode);
        if (MaterialFor(part, hint, rect, scale) is not {} material) return;
        var occupant = slot.GetNodeOrNull<Node>(Inlay);
        if (occupant != null && !OurInlay(occupant)) return;
        var overlay = occupant as TextureRect;
        if (overlay == null)
        {
            overlay = new TextureRect { Name = Inlay, MouseFilter = Control.MouseFilterEnum.Ignore,
                ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize, FocusMode = Control.FocusModeEnum.None };
            overlay.SetMeta(InlayOwner, overlay.GetInstanceId());
            slot.AddChild(overlay);
            overlay.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
            slot.MoveChild(overlay, 0);
        }
        overlay.Texture = tex;
        overlay.StretchMode = slot.StretchMode;
        overlay.FlipH = slot.FlipH;
        overlay.FlipV = slot.FlipV;
        overlay.Material = material;
    }

    // card.tscn uses KeepAspectCentered, NOT Scale: the 551 x 420 atlas
    // portrait border is fitted into 275 x 210 card units. Sample ~8 texels
    // vertically for a genuine four-unit inlay at native hand scale.
    internal static Vector2 TexelsPerUnit(Vector2 texture, Vector2 slot, TextureRect.StretchModeEnum mode)
    {
        if (slot.X <= 0 || slot.Y <= 0 || texture.X <= 0 || texture.Y <= 0) return Vector2.One;
        var ratio = texture / slot;
        return mode switch
        {
            TextureRect.StretchModeEnum.Scale => ratio,
            TextureRect.StretchModeEnum.KeepAspect or TextureRect.StretchModeEnum.KeepAspectCentered =>
                Vector2.One * Math.Max(ratio.X, ratio.Y),
            TextureRect.StretchModeEnum.KeepAspectCovered => Vector2.One * Math.Min(ratio.X, ratio.Y),
            _ => Vector2.One
        };
    }

    private static ShaderMaterial? MaterialFor(Part part, Hint hint, Rect2 region, Vector2 scale)
    {
        var key = new Key(part, hint, region, scale);
        if (Materials.TryGetValue(key, out var found)) return found;
        ref var shader = ref (part == Part.Portrait ? ref borderShader : ref frameShader);
        ref var absent = ref (part == Part.Portrait ? ref missingBorder : ref missingFrame);
        if (absent) return null;
        if (!Live(shader))
        {
            var path = part == Part.Portrait ? BorderShader : FrameShader;
            shader = ResourceLoader.Exists(path) ? ResourceLoader.Load<Shader>(path) : null;
            if (shader == null) { absent = true; return null; }
        }
        var mat = new ShaderMaterial { Shader = shader };
        mat.SetShaderParameter("glow", new Color(Glow[(int)hint]));
        if (part != Part.Portrait)
        {
            mat.SetShaderParameter("plaque", part == Part.Plaque);
            mat.SetShaderParameter("jewel", new Color(Jewel[(int)hint]));
        }
        mat.SetShaderParameter("region_px", new Vector4(region.Position.X, region.Position.Y, region.Size.X, region.Size.Y));
        mat.SetShaderParameter("texels_per_unit", scale);
        mat.SetShaderParameter("quality_tier", (int)GeminiSilentConfig.EffectQuality);
        mat.SetShaderParameter("u_time", phase);
        Owned.Add(mat.GetInstanceId());
        Materials.Add(key, mat);
        return mat;
    }

    private static bool IsOwned(Material? mat) => Live(mat) && Owned.Contains(mat!.GetInstanceId());
    private static void Remember(Node owner, string key, Material? mat)
    {
        if (Live(mat)) owner.SetMeta(key, mat!);
        else if (owner.HasMeta(key)) owner.RemoveMeta(key);
    }
    private static Material? Prior(Node owner, string key) =>
        owner.HasMeta(key) ? owner.GetMeta(key).AsGodotObject() as Material : null;
    private static bool OurInlay(Node node) => node is TextureRect && node.HasMeta(InlayOwner) &&
        node.GetMeta(InlayOwner).AsUInt64() == node.GetInstanceId();

    private static void RemoveInlay(Node? slot)
    {
        if (slot?.GetNodeOrNull<TextureRect>(Inlay) is not {} overlay || !OurInlay(overlay)) return;
        slot.RemoveChild(overlay);
        overlay.Material = null;
        overlay.Texture = null;
        overlay.QueueFree();
    }
    // The original card.tscn label is dark ink in this host version. Only adjust
    // the local theme color when our dark plaque is actually active. Keep native
    // text, localization, layout and inherited theme completely untouched.
    internal static void SetLabelContrast(Control? label, bool enabled)
    {
        if (!Live(label)) return;
        var target = label!;
        bool hadOverride = target.HasThemeColorOverride(FontColor);
        bool owned = target.HasMeta(LabelTinted) && hadOverride
            && target.GetThemeColor(FontColor) == ReadableLabelColor;
        if (enabled)
        {
            // Never repaint a label retinted by another mod while the hint is active.
            if (owned || target.HasMeta(LabelTinted)) return;
            if (hadOverride) target.SetMeta(PriorLabelColor, target.GetThemeColor(FontColor));
            else if (target.HasMeta(PriorLabelColor)) target.RemoveMeta(PriorLabelColor);
            target.SetMeta(LabelTinted, true);
            target.AddThemeColorOverride(FontColor, ReadableLabelColor);
            return;
        }
        if (owned)
        {
            if (target.HasMeta(PriorLabelColor))
                target.AddThemeColorOverride(FontColor, target.GetMeta(PriorLabelColor).AsColor());
            else target.RemoveThemeColorOverride(FontColor); // Restore actual inheritance, not a copied color.
        }
        // If the host or another mod already changed the color, do not overwrite it.
        if (target.HasMeta(PriorLabelColor)) target.RemoveMeta(PriorLabelColor);
        if (target.HasMeta(LabelTinted)) target.RemoveMeta(LabelTinted);
    }

    internal static void Remove(Control card)
    {
        SetLabelContrast(card.GetNodeOrNull<Control>("%TypeLabel"), false);
        var frame = card.GetNodeOrNull<TextureRect>("%Frame");
        RemoveInlay(frame);
        RemoveInlay(card.GetNodeOrNull<TextureRect>("%PortraitBorder"));
        var plaque = card.GetNodeOrNull<NinePatchRect>("%TypePlaque");
        if (plaque != null)
        {
            if (IsOwned(plaque.Material)) plaque.Material = Prior(plaque, Original);
            if (plaque.HasMeta(Original)) plaque.RemoveMeta(Original);
        }
        if (frame != null && frame.HasMeta(BorrowedFrame))
        {
            if (CardFramePatch.Owns(frame.Material)) frame.Material = Prior(frame, PriorFrame);
            if (frame.HasMeta(PriorFrame)) frame.RemoveMeta(PriorFrame);
            frame.RemoveMeta(BorrowedFrame);
        }
        Leave(card, VisibleHints);
    }

    internal static void RefreshManagedCards()
    {
        // Re-query stock slots after a manager restores our callbacks, even when
        // the user's card-art switch and the selected skin have not changed.
        lastArtEnabled = lastIconsEnabled = null;
        RefreshActiveCards();
    }

    public static void RefreshActiveCards()
    {
        if (Engine.GetMainLoop() is not SceneTree tree) return;
        foreach (var mat in Materials.Values)
            if (Live(mat)) mat.SetShaderParameter("quality_tier", (int)GeminiSilentConfig.EffectQuality);
        bool art = CardPortraitPatch.Enabled, icons = EnergyOrbPatch.IsEnabled();
        bool refreshArt = lastArtEnabled != art, refreshIcons = lastIconsEnabled != icons;
        lastArtEnabled = art;
        lastIconsEnabled = icons;
        foreach (var node in tree.GetNodesInGroup(Tracked))
            if (node is NCard card) Sync(card, true, refreshArt, refreshIcons);
    }

    private static void BindClock()
    {
        // Reload can run on a pooled card before the hand adds it back to
        // the tree. The clock belongs to the scene, independent of that card.
        if (clockTree != 0 || Engine.GetMainLoop() is not SceneTree tree) return;
        clockTree = tree.GetInstanceId();
        tree.ProcessFrame += Tick;
    }
    private static void Tick()
    {
        var now = Time.GetTicksMsec();
        if (now - lastTick < 32) return;
        float dt = lastTick == 0 ? 0f : Math.Min(0.1f, (now - lastTick) * 0.001f);
        lastTick = now;
        if (GeminiSilentConfig.EffectQuality == QualityPreset.Low || GeminiSilentConfig.CardFrameShimmerSpeed <= 0
            || GodotObject.InstanceFromId(clockTree) is not SceneTree tree || !tree.HasGroup(VisibleHints)) return;
        phase += dt * (float)GeminiSilentConfig.CardFrameShimmerSpeed;
        foreach (var (key, mat) in Materials)
            if (key.Part != Part.Plaque && Live(mat)) mat.SetShaderParameter("u_time", phase);
    }

    public static void DisposeCachedResources()
    {
        if (clockTree != 0 && GodotObject.InstanceFromId(clockTree) is SceneTree tree)
        {
            tree.ProcessFrame -= Tick;
            foreach (var node in tree.GetNodesInGroup(VisibleHints))
                if (node is Control card && Live(card)) Remove(card);
        }
        lastArtEnabled = lastIconsEnabled = null;
        clockTree = lastTick = 0;
        phase = 0;
        foreach (var mat in Materials.Values)
            if (Live(mat)) mat.Dispose();
        Materials.Clear();
        Owned.Clear();
        if (Live(frameShader) && frameShader!.GetReferenceCount() == 1) frameShader.Dispose();
        if (Live(borderShader) && borderShader!.GetReferenceCount() == 1) borderShader.Dispose();
        frameShader = borderShader = null;
        missingFrame = missingBorder = warned = false;
    }
}
