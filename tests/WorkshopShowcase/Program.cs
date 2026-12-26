// No Steam dependency. Pass the first GIF, optionally followed by --showcase-count 2|3|4
// to decode every real image in the proposed release. The isolated fixtures below
// exercise the multi-image planner even on older, single-GIF release branches.
// --vdf-only works offline without a GIF, Steam client or Steamworks assembly.
if (args is ["--dependency-only"]) {
    WorkshopDependencyTests.Run();
    return;
}

if (args is ["--vdf-only", var vdfPath, var descriptionPath, var notesPath]) {
    WorkshopVdfTests.Run(vdfPath, descriptionPath, notesPath);
    return;
}

int passed = 0;
void Good(string test, bool ok)
{
    if (!ok) throw new Exception("FAIL " + test);
    Console.WriteLine("PASS " + test);
    passed++;
}
void Bad(string test, Action run)
{
    try { run(); }
    catch (Exception ex) when (ex is IOException or InvalidDataException or ArgumentException or
                             UnauthorizedAccessException or InvalidOperationException) {
        Good(test, true);
        return;
    }
    throw new Exception("Expected rejection: " + test);
}

if (args.Length != 1 && !(args.Length == 3 && args[1] == "--showcase-count"))
    throw new ArgumentException("Expected <07_update.gif> [--showcase-count 2|3|4]");
string path = Path.GetFullPath(args[0]);
string[] opt(string file) => ["--update-showcase", file];
string[] multi(string file, string count) => [..opt(file), "--showcase-count", count];
void Reject(string test, params string[] options) =>
    Bad(test, () => { using var unexpected = ShowcaseBatch.Open(options); });

var history = new[] { "01_hakimi.jpg", "02_cards.jpg", "03_combat.jpg",
    "04_expressions.jpg", "05_relics.jpg", "06_campfire.jpg" }.Select(n => (Name: n, IsImage: true)).ToArray();
string[] updates = ["07_update.gif", "08_update.gif", "09_update.gif", "10_update.gif"];
List<(uint? Index, string Name)> Plan(ShowcaseBatch batch, (string Name, bool IsImage)[] entries)
{
    batch.ResolveSlots(entries);
    var ops = new List<(uint? Index, string Name)>();
    batch.Stage((index, file) => { ops.Add((index, Path.GetFileName(file))); return true; });
    return ops;
}

Good("content-only", ShowcaseBatch.Open([]) == null);
Good("legacy flag alone", ShowcaseBatch.Open(["--replace-gallery"]) == null);
Reject("fixed slots without images", "--fixed-showcase-slots");
Reject("repeated fixed slot option", [..opt(path), "--fixed-showcase-slots", "--fixed-showcase-slots"]);
Reject("missing value", "--update-showcase");
Reject("conflicting flags", [..opt(path), "--replace-gallery"]);
Reject("duplicate flag", [..opt(path), ..opt(path)]);
Reject("relative path", opt("07_update.gif"));
Reject("count without image", "--showcase-count", "4");
Reject("missing count", [..opt(path), "--showcase-count"]);
Reject("malformed count option", [..opt(path), "--showcase-count=3"]);
Reject("duplicate count", [..multi(path, "2"), "--showcase-count", "4"]);
Reject("multi with gallery replacement", [..multi(path, "4"), "--replace-gallery"]);
foreach (string invalid in new[] { "0", "1", "5", "-1", "02", "3.5", "all" })
    Reject("invalid count " + invalid, multi(path, invalid));
Reject("multi rejects JPG", multi(Path.ChangeExtension(path, ".jpg"), "2"));
Reject("multi rejects PNG", multi(Path.ChangeExtension(path, ".png"), "2"));
Reject("wrong first image", multi(Path.Combine(Path.GetDirectoryName(path)!, updates[1]), "3"));

using var lease = File.Open(path, FileMode.Open, FileAccess.Read, FileShare.Read);
using var reviewed = ShowcaseBatch.Open([..opt(path), ..args.Skip(1)])!;
int expected = args.Length == 1 ? 1 : int.Parse(args[2]);
using (var strict = ShowcaseBatch.Open([..opt(path), ..args.Skip(1), "--fixed-showcase-slots"])!) {
    var gallery = history.Concat(updates.Take(expected).Select(name => (Name: name, IsImage: true))).ToArray();
    Good("fixed gallery covers exact size", strict.CanCover((uint)gallery.Length) &&
        !strict.CanCover((uint)gallery.Length - 1) && !strict.CanCover((uint)gallery.Length + 1));
    var steps = Plan(strict, gallery);
    Good("fixed gallery only updates approved indices", steps.Count == expected &&
        steps.Select((p, i) => p.Index == 6 + i && p.Name == updates[i]).All(b => b));
    Bad("fixed gallery never appends", () => Plan(strict, gallery[..^1]));
    Bad("failed lookup forgets old plan", () => strict.Stage((_, _) => true));
    Bad("fixed gallery rejects interleaving", () => Plan(strict, [gallery[^1], ..gallery[..^1]]));
    if (expected > 1) Bad("fixed gallery rejects swapped updates", () => Plan(strict,
        [..history, ..gallery[history.Length..].Reverse()]));
}
var real = Plan(reviewed, history);
Good($"decode {expected} reviewed images", real.Count == expected &&
    real.All(op => op.Index == null) && real.Select(op => op.Name).SequenceEqual(updates.Take(expected)));
