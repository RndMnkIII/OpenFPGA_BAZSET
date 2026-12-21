#!/usr/bin/env python3
"""EXPRO02 Pocket asset builder (no ROM data or download functions)."""
# SPDX-License-Identifier: GPL-3.0-only
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import re
import struct
import sys
import tempfile
import xml.etree.ElementTree as ET
import zipfile
import zlib

ROOT = Path(__file__).resolve().parents[1]
MRA_DIR = ROOT / "reference" / "B96" / "mra"
CATALOG = ROOT / "docs" / "COMPATIBILITY_TARGETS.json"
MAGIC = b"EXP2"
VERSION = 1
BODY_BYTES = 0xB00000
HEADER_BYTES = 16
ASSET_BYTES = HEADER_BYTES + BODY_BYTES


class BuildError(ValueError):
    """A missing or invalid source/configuration."""


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def catalog():
    rows = json.loads(CATALOG.read_text(encoding="utf-8-sig"))
    by_set = {r["setname"]: r for r in rows}
    if len(rows) != 34 or len(by_set) != 34:
        raise BuildError("Expected exactly 34 locked B96 MRA sets")
    return by_set


def mra_for(row):
    filename = row["mra"]
    if Path(filename).name != filename:
        raise BuildError("Invalid MRA filename in catalog")
    raw = (MRA_DIR / filename).read_bytes()
    if sha256(raw) != row["mra_sha256"].lower():
        raise BuildError(f"Source lock mismatch: {filename}")
    root = ET.fromstring(raw)
    if root.tag != "misterromdescription" or root.findtext("setname") != row["setname"]:
        raise BuildError(f"Invalid MRA identity: {filename}")
    roms = root.findall("rom[@index='0']")
    selectors = root.findall("rom[@index='1']")
    if len(roms) != 1 or len(selectors) != 1 or len(selectors[0]) != 1:
        raise BuildError(f"Invalid ROM layout: {filename}")
    selector = selectors[0][0]
    if selector.tag != "part" or selector.attrib:
        raise BuildError("Invalid selector part")
    meta_raw = bytes.fromhex(selector.text or "")
    if len(meta_raw) != 1:
        raise BuildError("Expected one-byte selector")
    meta = meta_raw[0]
    if meta != row["metadata_byte"] or meta & 0x30 or (meta & 0xf) > 8:
        raise BuildError("Unsupported/mismatched B96 board metadata")
    archives = roms[0].get("zip", "").split("|")
    if any(not re.fullmatch(r"[a-zA-Z0-9_]+\.zip", a) for a in archives):
        raise BuildError("Invalid MRA ZIP list")
    return roms[0], meta, archives


class RomSource:
    """Index local ZIPs only. A declared archive's member may be in a merged subfolder."""
    def __init__(self, directory):
        self.directory = Path(directory)
        if not self.directory.is_dir():
            raise BuildError(f"ROM directory does not exist: {directory}")
        self.paths = {}
        for p in self.directory.iterdir():
            if p.is_file() and p.suffix.lower() == ".zip":
                key = p.name.lower()
                if key in self.paths:
                    raise BuildError(f"Ambiguous ZIP filename: {p.name}")
                self.paths[key] = p
        self.index_cache = {}

    def _index(self, archive):
        key = archive.lower()
        if key not in self.paths:
            return {}
        if key not in self.index_cache:
            mapping = {}
            path = self.paths[key]
            try:
                with zipfile.ZipFile(path) as zf:
                    for zi in zf.infolist():
                        if not zi.is_dir():
                            mapping.setdefault(zi.CRC & 0xffffffff, []).append(zi)
            except (OSError, zipfile.BadZipFile) as e:
                raise BuildError(f"Invalid ZIP {path.name}: {e}") from e
            self.index_cache[key] = mapping
        return self.index_cache[key]

    def get(self, name, crc, archives, *, remaining):
        candidates = []
        for ordinal, archive in enumerate(archives):
            for zi in self._index(archive).get(crc, []):
                # MiSTer uses CRC lookup; exact member basename is a tiebreaker.
                basename = zi.filename.replace(chr(92), "/").rsplit("/", 1)[-1]
                candidates.append((basename.lower() != name.lower(), ordinal, zi.filename, archive, zi))
        # Prefer the MRA's ZIP order; duplicates by CRC in other archives are allowed.
        candidates.sort(key=lambda c: (c[1], c[0], c[2]))
        if not candidates:
            raise BuildError(f"Missing ROM {name} (CRC {crc:08x}) in {' | '.join(archives)}")
        errors = []
        for _, _, _, archive, zi in candidates:
            if zi.file_size <= 0 or zi.file_size > remaining:
                errors.append(f"{archive}/{zi.filename}: invalid size {zi.file_size}")
                continue
            try:
                with zipfile.ZipFile(self.paths[archive.lower()]) as zf:
                    with zf.open(zi) as f:
                        data = f.read(remaining + 1)
                if len(data) != zi.file_size or len(data) > remaining or zlib.crc32(data) & 0xffffffff != crc:
                    raise BuildError("decoded data failed CRC or size check")
                return data
            except (OSError, RuntimeError, zipfile.BadZipFile, BuildError) as e:
                errors.append(f"{archive}/{zi.filename}: {e}")
        raise BuildError(f"Unreadable ROM {name} (CRC {crc:08x}): {'; '.join(errors)}")


