#!/usr/bin/env python3
"""Checks user-supplied local MAME archives against the original builder's metadata."""
import argparse, hashlib, json, pathlib, sys, zipfile, zlib

def verify(set_id, folder):
    index = json.loads(pathlib.Path(__file__).with_name("required-inputs.json").read_text())
    if set_id not in index:
        raise ValueError("No standard MRA recipe for this set")
    item = index[set_id]
    paths = [pathlib.Path(folder) / n for n in item["archives"]]
    paths = [p for p in paths if p.is_file()]
    if not paths:
        raise ValueError("No matching ZIP found")
    expected = {(int(p["length"]), p.get("crc", p.get("crc32")).lower(), p["sha1"].lower()) for p in item["chips"]}
    found = set()
    for path in paths:
        with zipfile.ZipFile(path) as z:
            for info in z.infolist():
                if info.is_dir():
                    continue
                crc = f"{info.CRC:08x}"
                if not any(info.file_size == n and crc == c for n,c,_ in expected - found):
                    continue
                data = z.read(info)  # also verifies ZIP CRC independently
                key = (len(data), f"{zlib.crc32(data):08x}", hashlib.sha1(data).hexdigest())
                if key in expected:
                    found.add(key)
    missing = expected - found
    if missing:
        raise ValueError("Missing or incorrect ROM chips: " + ", ".join(f"{crc} ({n} bytes)" for n,crc,_ in sorted(missing)))
    return len(found)

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("set")
    ap.add_argument("rom_folder")
    args = ap.parse_args()
    try:
        print(f"PASS: {verify(args.set, args.rom_folder)} required ROM chip hashes")
    except (OSError, ValueError, zipfile.BadZipFile, KeyError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        raise SystemExit(1)
