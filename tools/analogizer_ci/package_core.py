#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build an Analogizer variant of a published BAZSET core ZIP.

It copies the author's ROM-free ZIP entry by entry and changes only:
  * Cores/<id>/bitstream.rbf_r  -> the new compressed RBF with the bits of every byte reversed
                                   (the same translation as the author's package_local.py);
  * Cores/<id>/core.json        -> platform id "analogizer" added, cartridge_adapter = 0;
  * Cores/<id>/data.json        -> data slot 10 "analogizer.bin" at 0xF7000000 added;
  * SHA256SUMS.txt (if the ZIP has one) -> the lines of the entries above.
The ROM Builder EXE, START_HERE, artwork, licences and every other entry are copied
byte for byte, so the builder keeps the SHA-256 it was validated with (Golden Rule 61:
the ROM contract does not change, so the passing builder is reused).

Metadata is derived from the JSON inside the ZIP, not copied from the repository, so an
upstream version or date bump is never undone. The repository's own JSON is only
compared (warnings).
"""
import argparse
import hashlib
import json
import sys
import zipfile
from pathlib import Path

REV = bytes(int(f"{n:08b}"[::-1], 2) for n in range(256))
FORBIDDEN = (".rom", ".sof", ".nv", ".eep", ".zip", ".7z", ".rbf")
MAX_OTHER_ENTRY = 16 * 1024 * 1024
RBF_MIN, RBF_MAX = 256 * 1024, 8 * 1024 * 1024


def sha(b):
    return hashlib.sha256(b).hexdigest()


def dump(obj):
    return (json.dumps(obj, indent=2) + "\n").encode()


def fail(msg):
    print("::error::" + msg)
    sys.exit(1)


def warn(msg):
    print("::warning::" + msg)


def slot_def(slot_id, address):
    # Same definition as the hand-made Analogizer cores of the fork.
    return {
        "name": "Analogizer config",
        "id": slot_id,
        "required": False,
        "parameters": 16777216,
        "filename": "analogizer.bin",
        "extensions": ["bin"],
        "address": address,
        "nonvolatile": False,
    }


def to_core_json(obj):
    changes = []
    md = obj["core"]["metadata"]
    if "analogizer" not in md["platform_ids"]:
        md["platform_ids"].append("analogizer")
        changes.append("platform_ids += analogizer")
    hw = obj["core"]["framework"].setdefault("hardware", {})
    if hw.get("cartridge_adapter") != 0 or isinstance(hw.get("cartridge_adapter"), bool):
        changes.append("cartridge_adapter %r -> 0" % (hw.get("cartridge_adapter"),))
        hw["cartridge_adapter"] = 0  # JSON integer: the Library validator accepts only -1 or 0
    return obj, changes


def to_data_json(obj, slot_id, address):
    changes = []
    slots = obj["data"]["data_slots"]
    want = slot_def(slot_id, address)
    for s in slots:
        same_id = s.get("id") == slot_id
        same_addr = str(s.get("address", "")).lower() == address.lower()
        is_cfg = s.get("filename") == "analogizer.bin"
        if is_cfg and same_id and same_addr:
            return obj, changes  # already there
        if same_id or same_addr or is_cfg:
            fail(
                "data slot collision with %r (id %r, address %r): choose another "
                "config_slot_id/config_address for this core" % (s.get("name"), s.get("id"), s.get("address"))
            )
    slots.append(want)
    changes.append("data slot %d analogizer.bin @ %s added" % (slot_id, address))
    return obj, changes


def norm_core(obj):
    obj = json.loads(json.dumps(obj))
    md = obj["core"]["metadata"]
    md.pop("version", None)
    md.pop("date_release", None)
    return obj


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-zip", required=True)
    ap.add_argument("--rbf", required=True, help="compressed RBF (not bit reversed)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--slot-id", type=int, default=10)
    ap.add_argument("--address", default="0xF7000000")
    ap.add_argument("--metadata-dir", default="", help="repo folder with core.json/data.json to compare")
    args = ap.parse_args()

    base_path, rbf_path, out = Path(args.base_zip), Path(args.rbf), Path(args.out)
    if not base_path.is_file():
        fail("base ZIP not found: %s" % base_path)
    if not rbf_path.is_file():
        fail("RBF not found: %s" % rbf_path)
    if out.exists():
        fail("refusing to overwrite %s" % out)

    raw = rbf_path.read_bytes()
    if not RBF_MIN < len(raw) < RBF_MAX:
        fail("RBF size %d is outside %d..%d bytes; is it the compressed RBF?" % (len(raw), RBF_MIN, RBF_MAX))

    with zipfile.ZipFile(base_path) as zin:
        infos = zin.infolist()
        data = {i.filename: zin.read(i.filename) for i in infos}
    names = [i.filename for i in infos]

    cores = [n for n in names if n.startswith("Cores/") and n.count("/") == 2 and n.endswith("/core.json")]
    if len(cores) != 1:
        fail("expected exactly one Cores/<id>/core.json in the base ZIP, found %r" % cores)
    core_dir = cores[0].rsplit("/", 1)[0] + "/"
    p_core, p_data, p_bit = core_dir + "core.json", core_dir + "data.json", core_dir + "bitstream.rbf_r"
    for p in (p_data, p_bit):
        if p not in data:
            fail("base ZIP has no %s" % p)

    for n, b in data.items():
        low = n.lower()
        if low.endswith(FORBIDDEN):
            fail("forbidden entry in package (ROM/intermediate data): %s" % n)
        if n != p_bit and len(b) > MAX_OTHER_ENTRY:
            fail("entry unusually large for a ROM-free package: %s (%d bytes)" % (n, len(b)))

    core_obj = json.loads(data[p_core])
    data_obj = json.loads(data[p_data])
    core_obj, c1 = to_core_json(core_obj)
    data_obj, c2 = to_data_json(data_obj, args.slot_id, args.address)

    if args.metadata_dir:
        md = Path(args.metadata_dir)
        for name, derived, normaliser in (
            ("core.json", core_obj, norm_core),
            ("data.json", data_obj, lambda o: o),
        ):
            f = md / name
            if not f.is_file():
                warn("%s not found in %s; metadata comparison skipped" % (name, md))
                continue
            try:
                repo_obj = json.loads(f.read_text())
            except ValueError as e:
                warn("%s: %s" % (f, e))
                continue
            if normaliser(repo_obj) != normaliser(derived):
                warn(
                    "%s in the repository differs from the Analogizer JSON derived from the ZIP "
                    "(version/date ignored). The ZIP uses the derived one; sync the repository copy." % f
                )

    new = {
        p_core: dump(core_obj),
        p_data: dump(data_obj),
        p_bit: raw.translate(REV),
    }

    sums = "SHA256SUMS.txt"
    if sums in data:
        lines = []
        for line in data[sums].decode().splitlines():
            h, _, path = line.partition("  ")
            lines.append("%s  %s" % (sha(new[path]), path) if path in new else line)
        new[sums] = ("\n".join(lines) + "\n").encode()

    with zipfile.ZipFile(out, "x") as zout:
        for info in infos:
            zi = zipfile.ZipInfo(info.filename, info.date_time)
            zi.compress_type = info.compress_type
            zi.external_attr = info.external_attr
            zout.writestr(zi, new.get(info.filename, data[info.filename]))

    with zipfile.ZipFile(out) as z:
        if z.testzip() is not None:
            fail("ZIP integrity check failed")
        if [i.filename for i in z.infolist()] != names:
            fail("entry list changed")
        for n in names:
            want = new.get(n, data[n])
            if z.read(n) != want:
                fail("verification mismatch: %s" % n)

    receipt = {
        "core_dir": core_dir,
        "base_zip": str(base_path),
        "base_zip_sha256": sha(base_path.read_bytes()),
        "output_zip": out.name,
        "output_zip_sha256": sha(out.read_bytes()),
        "rbf_sha256": sha(raw),
        "rbf_size": len(raw),
        "bitstream_entry_sha256": sha(new[p_bit]),
        "base_bitstream_size": len(data[p_bit]),
        "changed_entries": sorted(new),
        "copied_byte_identical": len(names) - len(new),
        "metadata_changes": c1 + c2,
    }
    Path(str(out) + ".receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
