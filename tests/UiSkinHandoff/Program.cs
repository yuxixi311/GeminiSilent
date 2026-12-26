using System.Runtime.CompilerServices;
using GeminiSilent;
using MegaCrit.Sts2.Core.Context;
using MegaCrit.Sts2.Core.Entities.Players;
using MegaCrit.Sts2.Core.Models;
using MegaCrit.Sts2.Core.Models.Characters;
using System.Reflection;
using GeminiSilent.Patches;
using MegaCrit.Sts2.Core.Localization;
using MegaCrit.Sts2.Core.Nodes.Screens.CharacterSelect;

const BindingFlags Hidden = BindingFlags.NonPublic | BindingFlags.Static;
var flags = BindingFlags.Instance | BindingFlags.NonPublic;
var assembly = typeof(LocalizationPatch).Assembly;
var sync = typeof(LocalizationPatch).GetMethod("SyncEntries", Hidden)!
    .CreateDelegate<Func<object, Dictionary<string, string>, Dictionary<string, string>, bool, bool>>();
var translations = typeof(LocTable).GetField("_translations", flags)!;
int checks = 0;
void Check(bool condition, string label)
{
    if (!condition) throw new InvalidOperationException(label);
    ++checks;
}

// Use real host tables. Retaining the original dictionary identity is essential:
// LocManager merges mod tables after the base table has already been loaded.
const string title = "SILENT.title";
const string extra = "YUMMY_COOKIE.SILENT.flavor";
var custom = new Dictionary<string, string> { [title] = "Hakimi", [extra] = "added" };
foreach (bool initiallyEnabled in new[] { false, true })
{
    var data = new Dictionary<string, string> { [title] = "Silent", ["untouched"] = "same" };
    Check(sync(data, data, custom, initiallyEnabled) == initiallyEnabled, "initial state");
    var table = (LocTable)Activator.CreateInstance(typeof(LocTable), flags | BindingFlags.Public, null,
        ["characters", data, null], null)!;
    Check(ReferenceEquals(translations.GetValue(table), data), "host dictionary identity");
    bool Change(bool enable) => sync(data, data, custom, enable);
    Check(Change(true) == !initiallyEnabled, "cold enable");
    Check(table.GetRawText(title) == "Hakimi" && table.HasEntry(extra), "replacement and new key");
    Check(!Change(true), "idempotent reapply");
    Check(Change(false) && table.GetRawText(title) == "Silent" && !table.HasEntry(extra), "remove inserted key");
    Check(!Change(false), "idempotent restore");
    Check(Change(true), "re-enable");
    table.MergeWith(new() { [title] = "external", [extra] = "other mod" });
    Check(!Change(false) && data[title] == "external" && data[extra] == "other mod", "external survives disable");
    Check(!Change(true) && data[title] == "external" && data[extra] == "other mod", "external survives re-enable");
    data[title] = "Silent";
    Check(Change(true) && data[title] == "Hakimi" && data[extra] == "other mod", "only stock slot reclaims");
    Check(Change(false) && data[title] == "Silent" && data["untouched"] == "same", "unrelated slot unchanged");
}

var other = new Dictionary<string, string> { [title] = "静默猎手" };
Check(!sync(other, other, custom, false), "different language off");
other[extra] = "added";
Check(!sync(other, other, custom, false) && other.ContainsKey(extra), "never remove an unowned equal value");
Check(sync(other, other, custom, true) && sync(other, other, custom, false) && other[title] == "静默猎手"
    && other[extra] == "added", "language dictionaries remain independent");

// The lobby method changed arity. No presentation callback can require a
// particular host argument beyond the screen instance.
var screen = typeof(NCharacterSelectScreen);
var callback = assembly.GetType("GeminiSilent.Patches.ActiveCharacterSelectPatch", true)!
    .GetMethod("SelectedCharacter", Hidden)!;
Check(callback.GetParameters().Single().ParameterType == screen, "screen-only callback");
Check(screen.GetMethod("SelectCharacter")!.GetParameters().Length is 1 or 2, "host selection shape");
foreach (string field in new[] { "_selectedButton", "_bgContainer", "_description", "_name",
    "_charButtonContainer", "_relicIcon", "_relicIconOutline" })
    Check(screen.GetField(field, flags) != null, "host slot " + field);
Check(typeof(LocTable).GetField("_fallback", flags)?.FieldType == typeof(LocTable), "fallback table");
foreach (var (type, method) in new[] { (typeof(CardPortraitPatch), "PortraitPostfix"),
                                      (typeof(CardFramePatch), "FrameMaterialPostfix") })
    Check(type.GetMethod(method)!.GetParameters().Any(p => p.Name == "__runOriginal" && p.ParameterType == typeof(bool)),
        "Harmony original execution marker " + method);
// Gurio's uncached copies are distinct resources. Only the selected package may
// recognise the four exact stock slots, independent of the temporary slot id.
var guard = assembly.GetType("GeminiSilent.Patches.SkinCompatGuard", true)!;
var isStock = guard.GetMethod("IsManagedStockPath", Hidden)!.CreateDelegate<Func<string?, string, bool>>();
var selected = guard.GetField("_managedCharacter", Hidden)!;
var saved = selected.GetValue(null);
try
{
    foreach (var field in new[] { "StockIcon", "StockOutline", "StockSelect", "StockLocked" })
    {
        var stock = (string)typeof(CharacterUiPatch).GetField(field, Hidden)!.GetRawConstantValue()!;
        string tail = stock["res://".Length..];
        string alias = $"res://sts2_skin_runtime/fixture/014/{tail}";
        selected.SetValue(null, false);
        Check(isStock(stock, stock) && !isStock(alias, stock), "unmanaged " + field);
        selected.SetValue(null, true);
        Check(isStock(alias, stock), "selected " + field);
        Check(!isStock(alias + ".other", stock) && !isStock("res://foreign/" + tail, stock), "foreign " + field);
        Check(!isStock(alias.Replace("/014/", "/other/"), stock) &&
              !isStock(alias.Replace("/fixture/", "/../"), stock), "invalid alias " + field);
    }
}
finally
{
    selected.SetValue(null, saved);
}

