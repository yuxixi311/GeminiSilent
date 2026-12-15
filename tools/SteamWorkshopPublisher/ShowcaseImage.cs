using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;

// The current six Workshop images are never addressed by the single-file update.
// Fail closed if the gallery we reviewed cannot be identified by its original names.
internal sealed class ShowcaseImage : IDisposable
{
    private const string Option = "--update-showcase";
    private static readonly string[] History = {
        "01_hakimi.jpg", "02_cards.jpg", "03_combat.jpg",
        "04_expressions.jpg", "05_relics.jpg", "06_campfire.jpg"
    };
    private readonly FileStream lease;
    public string FilePath => lease.Name;
    public string FileName => Path.GetFileName(FilePath);

    private ShowcaseImage(FileStream file) => lease = file;
    public void Dispose() => lease.Dispose();

    // Keep the reviewed bytes read-locked until the async Steam submission completes.
    public static ShowcaseImage? Open(string[] args)
    {
        if (args.Any(a => a.StartsWith(Option, StringComparison.OrdinalIgnoreCase) && a != Option))
            throw new ArgumentException("Expected --update-showcase <absolute image path>.");
        int i = Array.IndexOf(args, Option);
        if (i < 0) return null;
        if (i != Array.LastIndexOf(args, Option) || args.Contains("--replace-gallery") ||
            i + 1 >= args.Length || !Path.IsPathFullyQualified(args[i + 1]))
            throw new ArgumentException("Supply exactly one absolute showcase path without --replace-gallery.");

        string path = Path.GetFullPath(args[i + 1]);
        string name = Path.GetFileName(path);
        if (name is not ("07_update.gif" or "07_update.jpg" or "07_update.png"))
            throw new ArgumentException("Expected 07_update.gif, 07_update.jpg or 07_update.png.");
        if ((File.GetAttributes(path) & (FileAttributes.ReparsePoint | FileAttributes.Directory)) != 0)
            throw new InvalidDataException("Showcase must be a regular file.");

        var stream = File.Open(path, FileMode.Open, FileAccess.Read, FileShare.Read);
        try {
            if (stream.Length is <= 0 or >= 1_000_000)
                throw new InvalidDataException("Showcase must be nonempty and smaller than 1,000,000 bytes.");
            ImageCheck.Validate(stream, Path.GetExtension(name));
            return new ShowcaseImage(stream);
        } catch {
            stream.Dispose();
            throw;
        }
    }

    // Return null only when the complete six-image history is present with no update.
    // A future update may move in the list, so use the returned index, never a constant.
    public uint? ResolveSlot(IReadOnlyList<(string Name, bool IsImage)> entries)
    {
        uint? slot = null;
        int seen = 0;
        for (int i = 0; i < entries.Count; i++) {
            var (name, isImage) = entries[i];
            if (!isImage) throw new InvalidDataException("Unexpected non-image Workshop preview.");
            if (name == FileName && slot is null) {
                slot = (uint)i;
            } else if (seen < History.Length && name == History[seen]) {
                seen++;
            } else {
                throw new InvalidDataException("Unknown, reordered or duplicate Workshop preview. Cancelled.");
            }
        }
        if (seen != History.Length)
            throw new InvalidDataException("Incomplete Workshop preview list. Cancelled.");
        return slot;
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