def emit_part(node, source, archives, remaining):
    attrs = set(node.attrib)
    attrs.discard("map")  # map is consumed by enclosing interleave only
    if attrs == {"repeat"}:
        n = int(node.get("repeat"), 0)
        pattern = bytes.fromhex(node.text or "")
        if not pattern or n <= 0 or n > remaining:
            raise BuildError("Invalid constant/fill length")
        return (pattern * ((n + len(pattern) - 1) // len(pattern)))[:n]
    if attrs != {"name", "crc"}:
        raise BuildError(f"Unsupported part attributes: {node.attrib}")
    if not re.fullmatch(r"[0-9a-fA-F]{8}", node.get("crc", "")):
        raise BuildError("Invalid declared chip CRC")
    return source.get(node.get("name"), int(node.get("crc"), 16), archives, remaining=remaining)


def emit_interleave(node, source, archives, remaining):
    if node.attrib not in ({"input": "8", "output": "16"}, {"output": "16"}) or any(p.tag != "part" for p in node):
        raise BuildError("Unsupported MRA interleave")
    parts = list(node)
    if len(parts) == 1 and parts[0].get("map") in ("12", "21") and node.attrib == {"output": "16"}:
        data = emit_part(parts[0], source, archives, remaining)
        if len(data) % 2:
            raise BuildError("Odd word-swap length")
        if parts[0].get("map") == "21":
            return data
        out = bytearray(len(data))
        out[0::2] = data[1::2]
        out[1::2] = data[0::2]
        return out
    if node.attrib != {"input": "8", "output": "16"}:
        raise BuildError("Unsupported narrow lane map")
    lanes = {}
    for part in parts:
        mp = int(part.get("map", "0"), 16)
        if mp not in (1, 0x10) or mp in lanes:
            raise BuildError("Invalid or duplicate interleave lane")
        lanes[mp] = emit_part(part, source, archives, remaining // 2)
    if set(lanes) != {1, 0x10} or len(lanes[1]) != len(lanes[0x10]):
        raise BuildError("Missing or unequal interleave lanes")
    out = bytearray(len(lanes[1]) * 2)
    out[0::2] = lanes[1]
    out[1::2] = lanes[0x10]
    return out


def make_payload(rom, source, archives, expected=BODY_BYTES):
    out = bytearray()
    for node in rom:
        remaining = expected - len(out)
        if node.tag == "part":
            if node.get("map"):
                raise BuildError("Mapped part outside interleave")
            out.extend(emit_part(node, source, archives, remaining))
        elif node.tag == "interleave":
            out.extend(emit_interleave(node, source, archives, remaining))
        else:
            raise BuildError(f"Unsupported MRA element {node.tag}")
        if len(out) > expected:
            raise BuildError("Payload exceeds fixed image aperture")
    if len(out) != expected:
        raise BuildError(f"Payload length mismatch: {len(out):#x}, expected {expected:#x}")
    return out


def make_header(meta):
    if not 0 <= meta <= 255 or meta & 0x30 or (meta & 0xf) > 8:
        raise BuildError("Invalid board selector")
    return struct.pack(">4sBBHII", MAGIC, meta, VERSION, 0, BODY_BYTES, 0)


def build_asset(row, source):
    rom, meta, archives = mra_for(row)
    payload = make_payload(rom, source, archives)
    return make_header(meta), payload


def save_asset(path, header, payload, overwrite=False):
    path = Path(path)
    if path.exists() and not overwrite:
        raise BuildError(f"Output already exists: {path}")
    if len(header) != HEADER_BYTES or len(payload) != BODY_BYTES:
        raise BuildError("Incorrect output container size")
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = None
    try:
        with tempfile.NamedTemporaryFile(prefix=".exp2-", suffix=".tmp", dir=path.parent, delete=False) as f:
            tmp = Path(f.name)
            f.write(header)
            f.write(payload)
        if tmp.stat().st_size != ASSET_BYTES:
            raise BuildError("Short output write")
        if path.exists() and not overwrite:
            raise BuildError(f"Output already exists: {path}")
        tmp.replace(path)
    finally:
        if tmp is not None and tmp.exists():
            tmp.unlink()


def output_filename(row):
    name = row["name"].strip()
    if not name or any(c in name for c in '<>:"/\\|?*') or name[-1] == ".":
        raise BuildError("Unsafe output title")
    return name + ".bin"


def main(argv=None):
    ap = argparse.ArgumentParser(description="Build local owner-ROM EXP2 assets for EXPRO02 Pocket.")
    ap.add_argument("--list", action="store_true", help="List the 34 MAME set names and titles")
    ap.add_argument("--rom-dir", type=Path, help="Directory containing local merged/split ROM ZIPs")
    ap.add_argument("--out-dir", type=Path, help="Output folder (ignored for --verify-only)")
    ap.add_argument("--all", action="store_true", help="Build all 34 titles")
    ap.add_argument("--verify-only", action="store_true", help="Validate and report CRC without writing ROM data")
    ap.add_argument("--overwrite", action="store_true", help="Replace previously built assets")
    ap.add_argument("sets", nargs="*", help="MAME set name(s)")
    args = ap.parse_args(argv)
    try:
        rows = catalog()
        if args.list:
            for row in sorted(rows.values(), key=lambda r: r["name"]):
                print(f'{row["setname"]:12s} {row["name"]}')
            return 0
        if not args.rom_dir or (not args.out_dir and not args.verify_only):
            ap.error("--rom-dir and --out-dir are required (--verify-only omits output)")
        if args.all and args.sets:
            ap.error("--all and explicit set names are mutually exclusive")
        wanted = sorted(rows, key=lambda s: rows[s]["name"]) if args.all else args.sets
        if not wanted:
            ap.error("provide --all or one or more MAME set names")
        if any(s not in rows for s in wanted):
            ap.error("unknown set name; use --list")
        source = RomSource(args.rom_dir)
        failures = 0
        for setname in wanted:
            row = rows[setname]
            try:
                header, payload = build_asset(row, source)
                if not args.verify_only:
                    save_asset(args.out_dir / output_filename(row), header, payload, args.overwrite)
                print(f'PASS {setname:12s} {ASSET_BYTES:#x} bytes selector={header[4]:02x} payload_crc={zlib.crc32(payload) & 0xffffffff:08x}')
            except (OSError, ValueError, RuntimeError, ET.ParseError) as e:
                print(f"FAIL {setname}: {e}", file=sys.stderr)
                failures += 1
        print(f"SUMMARY {len(wanted)-failures}/{len(wanted)} passed; {'no files written' if args.verify_only else 'assets built locally'}")
        return int(bool(failures))
    except (OSError, ValueError, RuntimeError, ET.ParseError) as e:
        print(f"ERROR: {e}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
