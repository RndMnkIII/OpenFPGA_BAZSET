#!/usr/bin/env python3
"""Static ROM-free Analogue Pocket *install* ZIP preflight.

Not a firmware emulator, legal opinion, bitstream validator, or proof of asset
provenance. A pass checks declared metadata and file layout only. Audit RTL,
initialization data, and artwork separately before building/distributing.

References: https://www.analogue.co/developer/docs/openfpga/core-definition-files
https://www.analogue.co/developer/docs/openfpga/platform-metadata
https://www.analogue.co/developer/docs/openfpga/packaging-a-core
"""
import argparse
import datetime
import json
import re
import stat
from pathlib import PurePosixPath
from zipfile import ZipFile, BadZipFile

REQUIRED = {"core", "data", "video", "input", "interact", "audio", "variants"}
ROOTS = {"Cores", "Platforms", "Assets"}
PLATFORM_RE = re.compile(r"[a-z0-9][a-z0-9_]{0,14}\Z")


def integer(value):
    if type(value) is int:
        return value
    if isinstance(value, str):
        return int(value, 0)
    raise ValueError("not an integer/hex string")


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"duplicate JSON key {key!r}")
        result[key] = value
    return result


def reject_constant(value):
    raise ValueError(f"non-standard JSON constant {value!r}")


def plain_filename(value, limit):
    # Empty filenames are checked separately by callers which permit a browser
    # selection. Other declared names must be portable SD-card components.
    return (isinstance(value, str) and 0 < len(value) <= limit
            and value not in (".", "..") and not value.endswith((".", " "))
            and not any(c in '/\\:<>|"?*' or ord(c) < 32 for c in value))


def instance_filename(value):
    # Instance paths (unlike ordinary data slots) may name subfolders.
    return (isinstance(value, str) and 0 < len(value) <= 255
            and all(plain_filename(part, 255) for part in value.split("/")))


