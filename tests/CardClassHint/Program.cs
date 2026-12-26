using System.Reflection;
using GeminiSilent.Patches;
using Godot;
using MegaCrit.Sts2.Core.Entities.Cards;

// This exercises the shipped method directly, with the installed host's actual CardType enum.
// The accompanying real Godot shader probe tests alpha coverage independently.
var classify = typeof(CardClassHintPatch).GetMethod("Classify", BindingFlags.Static | BindingFlags.NonPublic)
    ?? throw new MissingMethodException("production classifier");
int passed = 0;
void Expect(CardType type, string? id, bool block, string expected)
{
    var actual = classify.Invoke(null, new object?[] { type, id, block })?.ToString();
    if (actual != expected) throw new Exception($"{type}/{id}/{block}: expected {expected}, got {actual}");
    passed++;
}
string[] toxins = "deadly_poison bouncing_flask bubble_bubble corrosive_wave haze outbreak snakebite concoct".Split(' ');
string[] blocks = "defend_silent backflip blur cloak_and_dagger deflect dodge_and_roll escape_plan hand_trick leg_sweep mirage shadowmeld survivor untouchable".Split(' ');
foreach (var id in toxins.Concat(blocks).Concat(new[] { "acrobatics", "SHIV" }))
{
    foreach (bool hasBlock in new[] { false, true })
    {
        Expect(CardType.Attack, id, hasBlock, "Attack");
        Expect(CardType.Power, id, hasBlock, "Power");
        Expect(CardType.Skill, id.ToUpperInvariant(), hasBlock,
            toxins.Contains(id) ? "Poison" : blocks.Contains(id) || hasBlock ? "Block" : "Utility");
    }
}
Expect(CardType.Skill, null, true, "Block");
Expect(CardType.Skill, null, false, "Utility");
var scale = typeof(CardClassHintPatch).GetMethod("TexelsPerUnit", BindingFlags.Static | BindingFlags.NonPublic)!;
void Scale(Vector2 texture, Vector2 slot, TextureRect.StretchModeEnum mode, Vector2 expected)
{
    var actual = (Vector2)scale.Invoke(null, new object[] { texture, slot, mode })!;
    if (!actual.IsEqualApprox(expected)) throw new Exception($"{mode}/{texture}/{slot}: expected {expected}, got {actual}");
    passed++;
}
// Actual card.tscn slots and ui_atlas subtexture sizes; render_check uses their results.
Scale(new(598,844), new(300,422), TextureRect.StretchModeEnum.KeepAspectCentered, new(2,2));
Scale(new(551,420), new(275,210), TextureRect.StretchModeEnum.KeepAspectCentered, Vector2.One * (551f/275));
Scale(new(144,256), new(48,64), TextureRect.StretchModeEnum.Scale, new(3,4));
Scale(new(144,256), new(48,64), TextureRect.StretchModeEnum.KeepAspectCovered, new(3,3));
Scale(new(144,256), Vector2.Zero, TextureRect.StretchModeEnum.Scale, Vector2.One);
Console.WriteLine($"CardClassHint: {passed}/{passed} PASS");
