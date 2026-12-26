using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using static WorkshopDependency;

internal static class WorkshopDependencyTests
{
    internal static void Run()
    {
        int passed = 0;
        void Pass(string name, bool ok)
        {
            if (!ok) throw new Exception("FAIL " + name);
            Console.WriteLine("PASS " + name);
            passed++;
        }
        void Reject(string name, Action action)
        {
            try { action(); }
            catch (Exception ex) when (ex is InvalidOperationException or InvalidDataException or IOException or JsonException) {
                Pass(name, true);
                return;
            }
            throw new Exception("Unexpected success: " + name);
        }

        var temp = Directory.CreateTempSubdirectory("WorkshopDependency-");
        string path = Path.Combine(temp.FullName, "workshop-check", "workshop_item.vdf");
        string receipt = Path.Combine(temp.FullName, "review.json");
        byte[] bytes = Encoding.UTF8.GetBytes(WorkshopVdfTests.Valid);
        string Digest(byte[] data) => Convert.ToHexString(SHA256.HashData(data));
        string[] Plan(object? pair, string? vdfHash = null)
        {
            var review = new {
                workshop_remove_dependency = pair,
                bundle = "workshop-check",
                workshop_metadata = new Dictionary<string,string> { ["workshop_item.vdf"] = vdfHash ?? Digest(bytes) }
            };
            File.WriteAllText(receipt, JsonSerializer.Serialize(review), new UTF8Encoding(true));
            return ["--confirm-upload", "--vdf", path, "--review-receipt", receipt,
                    "--remove-dependency", "3737335127", "--review-sha256", Digest(File.ReadAllBytes(receipt))];
        }
        var approved = new { item = "3856169758", child = "3737335127" };
        try {
            bool Request(string[] argv) => Requested(argv, path, bytes);
            var args = Plan(approved);
            Pass("legacy content unaffected", !Request(args[..3]));
            Pass("reviewed pair and fingerprint", Request(args));
            Reject("approval missing", () => Request(args[1..]));
            Reject("child missing", () => Request(args[..6]));
            Reject("fingerprint missing", () => Request(args[..7]));
            Reject("unapproved child", () => Request([..args[..6], "3737335128", ..args[7..]]));
            Reject("ambiguous option", () => Request([..args, "--remove-dependency", "3737335127"]));
            Reject("typo", () => Request([..args[..3], "--remove-dependency=3737335127"]));
            Reject("extra metadata", () => Request([..args, "--update-metadata"]));
            Reject("conflicting VDF", () => Request([..args, "--vdf", path]));
            Reject("changed VDF", () => Requested(args, path, [..bytes, 32]));
            Reject("forged digest", () => Request([..args[..^1], new string('0', 64)]));
            Reject("null plan", () => Request(Plan(null)));
            Reject("wrong item", () => Request(Plan(new { item = "3856169759", child = "3737335127" })));
            Reject("non-string child", () => Request(Plan(new { item = "3856169758", child = Child })));
            Reject("ambiguous review", () => Request(Plan(new { approved.item, approved.child, Child = "3737335127" })));
            Reject("mismatched receipt metadata", () => Request(Plan(approved, new string('F', 64))));
        } finally {
            File.Delete(receipt);
            temp.Delete();
        }

        CheckQuery(true, false, 1, App, Parent, 33, 33, 0);
        Pass("confirmed empty child set", CheckedChildren(0, []).Count == 0);
        Reject("bad result", () => CheckQuery(false, false, 1, App, Parent, 33, 33, 0));
        Reject("cached data", () => CheckQuery(true, true, 1, App, Parent, 33, 33, 1));
        Reject("wrong owner", () => CheckQuery(true, false, 1, App, Parent, 33, 34, 0));
        Reject("zero owner", () => CheckQuery(true, false, 1, App, Parent, 0, 0, 1));
        Reject("wrong app", () => CheckQuery(true, false, 1, 1, Parent, 33, 33, 1));
        Reject("wrong parent", () => CheckQuery(true, false, 1, App, Child, 33, 33, 1));
        Reject("missing details", () => CheckQuery(true, false, 0, App, Parent, 33, 33, 0));
        Reject("oversize", () => CheckQuery(true, false, 1, App, Parent, 33, 33, MaxChildren + 1));
        Reject("partial list", () => CheckedChildren(2, [1]));
        Reject("duplicate children", () => CheckedChildren(2, [Child, Child]));
        Reject("missing ID", () => CheckedChildren(1, [0]));
        Reject("self dependency", () => CheckedChildren(1, [Parent]));
        Reject("remove failed", () => CheckRemoval(false, Parent, Child));
        Reject("wrong child callback", () => CheckRemoval(true, Parent, 99));
        Reject("wrong parent callback", () => CheckRemoval(true, 99, Child));

        int writes = 0, reads = 0;
        HashSet<ulong> before = [Child, 77, 88];
        HashSet<ulong> after = [88, 77];
        HashSet<ulong> Read() { reads++; return writes == 0 ? before : after; }
        void Remove() { writes++; CheckRemoval(true, Parent, Child); }
        Pass("exact readback preserves other children", Finish(before, Read, Remove) == "DEPENDENCY_REMOVED_VERIFIED"
            && reads == 2 && writes == 1 && before.Contains(Child));
        Pass("second run performs no removal", Finish(after, Read, Remove) == "DEPENDENCY_ALREADY_ABSENT_VERIFIED"
            && reads == 3 && writes == 1);
        Pass("concurrent exact removal", Finish(before, Read, Remove) == "DEPENDENCY_ALREADY_ABSENT_VERIFIED" && writes == 1);
        Reject("appeared after submit", () => Finish(after, () => before, Remove));
        Reject("unrelated change", () => Finish(before, () => [Child], Remove));
        Reject("unavailable before removal", () => Finish(before, () => throw new IOException(), Remove));
        Pass("no write on ambiguous state", writes == 1);
        Reject("stale post-removal result", () => Finish(before, () => before, Remove));
        Reject("another child removed", () => Finish(before, () => writes == 2 ? before : [77], Remove));
        Reject("readback unavailable", () => Finish(before, () => writes == 3 ? before : throw new IOException(), Remove));
        Reject("failed callback", () => Finish(before, () => before, () => CheckRemoval(false, Parent, Child)));
        Pass("no automatic retries", writes == 4);
        Console.WriteLine($"DEPENDENCY_OFFLINE_OK {passed}");
    }
}