def validate(path):
    errors, warnings = [], []
    def error(message):
        errors.append(message)
    def warn(message):
        warnings.append(message)
    def check(condition, message):
        if not condition:
            error(message)
    try:
        with ZipFile(path) as z:
            files, names = {}, set()
            for info in z.infolist():
                name = info.filename.rstrip("/")
                parts = name.split("/")
                if (not name or "\\" in name or any(x in ("", ".", "..") for x in parts)
                        or ":" in name or any(ord(c) < 32 for c in name)):
                    error(f"unsafe archive member: {info.filename!r}")
                    continue
                if name.casefold() in names:
                    error(f"duplicate/case-colliding archive member: {name}")
                names.add(name.casefold())
                if stat.S_ISLNK(info.external_attr >> 16):
                    error(f"symlink: {name}")
                    continue
                if info.flag_bits & 1:
                    error(f"encrypted member: {name}")
                    continue
                if parts[0] not in ROOTS:
                    error(f"unexpected install archive root: {name}")
                    continue
                if not info.is_dir():
                    files[name] = info
            def read_json(name, root=None, magic=False):
                try:
                    item = files[name]
                    if item.file_size > 1024 * 1024:
                        raise ValueError("metadata exceeds 1 MiB")
                    raw = json.loads(z.read(item).decode("utf-8"),
                                     object_pairs_hook=unique_object,
                                     parse_constant=reject_constant)
                    if root is not None:
                        raw = raw[root]
                    if not isinstance(raw, dict):
                        raise ValueError("expected object")
                    if magic and raw.get("magic") != "APF_VER_1":
                        error(f"{name}: expected APF_VER_1")
                    return raw
                except (KeyError, ValueError, TypeError, UnicodeError, RuntimeError, BadZipFile, OSError) as exc:
                    error(f"{name}: invalid or missing JSON ({exc})")
                    return {}
            core_dirs = {"/".join(PurePosixPath(n).parts[:2]) for n in files if n.startswith("Cores/") and len(PurePosixPath(n).parts)>2}
            check(bool(core_dirs), "no Cores/Author.Core/ directory found")
            permitted_files = set()
            platforms = set()
            for d in sorted(core_dirs):
                docs = {}
                for kind in sorted(REQUIRED):
                    n = f"{d}/{kind}.json"
                    permitted_files.add(n)
                    docs[kind] = read_json(n, kind, magic=True)
                c = docs["core"]
                md = c.get("metadata")
                if not isinstance(md, dict):
                    error(f"{d}: missing/invalid core.metadata")
                    md = {}
                author, shortname = md.get("author"), md.get("shortname")
                for key, cap in (("author",31),("shortname",31),("version",31),("description",63),("url",63)):
                    value = md.get(key)
                    check(isinstance(value,str) and 0 < len(value) <= cap, f"{d}: invalid metadata.{key}")
                check(d == f"Cores/{author}.{shortname}", f"{d}: folder must match metadata.author.shortname")
                check(isinstance(author,str) and re.fullmatch(r"[A-Za-z0-9_-]+",author) is not None, f"{d}: unsafe author identifier")
                check(isinstance(shortname,str) and re.fullmatch(r"[A-Za-z0-9_-]+",shortname) is not None, f"{d}: unsafe shortname identifier")
                try:
                    check(datetime.date.fromisoformat(md.get("date_release")).isoformat() == md.get("date_release"), f"{d}: invalid date_release")
                except (TypeError, ValueError):
                    error(f"{d}: invalid date_release")
                pids = md.get("platform_ids")
                if not isinstance(pids,list) or len(pids)>4 or not all(isinstance(p,str) and PLATFORM_RE.fullmatch(p) for p in pids):
                    error(f"{d}: invalid platform_ids")
                    pids=[]
                check(len(set(pids))==len(pids),f"{d}: duplicate platform_ids")
                platforms.update(pids)
                for p in pids:
                    pname=f"Platforms/{p}.json"
                    permitted_files.add(pname)
                    if pname not in files:
                        warn(f"{d}: platform metadata {pname} absent (may be installed separately)")
                fw = c.get("framework",{})
                if not isinstance(fw,dict):
                    fw={}
                check(fw.get("target_product")=="Analogue Pocket",f"{d}: wrong target_product")
                fm = fw.get("version_required")
                check(isinstance(fm,str) and re.fullmatch(r"[0-9]+\.[0-9]+",fm) is not None,f"{d}: invalid version_required")
                hardware=fw.get("hardware",{})
                try:
                    cart=integer(hardware.get("cartridge_adapter",0)) if isinstance(hardware,dict) else 0
                    if cart not in (-1,0x80000000):
                        warn(f"{d}: cartridge power/interface not explicitly off; review hardware safety for cartridge-free cores")
                except ValueError:
                    error(f"{d}: invalid cartridge_adapter")
                bits=c.get("cores")
                if not isinstance(bits,list) or not 1<=len(bits)<=8:
                    error(f"{d}: invalid core bitstream list")
                    bits=[]
                bids=set()
                for b in bits:
                    if not isinstance(b,dict):
                        error(f"{d}: invalid bitstream entry")
                        continue
                    try:
                        bid=integer(b.get("id"))
                        check(bid>=0 and bid not in bids,f"{d}: invalid/duplicate bitstream ID")
                        bids.add(bid)
                    except ValueError:
                        error(f"{d}: invalid bitstream ID")
                    f=b.get("filename")
                    if not isinstance(f,str) or not re.fullmatch(r"[A-Za-z0-9_.-]{1,15}",f) or not f.endswith(".rbf_r"):
                        error(f"{d}: invalid reversed bitstream filename {f!r}")
                        continue
                    n=f"{d}/{f}"
                    permitted_files.add(n)
                    check(n in files and files[n].file_size>0,f"{d}: missing/empty bitstream {f}")
                for n in (f"{d}/icon.bin",f"{d}/info.txt"):
                    permitted_files.add(n)
                if f"{d}/icon.bin" in files:
                    check(files[f"{d}/icon.bin"].file_size==2592,f"{d}: icon.bin must be 2592 bytes")
                # Standard assets are supplied independently. Do not permit arbitrary VM binaries.
                if fw.get("chip32_vm"):
                    error(f"{d}: strict ROM-free checker does not permit Chip32 VM without manual audit")
                slots=docs["data"].get("data_slots")
                if not isinstance(slots,list) or len(slots)>32:
                    error(f"{d}: invalid data_slots")
                    slots=[]
                ids=set()
                for s in slots:
                    if not isinstance(s,dict):
                        error(f"{d}: invalid data slot")
                        continue
                    try:
                        sid=integer(s.get("id"))
                        check(0<=sid<=65535 and sid not in ids,f"{d}: invalid/duplicate data slot ID")
                        ids.add(sid)
                        params=integer(s.get("parameters",0))
                        addr=integer(s.get("address",0))
                        exact=integer(s.get("size_exact",0))
                        maximum=integer(s.get("size_maximum",0))
                        check(all(0<=n<=0xffffffff for n in (params,addr,exact,maximum)),f"{d}: data slot value outside uint32")
                        check(not (exact and maximum and exact>maximum),f"{d}: size_exact exceeds size_maximum")
                        check(not (params & 0x03000000 and (params>>24)&3 >= len(pids)),f"{d}: invalid slot platform index")
                        check(not (0xf8000000<=addr<=0xf8ffffff),f"{d}: asset load address overlaps reserved bridge range")
                    except ValueError:
                        error(f"{d}: invalid slot integer")
                    name=s.get("name")
                    check(isinstance(name,str) and 0<len(name)<=15,f"{d}: invalid slot name")
                    filename=s.get("filename","")
                    check(filename == "" or plain_filename(filename,31),f"{d}: invalid slot filename")
                    exts=s.get("extensions",[])
                    check(isinstance(exts,list) and len(exts)<=4 and all(isinstance(e,str) and re.fullmatch(r"[A-Za-z0-9]{1,7}",e) for e in exts),f"{d}: invalid slot extensions")
                    if isinstance(filename,str) and filename and isinstance(exts,list) and exts:
                        check(PurePosixPath(filename).suffix[1:].casefold() in [e.casefold() for e in exts if isinstance(e,str)],f"{d}: slot filename/extension mismatch")
                    check(type(s.get("required")) is bool,f"{d}: slot required must be boolean")
                modes=docs["video"].get("scaler_modes")
                if not isinstance(modes,list) or not 1<=len(modes)<=8:
                    error(f"{d}: invalid scaler_modes")
                    modes=[]
                for m in modes:
                    if not isinstance(m,dict):
                        error(f"{d}: invalid scaler mode")
                        continue
                    for key in ("width","height","aspect_w","aspect_h"):
                        check(type(m.get(key)) is int and m[key]>0,f"{d}: invalid scaler {key}")
                    rotation=m.get("rotation")
                    check(type(rotation) is int and rotation in (0,90,180,270),f"{d}: invalid rotation")
            for n in files:
                parts=n.split("/")
                if n in permitted_files:
                    if parts[0]=="Platforms":
                        read_json(n,"platform")
                    continue
                if len(parts)==3 and parts[:2]==["Platforms","_images"] and PurePosixPath(n).suffix==".bin" and PurePosixPath(n).stem in platforms:
                    warn(f"{n}: manual original-artwork/provenance review required")
                    continue
                if parts[0]=="Assets" and len(parts)>=4 and parts[1] in platforms and (parts[2]=="common" or f"Cores/{parts[2]}" in core_dirs) and n.endswith(".json"):
                    instance=read_json(n,"instance",magic=True)
                    slots=instance.get("data_slots")
                    if (not isinstance(slots,list) or len(slots)>32
                            or not all(isinstance(s,dict) and "id" in s and "filename" in s for s in slots)):
                        error(f"{n}: not a recognized instance declaration")
                    else:
                        ids=set()
                        for s in slots:
                            try:
                                sid=integer(s.get("id"))
                                check(0<=sid<=65535 and sid not in ids,f"{n}: invalid instance slot ID")
                                ids.add(sid)
                            except ValueError:
                                error(f"{n}: invalid instance slot ID")
                            check(instance_filename(s.get("filename")),f"{n}: invalid instance slot filename")
                    warn(f"{n}: manual check that instance references only user-supplied payloads")
                    continue
                error(f"unexpected or possible ROM/payload file: {n}")
    except (OSError, BadZipFile, RuntimeError) as exc:
        error(f"cannot read ZIP: {exc}")
    return errors,warnings


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("zip")
    args=p.parse_args()
    errors,warnings=validate(args.zip)
    for m in warnings:
        print("WARN:",m)
    for m in errors:
        print("FAIL:",m)
    print("PASS (structural preflight only)" if not errors else f"FAIL ({len(errors)} errors)")
    return bool(errors)


if __name__=="__main__":
    raise SystemExit(main())
