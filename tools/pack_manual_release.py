"""Build and read back a deterministic single-folder ZIP from a verified flat bundle.

python -B tools/pack_manual_release.py FLAT OUTPUT.zip --version 1.1.0
A sibling sealed-sha256.json is checked automatically. --seal selects an explicit
seal. SHA-256 values are printed as JSON, never placed in the install directory.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import stat
import struct
import tempfile
import zipfile


MOD = "GeminiSilent"
MANIFEST = f"{MOD}.json"
EXTRAS = [f"{MOD}{kind}.pck" for kind in ("Cards", "Icons", "Text")]
FILES = (f"{MOD}.dll", MANIFEST, f"{MOD}.pck", *EXTRAS, "mod_image.png")
PCK_HEADER = b"GDPC" + struct.pack("<4I", 3, 4, 5, 1)
STAMP = (1980, 1, 1, 0, 0, 0)
CHUNK = 1024 * 1024


def sha256(stream):
    digest = hashlib.sha256()
    for block in iter(lambda: stream.read(CHUNK), b""):
        digest.update(block)
    return digest.hexdigest()


def digest_file(path):
    with path.open("rb") as stream:
        return sha256(stream)


def checked_path(path, *, output=False):
    """Check every existing component before normalizing it, including junctions."""
    path = Path(path).absolute()
    current = Path(path.anchor)
    if path.anchor.startswith(("\\\\", "//")):
        raise ValueError("Use a local path")
    for part in path.parts[1:]:
        if part == "..":
            current = current.parent
            continue
        if ":" in part or part.rstrip(" .") != part:
            raise ValueError("Ambiguous path component")
        if output and part.casefold() in {"steam", "steamapps", "steamlibrary", "mods",
                                          "userdata", "workshop", "slay the spire 2"}:
            raise ValueError("Refusing to write to Steam or a mod installation")
        current /= part
        try:
            info = current.lstat()
        except FileNotFoundError:
            if output:
                continue
            raise
        if stat.S_ISLNK(info.st_mode) or getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT:
            raise ValueError(f"Refusing link or reparse point: {current}")
    return current


def read_object(path):
    def unique(pairs):
        if len({key.casefold() for key, _ in pairs}) != len(pairs):
            raise ValueError(f"Duplicate key in {path.name}")
        return dict(pairs)

    data = json.loads(path.read_bytes().decode("utf-8-sig"), object_pairs_hook=unique)
    if not isinstance(data, dict):
        raise ValueError(f"Invalid object in {path.name}")
    return data


def validate_manifest(meta, version):
    if not re.fullmatch(r"(?:0|[1-9][0-9]*)(?:\.(?:0|[1-9][0-9]*)){2}", version):
        raise ValueError("Expected a three-part release version")
    if meta.get("version") != version or meta.get("id") != MOD:
        raise ValueError("Unexpected mod id or version")
    if (meta.get("dependencies") != [] or "min_game_version" in meta or
            meta.get("has_pck") is not True or meta.get("has_dll") is not True or
            meta.get("affects_gameplay") is not False or meta.get("extra_pcks") != EXTRAS):
        raise ValueError("Expected the dependency-free, cosmetic, four-PCK flat manifest")


def inspect_flat(flat, version):
    if {f.name for f in flat.iterdir()} != set(FILES):
        raise ValueError("Expected exactly seven flat Workshop files with canonical names")
    hashes = {}
    for name in FILES:
        path = checked_path(flat / name)
        if not path.is_file() or not path.stat().st_size:
            raise ValueError(f"Empty or non-regular input: {name}")
        with path.open("rb") as stream:
            if name != MANIFEST:
                magic = PCK_HEADER if name.endswith(".pck") else (
                    b"MZ" if name.endswith(".dll") else b"\x89PNG\r\n\x1a\n")
                if stream.read(len(magic)) != magic:
                    raise ValueError(f"Unexpected file header: {name}")
                stream.seek(0)
            hashes[name] = sha256(stream)
    validate_manifest(read_object(flat / MANIFEST), version)
    return hashes


def verify_zip(path, expected):
    with zipfile.ZipFile(path) as archive:
        if archive.namelist() != [f"{MOD}/{name}" for name in FILES]:
            raise ValueError("Unexpected ZIP layout")
        for name in FILES:
            with archive.open(f"{MOD}/{name}") as stream:
                if sha256(stream) != expected[name]:
                    raise ValueError(f"ZIP readback mismatch: {name}")


def pack(flat, output, version, seal=None):
    flat = checked_path(flat)
    output = checked_path(output, output=True)
    if output.suffix.lower() != ".zip" or output.is_relative_to(flat):
        raise ValueError("Specify a .zip outside the input directory")
    if output.exists() and not output.is_file():
        raise ValueError("Not a regular output file")
    hashes = inspect_flat(flat, version)
    default_seal = flat.parent / "sealed-sha256.json"
    if seal is not None or os.path.lexists(default_seal):
        seal = checked_path(seal if seal is not None else default_seal)
        recorded = read_object(seal)
        selected = {key[5:]: value.lower() if isinstance(value, str) else None
                    for key, value in recorded.items() if key.startswith("flat/")}
        if selected != hashes:
            raise ValueError("The flat bundle does not match the reviewed SHA-256 list")

    output.parent.mkdir(parents=True, exist_ok=True)
    checked_path(output.parent, output=True)
    with tempfile.NamedTemporaryFile(dir=output.parent, prefix=".manual-", delete=False) as tmp:
        scratch = Path(tmp.name)
    try:
        # Stored entries avoid compressor-version drift. No source timestamps, host
        # permissions, directory entries or machine-specific paths reach the ZIP.
        with zipfile.ZipFile(scratch, "w", allowZip64=False) as archive:
            for name in FILES:
                entry = zipfile.ZipInfo(f"{MOD}/{name}", STAMP)
                entry.create_system = 3
                entry.external_attr = (stat.S_IFREG | 0o644) << 16
                entry.compress_type = zipfile.ZIP_STORED
                with checked_path(flat / name).open("rb") as source, archive.open(entry, "w") as dest:
                    shutil.copyfileobj(source, dest, CHUNK)
        verify_zip(scratch, hashes)
        if {f.name for f in flat.iterdir()} != set(FILES):
            raise ValueError("Input directory changed while packaging")
        digest = digest_file(scratch)
        checked_path(output, output=True)
        try:
            # A same-directory hard link publishes the complete file atomically
            # without replacing an existing target, including a concurrent writer.
            os.link(scratch, output)
        except FileExistsError:
            if digest_file(checked_path(output)) != digest:
                raise FileExistsError("Refusing to replace a different archive") from None
        return {"version": version, "archive_sha256": digest, "bytes": scratch.stat().st_size,
                "checked_seal": seal is not None, "files": hashes}
    finally:
        scratch.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("flat", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--version", required=True)
    parser.add_argument("--seal", type=Path)
    args = parser.parse_args()
    try:
        report = pack(args.flat, args.output, args.version, args.seal)
    except (ValueError, OSError, zipfile.BadZipFile, zipfile.LargeZipFile) as error:
        parser.error(str(error))
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