// Engine-free seat fixtures use host Player/LocalContext and the production
// scope query. The fake only supplies the manager's answer for this player.
var useIcons = typeof(CharacterUiPatch).GetMethod("UsePlayerIcons", Hidden)!.CreateDelegate<SeatIcons>();
var matches = guard.GetMethod("MatchesStock", Hidden)!.CreateDelegate<Func<string?, string, bool, bool>>();
const string icon = "res://images/ui/top_panel/character_icon_silent.png";
const string copy = "res://sts2_skin_runtime/fixture/006/images/ui/top_panel/character_icon_silent.png";
var allowScope = guard.GetField("_allowScope", Hidden)!;
var perPlayer = guard.GetField("_perPlayer", Hidden)!;
var yieldSkin = guard.GetField("_yield", Hidden)!;
var allowLocal = typeof(GeminiSilentConfig).GetProperty("ManagerAllowsSkin", Hidden)!;
var defaults = (GeminiSilentConfig.EnableMod, GeminiSilentConfig.EnableIcons, GeminiSilentConfig.ReplaceTeammateSilent);
var originalLocalId = LocalContext.NetId;
var priorState = (allowScope.GetValue(null), perPlayer.GetValue(null), yieldSkin.GetValue(null), allowLocal.GetValue(null));

Player Seat(ulong id, CharacterModel character)
{
    var player = (Player)RuntimeHelpers.GetUninitializedObject(typeof(Player));
    typeof(Player).GetField("<Character>k__BackingField", flags)!.SetValue(player, character);
    typeof(Player).GetField("<NetId>k__BackingField", flags)!.SetValue(player, id);
    return player;
}

try
{
    var silent = (Silent)RuntimeHelpers.GetUninitializedObject(typeof(Silent));
    var local = Seat(11, silent);
    var remote = Seat(22, silent);
    var otherClass = Seat(33, (Ironclad)RuntimeHelpers.GetUninitializedObject(typeof(Ironclad)));
    LocalContext.NetId = local.NetId;
    perPlayer.SetValue(null, MethodInvoker.Create(typeof(SeatManager).GetMethod(nameof(SeatManager.Selected))!));
    allowScope.SetValue(null, true);
    foreach (bool master in new[] { false, true })
    foreach (bool icons in new[] { false, true })
    foreach (bool teammates in new[] { false, true })
    foreach (bool mine in new[] { false, true })
    foreach (bool theirs in new[] { false, true })
    {
        GeminiSilentConfig.EnableMod = master;
        GeminiSilentConfig.EnableIcons = icons;
        GeminiSilentConfig.ReplaceTeammateSilent = teammates;
        allowLocal.SetValue(null, mine);
        yieldSkin.SetValue(null, !mine);
        selected.SetValue(null, mine);
        SeatManager.Answer = theirs;
        SeatManager.Seen = null;
        Check(useIcons(local, out bool ownScope) == (master && icons && mine) && !ownScope, "local choice");
        Check(!useIcons(otherClass, out var otherScope) && !otherScope && SeatManager.Seen == null, "other class untouched");
        bool shouldQuery = master && icons && teammates;
        bool expected = shouldQuery && theirs;
        Check(useIcons(remote, out bool remoteScope) == expected && remoteScope == expected, "independent remote choice");
        Check(ReferenceEquals(SeatManager.Seen, shouldQuery ? remote : null), "query only the permitted remote seat");
        if (!mine)
            Check(matches(copy, icon, remoteScope) == expected && !isStock(copy, icon), "no reverse ownership leak");
    }
    LocalContext.NetId = null;
    SeatManager.Seen = null;
    Check(useIcons(remote, out bool unknown) && !unknown && SeatManager.Seen == null, "preview has no remote identity");
    LocalContext.NetId = local.NetId;
    allowScope.SetValue(null, false);
    Check(useIcons(remote, out _) && SeatManager.Seen == null, "no manager keeps ordinary teammate setting");
}
finally
{
    LocalContext.NetId = originalLocalId;
    selected.SetValue(null, saved);
    allowScope.SetValue(null, priorState.Item1);
    perPlayer.SetValue(null, priorState.Item2);
    yieldSkin.SetValue(null, priorState.Item3);
    allowLocal.SetValue(null, priorState.Item4);
    (GeminiSilentConfig.EnableMod, GeminiSilentConfig.EnableIcons, GeminiSilentConfig.ReplaceTeammateSilent) = defaults;
}
Console.WriteLine($"UiSkinHandoff {checks}/{checks} PASS");

delegate bool SeatIcons(Player player, out bool remoteOwner);
static class SeatManager
{
    internal static bool Answer;
    internal static Player? Seen;
    public static bool? Selected(Assembly provider, CharacterModel character, Player player)
    {
        if (provider != typeof(CharacterUiPatch).Assembly || !ReferenceEquals(character, player.Character))
            return false;
        Seen = player;
        return Answer;
    }
}