using var single = ShowcaseBatch.Open(opt(path))!;
Good("single append", Plan(single, history).Single() == (null, updates[0]));
Good("single exact slot", Plan(single, [..history, (updates[0], true)]).Single().Index == 6);
Good("moved slot", Plan(single, [history[0], (updates[0], true), ..history.Skip(1)]).Single().Index == 1);
Bad("empty", () => Plan(single, []));
Bad("partial", () => Plan(single, history[1..]));
Bad("unknown entry", () => Plan(single, [..history, ("extra.jpg", true)]));
Bad("reordered history", () => Plan(single, history.Reverse().ToArray()));
Bad("wrong type", () => Plan(single, [..history, (updates[0], false)]));
Bad("different extension", () => Plan(single, [..history, ("07_update.png", true)]));
Bad("near match", () => Plan(single, [..history, ("07_Update.gif", true)]));
Bad("ambiguous", () => Plan(single, [..history, (updates[0], true), (updates[0], true)]));
Bad("duplicate history", () => Plan(single, [..history, history[0]]));
Bad("missing name", () => Plan(single, [..history, ("", true)]));
Bad("partial with update", () => Plan(single, [..history.Skip(1), (updates[0], true)]));
Bad("single cannot cover a prior second slot", () => Plan(single, [..history, (updates[1], true)]));

var folder = Directory.CreateTempSubdirectory("WorkshopShowcase-");
string[] local = updates.Select(f => Path.Combine(folder.FullName, f)).ToArray();
try {
    File.Copy(path, local[0]);
    File.Copy(path, local[2]);
    File.Copy(path, local[3]);
    Reject("missing intermediate file", multi(local[0], "4"));
    File.Copy(path, local[1]);
    File.WriteAllBytes(local[3], new byte[1_000_000]);
    Reject("last GIF too large", multi(local[0], "4"));
    File.WriteAllBytes(local[3], "GIF89a;"u8.ToArray());
    Reject("last GIF corrupted", multi(local[0], "4"));
    // If Open leaked a lease on failure the exclusive open will fail.
    foreach (string file in local) {
        using var reopened = File.Open(file, FileMode.Open, FileAccess.ReadWrite, FileShare.None);
        Good("released " + Path.GetFileName(file), reopened.CanWrite);
    }
    File.Copy(path, local[3], true);

    for (int n = 2; n <= 4; n++) {
        using var batch = ShowcaseBatch.Open(multi(local[0], n.ToString()))!;
        Good("remote count bounds " + n, batch.CanCover(6) && batch.CanCover((uint)(6+n)) &&
            !batch.CanCover(5) && !batch.CanCover((uint)(7+n)));
        Bad("unverified plan " + n, () => batch.Stage((_, _) => true));
        var tail = updates.Take(n).Select(name => (name, true)).ToArray();
        var additions = Plan(batch, history);
        Good("append ordered " + n, additions.Count == n && additions.All(op => op.Index == null) &&
            additions.Select(op => op.Name).SequenceEqual(updates.Take(n)));
        var existing = Plan(batch, [..history, ..tail.Reverse()]);
        Good("match by original name " + n, existing.Count == n && existing.Select((op, i) =>
            op.Index == 5 + n - i && op.Name == updates[i]).All(ok => ok));
        var mixed = Plan(batch, [history[0], tail[^1], ..history.Skip(1)]);
        Good("matched slot before appends " + n, mixed.Count == n && mixed[0] == (1u, updates[n-1]) &&
            mixed.Skip(1).All(op => op.Index == null) &&
            mixed.Skip(1).Select(op => op.Name).SequenceEqual(updates.Take(n-1)));
        for (int fail = 1; fail <= n; fail++) {
            int calls = 0;
            Bad($"reject stage {fail}/{n}", () => batch.Stage((_, _) => ++calls != fail));
            Good($"stop on failure {fail}/{n}", calls == fail);
        }
        Bad("prior unknown slot " + n, () => Plan(batch, [..history, ("11_update.gif", true)]));
        if (n < 4) Bad("uncovered higher slot " + n, () => Plan(batch, [..history, (updates[n], true)]));
        Bad("duplicate new slot " + n, () => Plan(batch, [..history, tail[^1], tail[^1]]));
        Bad("historical non-image " + n, () => Plan(batch, [(history[0].Name, false), ..history.Skip(1)]));
        Bad("do not reuse a failed plan " + n, () => batch.Stage((_, _) => true));
    }
} finally {
    foreach (string file in local) File.Delete(file);
    folder.Delete();
}
Console.WriteLine($"SHOWCASE_OFFLINE_OK {passed}");
