using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;

// Only these version-specific images may be updated. The six original previews
// have to be identifiable in order, even if an update image has moved.
internal sealed class ShowcaseBatch : IDisposable
{
    private const string Option = "--update-showcase";
    private const string CountOption = "--showcase-count";
    private const string FixedSlotsOption = "--fixed-showcase-slots";
    private static readonly string[] History = {
        "01_hakimi.jpg", "02_cards.jpg", "03_combat.jpg",
        "04_expressions.jpg", "05_relics.jpg", "06_campfire.jpg"
    };
    private readonly List<FileStream> files = new();
    private readonly bool fixedSlots;
    private uint?[]? slots;

    private ShowcaseBatch(bool fixedSlots) => this.fixedSlots = fixedSlots;
    public void Dispose()
    {
        foreach (var file in files) file.Dispose();
    }

    // Keep every reviewed image read-locked through the async Steam submission.
    public static ShowcaseBatch? Open(string[] args)
    {
        foreach (string option in new[] { Option, CountOption, FixedSlotsOption }) {
            if (args.Any(a => a.StartsWith(option, StringComparison.OrdinalIgnoreCase) && a != option) ||
                Array.IndexOf(args, option) != Array.LastIndexOf(args, option))
                throw new ArgumentException($"Malformed or duplicate {option}.");
        }
        int i = Array.IndexOf(args, Option);
        int j = Array.IndexOf(args, CountOption);
        bool exact = args.Contains(FixedSlotsOption);
        if (i < 0 && j < 0 && !exact) return null;
        if (i < 0 || args.Contains("--replace-gallery") ||
            i + 1 >= args.Length || !Path.IsPathFullyQualified(args[i + 1]))
            throw new ArgumentException("Supply exactly one absolute showcase path without --replace-gallery.");
        if (j >= 0 && (j + 1 >= args.Length || args[j + 1] is not ("2" or "3" or "4")))
            throw new ArgumentException("--showcase-count must be 2, 3 or 4. Omit it for one image.");
        int count = j < 0 ? 1 : int.Parse(args[j + 1], System.Globalization.CultureInfo.InvariantCulture);
        string first = Path.GetFullPath(args[i + 1]);
        string name = Path.GetFileName(first);
        if (name != "07_update.gif" && (count != 1 || name is not ("07_update.jpg" or "07_update.png")))
            throw new ArgumentException("Expected 07_update.gif. Single images may also use .jpg or .png.");

        var batch = new ShowcaseBatch(exact);
        try {
            batch.OpenImage(first);
            for (int n = 8; n < 7 + count; n++)
                batch.OpenImage(Path.Combine(Path.GetDirectoryName(first)!, $"{n:D2}_update.gif"));
            return batch;
        } catch {
            batch.Dispose();
            throw;
        }
    }

    private void OpenImage(string path)
    {
        if ((File.GetAttributes(path) & (FileAttributes.ReparsePoint | FileAttributes.Directory)) != 0)
            throw new InvalidDataException("Showcase must be a regular file.");
        var stream = File.Open(path, FileMode.Open, FileAccess.Read, FileShare.Read);
        files.Add(stream);
        if (stream.Length is <= 0 or >= 1_000_000)
            throw new InvalidDataException("Showcase must be nonempty and smaller than 1,000,000 bytes.");
        ImageCheck.Validate(stream, Path.GetExtension(path));
    }

    public bool CanCover(uint count) => fixedSlots
        ? count == History.Length + files.Count
        : count >= History.Length && count <= History.Length + files.Count;

    // A null index means append. Reject any remote slot not covered by this batch,
    // including an older version with more images or a different file extension.
    public void ResolveSlots(IReadOnlyList<(string Name, bool IsImage)> entries)
    {
        slots = null;
        var resolved = new uint?[files.Count];
        int seen = 0;
        for (int i = 0; i < entries.Count; i++) {
            var (name, isImage) = entries[i];
            if (!isImage) throw new InvalidDataException("Unexpected non-image Workshop preview.");
            if (seen < History.Length && name == History[seen]) {
                seen++;
                continue;
            }
            int target = files.FindIndex(file => Path.GetFileName(file.Name) == name);
            if (target < 0 || resolved[target].HasValue)
                throw new InvalidDataException("Unknown, reordered or duplicate Workshop preview. Cancelled.");
            resolved[target] = (uint)i;
        }
        if (seen != History.Length)
            throw new InvalidDataException("Incomplete Workshop preview list. Cancelled.");
        if (fixedSlots) {
            for (int i = 0; i < resolved.Length; i++) {
                if (resolved[i] != (uint)(History.Length + i))
                    throw new InvalidDataException("Reviewed gallery order changed. No images appended or moved.");
            }
        }
        slots = resolved;
    }

