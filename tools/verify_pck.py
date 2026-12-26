"""Verify that all staged .pck files are valid Godot 4.5.1 PCK v3 archives."""
import json
import pathlib
import struct
import sys


KILL_CLIPS = {
    f"gemini_silent_icons/kill_show/kill_{kind}/{phase}.ogv"
    for kind in ("grand_finale", "poison", "shiv")
    for phase in ("action", "loop")
}


def verify_kill_clips(f, clips, base, dir_off):
    # A .ogv.uid sidecar or an unexpanded Git LFS pointer cannot play a movie.
    missing = KILL_CLIPS.difference(clips)
    if missing:
        raise ValueError("Missing kill-show videos: " + ", ".join(sorted(missing)))
    for name, (off, size) in clips.items():
        if size < 4 or base + off + size > dir_off:
            raise ValueError(f"Empty or out-of-bounds kill-show video: {name}")
        f.seek(base + off)
        if f.read(4) != b"OggS":
            raise ValueError(f"Missing Ogg signature: {name}")


SKIN_DECLARATION = "GeminiSilent/animations/characters/silent/skin.json"


def verify_skin(f, declaration, entries, base, dir_off):
    """Sts2SkinManager indexes the character path and treats the mod-id root as private."""
    if declaration is None:
        raise ValueError("Missing Silent discovery declaration: " + SKIN_DECLARATION)
    off, size = declaration
    if not 0 < size <= 4096 or base + off + size > dir_off:
        raise ValueError("Out-of-bounds skin declaration")
    f.seek(base + off)
    data = json.loads(f.read(size))
    required = {
        "id": "res://" + SKIN_DECLARATION,
        "provider": "GeminiSilent", "character": "silent",
        "skeleton": "res://gemini_silent/skeleton/hakimi_skel_data.tres",
        "director": "res://gemini_silent/scripts/hakimi_director.gd",
    }
    if not isinstance(data, dict) or not required.items() <= data.items():
        raise ValueError("Invalid provider, character, namespace or resources in " + SKIN_DECLARATION)
    for key in ("skeleton", "director"):
        if data[key].removeprefix("res://") not in entries:
            raise ValueError("Missing declared resource: " + data[key])


def verify_dir(stage_root: pathlib.Path) -> None:
    pcks = sorted(stage_root.rglob("*.pck"))
    assert pcks, f"No .pck files found in {stage_root}"
    for pck in pcks:
        with open(pck, "rb") as f:
            magic = f.read(4)
            ver, maj, min_, pat = struct.unpack("<4I", f.read(16))
            flags, base = struct.unpack("<IQ", f.read(12))
            dir_off = struct.unpack("<Q", f.read(8))[0]
            f.seek(dir_off)
            cnt = struct.unpack("<I", f.read(4))[0]
            entries = []
            clips = {}
            declaration = None
            for _ in range(cnt):
                plen = struct.unpack("<I", f.read(4))[0]
                raw = f.read(plen).rstrip(b"\x00").decode("utf-8", "replace")
                off, sz = struct.unpack("<QQ", f.read(16))
                f.read(16)
                f.read(4)
                entries.append(raw)
                if raw == SKIN_DECLARATION:
                    if declaration is not None:
                        raise ValueError("Duplicate skin declaration")
                    declaration = (off, sz)
                if raw in KILL_CLIPS:
                    clips[raw] = (off, sz)
            if pck.name.casefold() == "geminisilent.pck":
                verify_skin(f, declaration, entries, base, dir_off)
            if pck.name.casefold() == "geminisilenticons.pck":
                verify_kill_clips(f, clips, base, dir_off)
        print(f"  OK {pck.name:24s} magic={magic.decode()} PCK=v{ver} Godot={maj}.{min_}.{pat} files={cnt:3d} size={pck.stat().st_size/1024:.1f}KB")
        for e in entries:
            print(f"       - {e}")
            assert not e.lower().endswith(".dll"), f"Editor DLL leaked into PCK: {e}"
        assert magic == b"GDPC" and ver == 3 and (maj, min_, pat) == (4, 5, 1), f"Invalid PCK header: {pck}"


if __name__ == "__main__":
    verify_dir(pathlib.Path(sys.argv[1]))
