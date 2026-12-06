"""Verify that all staged .pck files are valid Godot 4.5.1 PCK v3 archives."""
import pathlib
import struct
import sys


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
            for _ in range(cnt):
                plen = struct.unpack("<I", f.read(4))[0]
                raw = f.read(plen).rstrip(b"\x00").decode("utf-8", "replace")
                off, sz = struct.unpack("<QQ", f.read(16))
                f.read(16)
                f.read(4)
                entries.append(raw)
        print(f"  OK {pck.name:24s} magic={magic.decode()} PCK=v{ver} Godot={maj}.{min_}.{pat} files={cnt:3d} size={pck.stat().st_size/1024:.1f}KB")
        for e in entries:
            print(f"       - {e}")
            assert not e.lower().endswith(".dll"), f"Editor DLL leaked into PCK: {e}"
        assert magic == b"GDPC" and ver == 3 and (maj, min_, pat) == (4, 5, 1), f"Invalid PCK header: {pck}"


if __name__ == "__main__":
    verify_dir(pathlib.Path(sys.argv[1]))
