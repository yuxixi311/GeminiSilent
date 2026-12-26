using System.Reflection;
using GeminiSilent.Patches;
using Godot;

// Native Godot theme contract test: actual production Present/Remove paths,
// not a mock or an alternative implementation of the color override logic.
public partial class ThemeCheck : Node
{
    private int checks;
    private static readonly Color Ink = new(0.21f, 0.16f, 0.17f);
    private static readonly Color Foreign = new(0.28f, 0.35f, 0.44f);
    private static readonly Color Bright = new(1f, 0.975f, 0.94f, 1f);
    private static readonly string[] Classes = { "Attack", "Power", "Poison", "Block", "Utility" };
    private const string OriginalText = "技能 / Skill";

    public override void _Ready()
    {
        CallDeferred(nameof(Run));
    }

    private void Check(bool ok, string detail)
    {
        if (!ok) throw new Exception(detail);
        checks++;
    }

    private void Run()
    {
        try
        {
            var patch = typeof(CardClassHintPatch);
            var present = patch.GetMethod("Present", BindingFlags.Static | BindingFlags.NonPublic)!;
            var hint = patch.GetNestedType("Hint", BindingFlags.NonPublic)!;
            var remove = patch.GetMethod("Remove", BindingFlags.Static | BindingFlags.NonPublic)!;
            var card = new Control { Name = "Card" };
            AddChild(card);
            var plaque = new NinePatchRect { Name = "TypePlaque", Size = new Vector2(72,32) };
            using var textureImage = Image.CreateEmpty(72,32,false,Image.Format.Rgba8);
            textureImage.Fill(Colors.White);
            var texture = ImageTexture.CreateFromImage(textureImage);
            plaque.Texture = texture;
            card.AddChild(plaque);
            plaque.Owner = card;
            plaque.UniqueNameInOwner = true;
            var label = new Label { Name = "TypeLabel", Text = OriginalText };
            var theme = new Theme();
            theme.SetColor("font_color", "Label", Ink);
            card.Theme = theme;
            card.AddChild(label);
            label.Owner = card;
            label.UniqueNameInOwner = true;

            void Present(string @class, bool enabled=true, bool ancient=false)
                => present.Invoke(null, new[] { (object)card, Enum.Parse(hint,@class), enabled, ancient });
            void AssertLabel(Color expected, bool @override, string context)
            {
                Check(label.GetThemeColor("font_color").IsEqualApprox(expected), context + " expected font_color");
                Check(label.HasThemeColorOverride("font_color") == @override, context + " override mode");
                Check(label.Text == OriginalText, context + " original text");
            }

            AssertLabel(Ink,false,"initial inherited");
            // A recycled NCard can be ready and still outside the tree while
            // a draw sets its model. The first presentation must survive that
            // interval without a get_tree error or an unbound shared clock.
            RemoveChild(card);
            Check(card.IsNodeReady() && !card.IsInsideTree(), "pooled card awaiting reinsertion");
            Present("Block");
            Check(plaque.Material is ShaderMaterial, "reloaded before entering the hand");
            AddChild(card);
            var clock = patch.GetField("clockTree", BindingFlags.Static | BindingFlags.NonPublic)!;
            Check((ulong)clock.GetValue(null)! == GetTree().GetInstanceId(), "clock bound for first detached presentation");
            Check(plaque.Material is ShaderMaterial, "presentation survived reinsertion");
            Present("Block",false);
            AssertLabel(Ink,false,"detached presentation restored");
            foreach (var id in Classes)
            {
                Present(id);
                Check(plaque.Material is ShaderMaterial, id + " production plaque bound");
                AssertLabel(Bright,true,id + " hint on");
                Present(id);
                Present(id,false);
                AssertLabel(Ink,false,id + " inherited restored");
                Check(plaque.Material == null, id + " plaque restored");
            }

            label.AddThemeColorOverride("font_color",Foreign);
            Present("Attack");
            Present("Block");
            remove.Invoke(null,new object[]{card}); // common pool-return path
            AssertLabel(Foreign,true,"explicit override restored");
            Present("Poison");
            Present("Attack",true,true);
            AssertLabel(Foreign,true,"ancient skip/restoration");
            // Theme reassignment during active presentation cannot clobber unrelated native/user colors.
            Present("Power");
            label.AddThemeColorOverride("font_color", Ink);
            Present("Utility"); // adopt latest foreign override, then resume our accent
            Present("Utility",false);
            AssertLabel(Ink,true,"foreign override retained");
            Present("Power");
            label.AddThemeColorOverride("font_color", Foreign);
            Present("Power",false); // externally replaced while still active
            AssertLabel(Foreign,true,"external ownership preserved");

            label.RemoveThemeColorOverride("font_color");
            plaque.Hide();
            Present("Attack");
            AssertLabel(Ink,false,"hidden plaque no tint");
            CardClassHintPatch.DisposeCachedResources();
            card.Free();
            theme.Dispose();
            texture.Dispose();
            GD.Print($"B3 theme contrast/rollback {checks}/{checks} PASS");
            GetTree().Quit(0);
        }
        catch (Exception ex)
        {
            GD.PushError(ex.ToString());
            GetTree().Quit(1);
        }
    }
}