    // Stage indexed replacements before any appends. Never submit a partial batch.
    public void Stage(Func<uint?, string, bool> setPreview)
    {
        var indices = slots ?? throw new InvalidOperationException("Showcase gallery not verified.");
        foreach (int i in Enumerable.Range(0, files.Count).OrderBy(i => indices[i] is null)) {
            if (!setPreview(indices[i], files[i].Name))
                throw new InvalidOperationException("Showcase preview rejected. Submission cancelled.");
        }
    }

    // The Windows publisher targets plain net9.0. Use the OS image decoder directly,
    // without a desktop-framework dependency or a filename-only format check.
    private static class ImageCheck
    {
        [StructLayout(LayoutKind.Sequential)]
        private struct StartupInput {
            public uint Version;
            public IntPtr DebugEvent;
            public int SuppressBackgroundThread;
            public int SuppressExternalCodecs;
        }

        [DllImport("gdiplus.dll")] private static extern int GdiplusStartup(out nuint token, ref StartupInput input, IntPtr output);
        [DllImport("gdiplus.dll")] private static extern void GdiplusShutdown(nuint token);
        [DllImport("gdiplus.dll", CharSet = CharSet.Unicode, ExactSpelling = true)]
        private static extern int GdipLoadImageFromFile(string path, out IntPtr image);
        [DllImport("gdiplus.dll")] private static extern int GdipDisposeImage(IntPtr image);
        [DllImport("gdiplus.dll")] private static extern int GdipImageForceValidation(IntPtr image);
        [DllImport("gdiplus.dll")] private static extern int GdipGetImageRawFormat(IntPtr image, out Guid format);
        [DllImport("gdiplus.dll")] private static extern int GdipImageGetFrameCount(IntPtr image, ref Guid dimension, out uint frames);
        [DllImport("gdiplus.dll")] private static extern int GdipImageSelectActiveFrame(IntPtr image, ref Guid dimension, uint index);

        private static void Check(int result)
        {
            if (result != 0) throw new InvalidDataException($"Invalid showcase image (decoder status {result}).");
        }

        public static void Validate(FileStream file, string extension)
        {
            if (!OperatingSystem.IsWindows())
                throw new PlatformNotSupportedException("Showcase verification requires the Windows publisher.");
            // GDI+ may tolerate truncated files. Also require the correct file terminator.
            (Guid expected, byte[] tail) = extension switch {
                ".gif" => (new Guid("b96b3cb0-0728-11d3-9d7b-0000f81ef32e"), new byte[] { 0x3b }),
                ".jpg" => (new Guid("b96b3cae-0728-11d3-9d7b-0000f81ef32e"), new byte[] { 0xff, 0xd9 }),
                ".png" => (new Guid("b96b3caf-0728-11d3-9d7b-0000f81ef32e"),
                    new byte[] { 0, 0, 0, 0, 73, 69, 78, 68, 174, 66, 96, 130 }),
                _ => throw new InvalidDataException("Unsupported showcase format.")
            };
            var end = new byte[tail.Length];
            if (file.Length < end.Length || RandomAccess.Read(file.SafeFileHandle, end, file.Length - end.Length) != end.Length ||
                !end.AsSpan().SequenceEqual(tail))
                throw new InvalidDataException("Incorrect or missing image terminator.");

            var options = new StartupInput { Version = 1, SuppressExternalCodecs = 1 };
            Check(GdiplusStartup(out var token, ref options, IntPtr.Zero));
            try {
                Check(GdipLoadImageFromFile(file.Name, out var image));
                try {
                    Check(GdipGetImageRawFormat(image, out var actual));
                    if (actual != expected) throw new InvalidDataException("Showcase format does not match the filename.");
                    if (extension == ".gif") {
                        var time = new Guid("6aedbd6d-3fb5-418a-83a6-7f45229dc872");
                        Check(GdipImageGetFrameCount(image, ref time, out uint count));
                        if (count == 0) throw new InvalidDataException("GIF has no frames.");
                        for (uint i = 0; i < count; i++) {
                            Check(GdipImageSelectActiveFrame(image, ref time, i));
                            Check(GdipImageForceValidation(image));
                        }
                    } else {
                        Check(GdipImageForceValidation(image));
                    }
                } finally { GdipDisposeImage(image); }
            } finally { GdiplusShutdown(token); }
        }
    }
}
