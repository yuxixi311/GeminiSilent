using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text.Json;

// Steam's child relationship is separate from SubmitItemUpdate. Authorize one exact
// pair against the reviewed VDF before starting Steam, then verify the entire set.
internal sealed class WorkshopDependency
{
    internal const ulong Parent = 3856169758;
    internal const ulong Child = 3737335127;
    internal const uint App = 2868840;
    internal const uint MaxChildren = 4096;

    internal static bool Requested(string[] args, string vdf, byte[] manifest)
    {
        var seen = new HashSet<string>(StringComparer.Ordinal);
        var values = new Dictionary<string, string>();
        for (int i = 0; i < args.Length; i++) {
            string key = args[i];
            if (!seen.Add(key)) throw new InvalidDataException($"Duplicate publisher option: {key}");
            switch (key) {
                case "--confirm-upload": case "--update-content": case "--update-metadata":
                case "--update-preview": case "--replace-gallery": case "--fixed-showcase-slots":
                    break;
                case "--vdf": case "--gallery": case "--changenote": case "--reviewed-text":
                case "--update-showcase": case "--showcase-count": case "--remove-dependency":
                case "--review-receipt": case "--review-sha256":
                    if (++i >= args.Length || string.IsNullOrWhiteSpace(args[i]) || args[i].StartsWith("--", StringComparison.Ordinal))
                        throw new InvalidDataException($"Missing publisher value for {key}.");
                    values.Add(key, args[i]);
                    break;
                default: throw new InvalidDataException("Unexpected publisher option.");
            }
        }
        if (!seen.Contains("--remove-dependency") && !seen.Contains("--review-receipt") && !seen.Contains("--review-sha256"))
            return false;

        if (!seen.Contains("--confirm-upload") || values.GetValueOrDefault("--remove-dependency") != "3737335127" ||
            values.GetValueOrDefault("--vdf") != vdf || !Path.IsPathFullyQualified(vdf) ||
            !values.TryGetValue("--review-receipt", out var receipt) || !Path.IsPathFullyQualified(receipt) ||
            !values.TryGetValue("--review-sha256", out var hash) ||
            seen.Overlaps(["--update-metadata", "--update-preview", "--replace-gallery", "--gallery"]))
            throw new InvalidDataException("Dependency removal requires explicit approval for the reviewed item and child.");

        byte[] bytes = File.ReadAllBytes(receipt);
        if (!string.Equals(Convert.ToHexString(SHA256.HashData(bytes)), hash, StringComparison.OrdinalIgnoreCase))
            throw new InvalidDataException("Dependency review fingerprint mismatch.");
        using var doc = JsonDocument.Parse(bytes.AsMemory(bytes.AsSpan().StartsWith(new byte[] { 0xEF, 0xBB, 0xBF }) ? 3 : 0));
        static JsonElement One(JsonElement obj, string name)
        {
            if (obj.ValueKind != JsonValueKind.Object ||
                obj.EnumerateObject().Count(p => p.Name.Equals(name, StringComparison.OrdinalIgnoreCase)) != 1 ||
                !obj.TryGetProperty(name, out var field))
                throw new InvalidDataException($"Missing or ambiguous review field: {name}");
            return field;
        }
        var root = doc.RootElement;
        var plan = One(root, "workshop_remove_dependency");
        var bundle = Path.GetDirectoryName(vdf)!;
        if (One(plan, "item").GetString() != "3856169758" || One(plan, "child").GetString() != "3737335127" ||
            plan.EnumerateObject().Count() != 2 || !WorkshopVdf.Parse(manifest).IsExpectedTarget ||
            Path.GetFileName(vdf) != "workshop_item.vdf" || Path.GetFileName(receipt) != "review.json" ||
            One(root, "bundle").GetString() != Path.GetFileName(bundle) ||
            Path.GetDirectoryName(Path.GetFullPath(receipt)) != Path.GetDirectoryName(Path.GetFullPath(bundle)) ||
            !string.Equals(One(One(root, "workshop_metadata"), "workshop_item.vdf").GetString(),
                Convert.ToHexString(SHA256.HashData(manifest)), StringComparison.OrdinalIgnoreCase))
            throw new InvalidDataException("Removal review does not match this item, bundle or VDF.");
        return true;
    }

    internal static void CheckQuery(bool valid, bool cached, uint returned, uint app, ulong item,
        ulong owner, ulong user, uint count)
    {
        if (!valid || cached || returned != 1 || app != App || item != Parent ||
            owner == 0 || owner != user || count > MaxChildren)
            throw new InvalidOperationException("Unverified Workshop item, account or child query.");
    }

    internal static HashSet<ulong> CheckedChildren(uint reported, ulong[] ids)
    {
        var children = ids.ToHashSet();
        if (reported > MaxChildren || children.Count != reported || ids.Length != reported ||
            children.Contains(0) || children.Contains(ulong.MaxValue) || children.Contains(Parent))
            throw new InvalidDataException("Invalid or incomplete Workshop child list.");
        return children;
    }

    internal static void CheckRemoval(bool ok, ulong parent, ulong child)
    {
        if (!ok || parent != Parent || child != Child)
            throw new InvalidOperationException("Unconfirmed RemoveDependency callback or wrong item.");
    }

    // Call only after a confirmed content submission. Do not resubmit or remove twice.
    internal static string Finish(HashSet<ulong> before, Func<HashSet<ulong>> read, Action remove)
    {
        var current = read();
        var expected = new HashSet<ulong>(before);
        bool approvedChildWasPresent = expected.Remove(Child);
        if (current.SetEquals(expected)) return "DEPENDENCY_ALREADY_ABSENT_VERIFIED";
        if (!approvedChildWasPresent || !current.SetEquals(before))
            throw new InvalidOperationException("Dependency set changed during upload. No removal attempted.");
        remove();
        if (!read().SetEquals(expected))
            throw new InvalidOperationException("RemoveDependency acknowledged, child set did not verify.");
        return "DEPENDENCY_REMOVED_VERIFIED";
    }
}
