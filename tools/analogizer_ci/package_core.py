#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build an Analogizer variant of a published BAZSET core ZIP.

It copies the author's ROM-free ZIP entry by entry and changes only:
  * Cores/<id>/bitstream.rbf_r  -> the new compressed RBF with the bits of every byte reversed
                                   (the same translation as the author's package_local.py);
  * Cores/<id>/core.json        -> platform id "analogizer" added, cartridge_adapter = 0;
  * Cores/<id>/data.json        -> data slot 10 "analogizer.bin" at 0xF7000000 added;
  * SHA256SUMS.txt (if the ZIP has one) -> the lines of the entries above.
With --author / --name-suffix the package becomes a separate core that installs next to the
original one: Cores/<author>.<shortname><suffix>/, and any Assets/<platform>/<old id>/ folder
is renamed to the new id (Assets/<platform>/common/ is shared and stays). core.json gets the
new author and shortname (and --url), --icon replaces the author icon (icon.bin), info.txt
gets a notice in front and ANALOGIZER_BUILD.txt is added. Platform ids are not changed. The version stays
the original core's; --release-date sets date_release to the day the build is generated.
The ROM Builder EXE, START_HERE, artwork, licences and every other entry are copied
byte for byte, so the builder keeps the SHA-256 it was validated with (Golden Rule 61:
the ROM contract does not change, so the passing builder is reused).

Metadata is derived from the JSON inside the ZIP, not copied from the repository, so an
upstream version or date bump is never undone. The repository's own JSON is only
compared (warnings).
"""
import argparse
import datetime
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


MAX_NAME = 31  # openfpga-validator 0.7.0: shortname and author at most 31 characters
ICON_SIZE = 2592  # 36 x 36 pixels, 16 bits each, in the Pocket's icon.bin layout


def new_identity(md, author, suffix):
    """Return (author, shortname) of the Analogizer variant; fail if the validator would."""
    short = md["shortname"]
    if suffix and not short.endswith(suffix):
        short += suffix
    author = author or md["author"]
    if len(short) > MAX_NAME or len(author) > MAX_NAME:
        fail("%r / %r is longer than %d characters (the validator rejects it); shorten the suffix or the name" % (author, short, MAX_NAME))
    return author, short


def asset_folder_report(names, renamed_assets, data_obj, analogizer_slot):
    """Say, for every renamed Assets folder, whether anything has to be copied.

    A renamed folder that holds only instance JSON files (the game list) needs no copy when no
    data slot other than the instance-JSON slot and the Analogizer slot is flagged
    core-specific (bit 1 of the slot parameters): the ROMs are then common assets, which the
    original ROM Builder writes to Assets/<platform>/common/ and both cores read. A renamed
    folder that holds anything else (for example roms/) is the folder the ROM Builder fills for
    the original core, so that part has to be copied to the new folder.
    Returns (copy_parts, roms_in_common): copy_parts is a list of (old path, new path) pairs.
    """
    copy_parts = []
    for old, new in renamed_assets:
        firsts = set()
        for n in names:
            if n.startswith(old + "/") and not n.endswith("/"):
                rest = n[len(old) + 1:]
                if "/" in rest or not rest.lower().endswith(".json"):
                    firsts.add(rest.split("/")[0])
        for first in sorted(firsts):
            copy_parts.append(("%s/%s" % (old, first), "%s/%s" % (new, first)))
    core_specific = False
    for s in data_obj["data"]["data_slots"]:
        params = int(str(s.get("parameters", 0)), 0)
        if s.get("id") == analogizer_slot or params & 0x10:
            continue
        if params & 0x2:
            core_specific = True
    return copy_parts, not core_specific


def build_notice(old_id, new_id, display, renamed_assets, has_common, copy_parts, roms_in_common,
                 version=None, release_date=None, date_is_build=False):
    lines = [
        "%s - Analogizer build" % display,
        "Core folder: Cores/%s (the original core is Cores/%s)" % (new_id, old_id),
        "",
        "Community build of the core with Analogizer support (analog video and SNAC",
        "controllers, including N64 pads), made by RndMnkIII. It was not made, tested or",
        "supported by the original author, and it has not been tested on hardware.",
        "It installs next to the original core; it does not replace it.",
        "Version %s is the original core's version. %s" % (
            version, ("Release date %s is the day this build was generated." % release_date)
            if date_is_build else ("Release date %s is the original core's." % release_date)),
        "",
        "Settings: put analogizer.bin (Analogizer Toolbox) in Assets/analogizer/common/.",
        "Without it the core behaves as a normal Pocket core.",
        "",
        "Game data: this ZIP contains no game ROMs. The ROM Builder and START_HERE.txt are",
        "those of the original core and still name the original folders.",
    ]
    if renamed_assets:
        lines += ["This core has its own Assets folder, named after the core folder:"]
        for old, new in renamed_assets:
            lines += ["  %s  (the original core uses %s)" % (new, old)]
        if copy_parts:
            lines += [
                "It reads these game files from its own folder, but the original ROM Builder",
                "writes them to the original core's folder. After building the ROMs, copy:",
            ]
            for old, new in copy_parts:
                lines += ["  %s  ->  %s" % (old, new)]
        elif roms_in_common:
            platform = renamed_assets[0][0].split("/")[1]
            lines += [
                "That folder only holds the game list (.json files). The ROM files are read",
                "from Assets/%s/common/, where the original ROM Builder writes them and" % platform,
                "both cores read them: nothing to copy.",
            ]
        else:
            lines += ["If the games do not show up, copy the files that were made for the",
                      "original core into the new folder."]
    if has_common:
        lines += ["Files in Assets/<platform>/common/ are shared with the original core and",
                  "need no copy."]
    lines += ["", "Source and build record: https://github.com/RndMnkIII/OpenFPGA_BAZSET", ""]
    return "\n".join(lines).encode()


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
    for k in ("version", "date_release", "author", "shortname", "url"):
        md.pop(k, None)
    return obj


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-zip", required=True)
    ap.add_argument("--rbf", required=True, help="compressed RBF (not bit reversed)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--slot-id", type=int, default=10)
    ap.add_argument("--address", default="0xF7000000")
    ap.add_argument("--metadata-dir", default="", help="repo folder with core.json/data.json to compare")
    ap.add_argument("--author", default="", help="author of the Analogizer variant (core folder <author>.<shortname><suffix>)")
    ap.add_argument("--name-suffix", default="", help="appended to the core's shortname, e.g. _Analogizer")
    ap.add_argument("--url", default="", help="metadata url of the variant (at most 63 characters)")
    ap.add_argument("--icon", default="", help="author icon (icon.bin, %d bytes) for the variant" % ICON_SIZE)
    ap.add_argument("--plain", action="store_true", help="diagnostic ZIP of a baseline rebuild: no Analogizer changes (platform id, cartridge adapter, data slot 10); only the bitstream and the identity")
    ap.add_argument("--no-slot", action="store_true", help="diagnostic ZIP: the Analogizer core.json changes, but no data slot 10 (for builds whose slot router is disabled)")
    ap.add_argument("--diag-label", default="", help="diagnostic ZIP: text put in front of ANALOGIZER_BUILD.txt")
    ap.add_argument("--release-date", default="", help="date_release of the variant, YYYY-MM-DD (the day the build is generated); the version is never changed")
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
    if args.plain:
        c1, c2 = [], []
    else:
        core_obj, c1 = to_core_json(core_obj)
        if args.no_slot:
            c2 = []
        else:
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

    # Identity of the variant: a separate core that installs next to the original one.
    old_id = core_dir.split("/")[1]
    new_id = old_id
    rename_map = {}
    renamed_assets = []
    md_core = core_obj["core"]["metadata"]
    orig_version, orig_date = md_core.get("version"), md_core.get("date_release")
    if args.release_date:
        try:
            ok = len(args.release_date) == 10 and datetime.date.fromisoformat(args.release_date)
        except ValueError:
            ok = False
        if not ok:
            fail("--release-date must be a real date written YYYY-MM-DD, got %r" % args.release_date)
        md_core["date_release"] = args.release_date
        c1.append("date_release %r -> %r (the day the build was generated; version %r unchanged)"
                  % (orig_date, args.release_date, orig_version))
    display = md_core.get("description") or md_core["shortname"]
    if args.author or args.name_suffix:
        author, short = new_identity(md_core, args.author, args.name_suffix)
        md_core["author"], md_core["shortname"] = author, short
        if args.url:
            if len(args.url) > 63:
                fail("--url is longer than 63 characters")
            md_core["url"] = args.url
        new_id = "%s.%s" % (author, short)
        c1.append("author %r, shortname %r (core folder %s)" % (author, short, new_id))
    if new_id != old_id:
        for n in names:
            parts = n.split("/")
            if parts[0] == "Cores" and len(parts) > 1 and parts[1] == old_id:
                parts[1] = new_id
            elif parts[0] == "Assets" and len(parts) > 2 and parts[2] == old_id:
                parts[2] = new_id
                folder = "/".join(parts[:3])
                pair = ("/".join(n.split("/")[:3]), folder)
                if pair not in renamed_assets:
                    renamed_assets.append(pair)
            rename_map[n] = "/".join(parts)
        if len(set(rename_map.values())) != len(names):
            fail("renaming the core folder made two entries collide")
        for other in rename_map.values():
            if other not in names and other in data:
                fail("entry %s already exists" % other)
    else:
        rename_map = {n: n for n in names}
    out_core_dir = rename_map[p_core].rsplit("/", 1)[0] + "/"

    new = {
        rename_map[p_core]: dump(core_obj),
        rename_map[p_data]: dump(data_obj),
        rename_map[p_bit]: raw.translate(REV),
    }

    extra_names = []
    copy_parts, roms_in_common = [], None
    if args.icon:
        icon = Path(args.icon)
        if not icon.is_file():
            fail("icon not found: %s" % icon)
        ib = icon.read_bytes()
        if len(ib) != ICON_SIZE:
            fail("icon %s is %d bytes, expected %d (36x36 icon.bin)" % (icon, len(ib), ICON_SIZE))
        new[out_core_dir + "icon.bin"] = ib
        c1.append("author icon replaced")
    if new_id != old_id:
        info_path = core_dir + "info.txt"
        head = (
            "Analogizer build by RndMnkIII of the core below.\n"
            "Not made, tested or supported by the original author.\n\n"
        ).encode()
        new[out_core_dir + "info.txt"] = head + data.get(info_path, b"")
        has_common = any(n.startswith("Assets/") and n.split("/")[2:3] == ["common"] for n in names)
        notice_name = "ANALOGIZER_BUILD.txt"
        if notice_name in data or notice_name in rename_map.values():
            fail("the base ZIP already has %s" % notice_name)
        copy_parts, roms_in_common = asset_folder_report(names, renamed_assets, data_obj, args.slot_id)
        notice = build_notice(old_id, new_id, display, renamed_assets, has_common,
                              copy_parts, roms_in_common, md_core.get("version"),
                              md_core.get("date_release"), bool(args.release_date))
        if args.plain:
            notice = (
                "DIAGNOSTIC BUILD - %s without Analogizer\n"
                "This is the author's unmodified source compiled in GitHub Actions with the same\n"
                "Quartus and settings as the Analogizer builds. It has no Analogizer support. It exists\n"
                "only to tell whether a problem comes from the rebuild or from the Analogizer layer.\n"
                "Do not use analogizer.bin with it.\n\n" % display
            ).encode() + notice
        if args.diag_label and not args.plain:
            notice = ("DIAGNOSTIC BUILD - %s: %s\n"
                      "This is not a release. It is the Analogizer build with part of the layer switched off, to find\n"
                      "which part silences the sound. Do not publish or share it.\n\n" % (display, args.diag_label)).encode() + notice
        new[notice_name] = notice
        extra_names.append(notice_name)

    sums = "SHA256SUMS.txt"
    if sums in data:
        lines = []
        for line in data[sums].decode().splitlines():
            h, _, path = line.partition("  ")
            out_path = rename_map.get(path, path)
            lines.append("%s  %s" % (sha(new[out_path]), out_path) if out_path in new else "%s  %s" % (h, out_path))
        for e in extra_names:
            lines.append("%s  %s" % (sha(new[e]), e))
        new[sums] = ("\n".join(lines) + "\n").encode()

    out_names = [rename_map[n] for n in names] + extra_names
    with zipfile.ZipFile(out, "x") as zout:
        for info in infos:
            out_name = rename_map[info.filename]
            zi = zipfile.ZipInfo(out_name, info.date_time)
            zi.compress_type = info.compress_type
            zi.external_attr = info.external_attr
            zout.writestr(zi, new.get(out_name, data[info.filename]))
        for e in extra_names:
            zi = zipfile.ZipInfo(e, infos[0].date_time)
            zi.compress_type = zipfile.ZIP_DEFLATED
            zi.external_attr = 0o644 << 16
            zout.writestr(zi, new[e])

    with zipfile.ZipFile(out) as z:
        if z.testzip() is not None:
            fail("ZIP integrity check failed")
        if [i.filename for i in z.infolist()] != out_names:
            fail("entry list changed")
        for n in names:
            want = new.get(rename_map[n], data[n])
            if z.read(rename_map[n]) != want:
                fail("verification mismatch: %s" % n)

    receipt = {
        "core_dir": out_core_dir,
        "base_core_dir": core_dir,
        "assets_renamed": [list(p) for p in renamed_assets],
        "assets_to_copy": [list(p) for p in copy_parts],
        "core_version": md_core.get("version"),
        "date_release": md_core.get("date_release"),
        "original_date_release": orig_date,
        "roms_in_common": roms_in_common,
        "base_zip": str(base_path),
        "base_zip_sha256": sha(base_path.read_bytes()),
        "output_zip": out.name,
        "output_zip_sha256": sha(out.read_bytes()),
        "rbf_sha256": sha(raw),
        "rbf_size": len(raw),
        "bitstream_entry_sha256": sha(new[rename_map[p_bit]]),
        "base_bitstream_size": len(data[p_bit]),
        "changed_entries": sorted(new),
        "copied_byte_identical": len([n for n in names if rename_map[n] not in new]),
        "metadata_changes": c1 + c2,
    }
    Path(str(out) + ".receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
    print(json.dumps(receipt, indent=2))


if __name__ == "__main__":
    main()
