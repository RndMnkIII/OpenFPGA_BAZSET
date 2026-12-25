#!/usr/bin/env python3
"""L001 local ROM-input compiler for the Locked 'n Loaded US conversion PCB.

No copyrighted ROM contents are bundled or downloaded. Inputs must be the user's
own local archives. Recipe hashes and placement are from the pinned BSD-3-Clause
MAME dragngun.cpp (Bryan McPhail / MAME contributors), not game payloads.
DECO74 and plane packing are reused from BAZSET's Q205 local compiler,
preserving Nicola Salmoria/MAME attribution. The DGR2 row permutation is reused.
Scope: ROM input packing and integrity; this is not a hardware verification.
"""
from __future__ import annotations
import argparse, hashlib, json, os, re, struct, zipfile, zlib
from pathlib import Path
from rom_prepare import load_descriptor, decode_tile_region, pack_words, be_words

MAME_SHA256 = "1a0dbe75913e1cdc44a81f5129088325fa914438e213672ebc48b229257a1eb9"
TARGET = "lockloadu"
HEADER = b"LNL1" + struct.pack(">I", 0)
SLOT_LENGTHS = (0x200000,0x10000,0x540000,0x800000,0x500000,0x80000,0x80000,0x80000,8)
TOTAL = len(HEADER) + sum(SLOT_LENGTHS)
REGIONS = {"maincpu":0x200000,"audiocpu":0x10000,"tiles1":0x20000,
           "tiles2":0x100000,"tiles3":0x800000,"c355spr":0x800000,
           "oki1":0x80000,"oki2":0x100000}
RECIPE_PATH = Path(__file__).with_name("lockloadu_recipe.json")
RECIPE_SHA256 = '72d6063f937459437cbd85ae743ef7a04538cbfd441940955469493d57c2db4c'
EXPECTED_RAW_SHA256 = {'maincpu': '6bc45c31cb508a7371a726339ac34d277593831b6cdd94c4c23674ab8b4cd931', 'audiocpu': 'acb1cab22d946fbfae7eb62d1ae1289ae96ad1685c65b875ab7bed9db8010fd2', 'tiles1': '279ee476cedbe80d66cac27c5998f4764bc9f035d74e076a647bf0d482696cf0', 'tiles2': '401f2a315afbcf928a8260afe610b64d264444d9387d514e4e5706d33a788053', 'tiles3': 'c59321fff72dea83bca75a12b786e716865ea9bf276c63a23a856212555d6469', 'c355spr': '5e348a28a2f585b40eb50ba2f517559d2108034ddf45326bc0b4ad47ec88bef5', 'oki1': 'b1f8160130358b8ab20b4aa33bcb2827f401c7f7b5bf26356c1fcb1241c4aa25', 'oki2': '0c0a20733e7c8e58486804c513b4b736639fe7742763d501482471327208fa42'}
EXPECTED_TILE_SHA256 = {'tiles1': '58b5438a9e9af391294498dd2e22295d33c6d8d72f0158c59c52a8e7816a6d36', 'tiles2': 'baf6becc7eb906f0eb0a0cf32979a9a7da244c7c2975a6315c29dd59d521d149', 'tiles3': '1505f2219f6f228fa0e16adc7801e73bdf067132d23f7fd27fbc14b3ef759f07'}
EXPECTED_SLOT_CRC32 = ('2df5e70b', '7a1af51d', 'a013f9d0', '65bb8e6c', '4cd3f509', '414f3793', '6d1b1d2a', '0a048cb7', '6522df69')
EXPECTED_SLOT_SHA256 = ('6bc45c31cb508a7371a726339ac34d277593831b6cdd94c4c23674ab8b4cd931', 'acb1cab22d946fbfae7eb62d1ae1289ae96ad1685c65b875ab7bed9db8010fd2', '2e21c6f0f8f0da637d97d92647108fa9b000c9d5886920d95e42a2dfc3edc8f0', '47c0a3baf90d8f2f04fdff6f188c2e5ba7663883a5409b06ea6cc06a981f457b', 'a893a5a1e6a55f637acee0e1c6723038296529460cf277f18f80e811a30de2be', 'b1f8160130358b8ab20b4aa33bcb2827f401c7f7b5bf26356c1fcb1241c4aa25', '7f5cf109288d2292549be88984d858fdb4dd9228ca46dfc949dd61c554cbd543', 'd023e85ac642e919940b467ceeea16e5b048c095a7646bbbce74bd7c22e779e1', 'af5570f5a1810b7af78caf4bc70a660f0df51e42baf91d4de5b2328de0e83dfc')
EXPECTED_ROM_SHA256 = '2ca58cf704b1e4f534cdceb37db957bc29c94c7f030124da9b06f807e1bbe1de'
def need(cond,msg):
    if not cond: raise ValueError(msg)
def sha(b): return hashlib.sha256(b).hexdigest()
def crc(b): return f"{zlib.crc32(b)&0xffffffff:08x}"
def write_new(path, data):
    with path.open("xb") as f:
        f.write(data); f.flush(); os.fsync(f.fileno())
def recipe_from_mame(path):
    data=path.read_bytes()
    need(sha(data)==MAME_SHA256,"pinned MAME reference digest mismatch")
    text=data.decode("utf-8-sig")
    section=re.search(r"ROM_START\(\s*lockloadu\s*\)(.*?)ROM_END",text,re.S)
    need(section is not None,"lockloadu region not present")
    doc=re.sub(r"/\*.*?\*/","",section.group(1),flags=re.S)
    doc=re.sub(r"//[^\n]*","",doc)
    files=[]; current_region=None; prior=None
    for line in doc.splitlines():
        line=line.strip()
        if not line: continue
        m=re.fullmatch(r'ROM_REGION(?:32_LE)?\(\s*([^,]+),\s*"([^"]+)",\s*([^\)]+)\s*\)',line)
        if m:
            current_region=m[2]; prior=None
            continue
        m=re.fullmatch(r'ROM_LOAD(32_BYTE|16_BYTE)?\(\s*"([^"]+)",\s*(0x[0-9a-fA-F]+),\s*(0x[0-9a-fA-F]+),\s*CRC\(([0-9a-f]{8})\)\s*SHA1\(([0-9a-f]{40})\)\s*\)',line)
        if m:
            if current_region not in REGIONS: prior=None; continue
            stride={None:1,"16_BYTE":2,"32_BYTE":4}[m[1]]
            prior={"region":current_region,"name":m[2],"crc32":m[5],"sha1":m[6],
                   "stride":stride,"segments":[[int(m[3],16),int(m[4],16)]]}
            files.append(prior)
            continue
        m=re.fullmatch(r"ROM_CONTINUE\(\s*(0x[0-9a-fA-F]+),\s*(0x[0-9a-fA-F]+)\s*\)",line)
        if m:
            need(prior is not None,"orphan ROM_CONTINUE")
            prior["segments"].append([int(m[1],16),int(m[2],16)])
            continue
        raise ValueError("Unsupported MAME declaration in lockloadu recipe: "+line[:80])
    recipe={"target":TARGET,"source_sha256":MAME_SHA256,"regions":REGIONS,"files":files}
    validate_recipe(recipe)
    return recipe
def validate_recipe(recipe):
    need(recipe["target"]==TARGET and recipe["source_sha256"]==MAME_SHA256 and recipe["regions"]==REGIONS,
         "incorrect recipe identity or region geometry")
    need(len(recipe["files"])==23,"wrong count of consumed source ROMs")
    filled={k:bytearray(n) for k,n in REGIONS.items()}
    for f in recipe["files"]:
        need(f["region"] in filled and f["stride"] in (1,2,4),"bad region/stride")
        need(re.fullmatch("[a-zA-Z0-9.-]+",f["name"]) is not None,"bad ROM name")
        need(re.fullmatch("[0-9a-f]{8}",f["crc32"]) and re.fullmatch("[0-9a-f]{40}",f["sha1"]),"invalid source digest")
        dst=filled[f["region"]]
        for off,n in f["segments"]:
            stride=f["stride"]; stop=off+n*stride
            need(n>0 and off>=0 and off+(n-1)*stride<len(dst),"ROM segment out of bounds")
            need(not any(dst[off:stop:stride]),"overlapping ROM segment")
            dst[off:stop:stride]=b"\x01"*n
    need(all(all(d) for d in filled.values()),"unexpected gap in MAME ROM placement")
def read_sources(recipe, romdir):
    indexes={}
    for name in ("lockloadu.zip","lockload.zip"):
        p=romdir/name
        if not p.is_file(): continue
        with zipfile.ZipFile(p) as z:
            for e in z.infolist():
                indexes.setdefault((f"{e.CRC:08x}",e.file_size),[]).append((p,e.filename))
    data={}
    for f in recipe["files"]:
        n=sum(x[1] for x in f["segments"]); key=(f["crc32"],n)
        candidates=indexes.get(key,[])
        matches=[]
        for p,name in candidates:
            with zipfile.ZipFile(p) as z: b=z.read(name)
            if len(b)==n and crc(b)==f["crc32"] and hashlib.sha1(b).hexdigest()==f["sha1"]: matches.append(b)
        need(matches,"Missing authenticated source ROM "+f["name"])
        need(all(b==matches[0] for b in matches),"Conflicting source matches")
        data[f["name"]]=matches[0]
    return data
def reconstruct(recipe, sources):
    regions={k:bytearray(n) for k,n in REGIONS.items()}
    for f in recipe["files"]:
        src=sources[f["name"]]; dst=regions[f["region"]]; pos=0; step=f["stride"]
        for off,n in f["segments"]:
            dst[off:off+n*step:step]=src[pos:pos+n]; pos+=n
        need(pos==len(src),"ROM_CONTINUE consumed wrong source length")
    # Independent inverse-lane extraction against each exact input. This also
    # checks that all continuation segments used the intended source ordering.
    for f in recipe["files"]:
        dst=regions[f["region"]]; step=f["stride"]
        rebuilt=b"".join(dst[off:off+n*step:step] for off,n in f["segments"])
        need(rebuilt==sources[f["name"]],"inverse ROM interleave mismatch "+f["name"])
    return {k:bytes(v) for k,v in regions.items()}
def row_map(row): return row^((row&3)<<7)
def sprites_pack(data):
    need(len(data)==0x800000,"sprite region size")
    dst=bytearray(len(data)); step=2048; count=len(data)//step
    need(sorted(row_map(i) for i in range(count))==list(range(count)),"sprite row permutation not bijective")
    for i in range(count):
        new=row_map(i);dst[new*step:(new+1)*step]=data[i*step:(i+1)*step]
    need(all(dst[row_map(i)*step:(row_map(i)+1)*step]==data[i*step:(i+1)*step] for i in range(count)),"sprite page round-trip mismatch")
    return bytes(dst)
def pack_tiles(regions):
    table=load_descriptor()
    out=[]
    for n,planes in (("tiles1",2),("tiles2",2),("tiles3",4)):
        decoded=decode_tile_region(regions[n],table)
        packed=pack_words(decoded,planes)
        # Undo word-plane interleaving and compare the full DECO74 result.
        packed_words=be_words(packed); span=len(decoded)//planes
        need(all(packed_words[i::planes]==decoded[i*span:(i+1)*span] for i in range(planes)),
             "plane packing inverse mismatch "+n)
        out.append(packed)
    return out
def schema_check():
    need(TOTAL==0x15d0010,"L001 layout length mismatch")
    need(all(n%8==0 and n>0 for n in SLOT_LENGTHS),"loader segment geometry")
    need(len(SLOT_LENGTHS)==9,"loader requires 9 slots")
    return {"status":"PASS_LNL1_SCHEMA_ONLY","target":TARGET,"bytes":TOTAL,"slots":list(SLOT_LENGTHS)}
def load_recipe_bytes(data):
    need(sha(data)==RECIPE_SHA256,"recipe digest mismatch")
    recipe=json.loads(data.decode("utf-8"))
    validate_recipe(recipe)
    return recipe
def verify_rom_bytes(blob):
    need(len(blob)==TOTAL,"final ROM length mismatch")
    need(blob[:8]==HEADER,"LNL1 US header mismatch")
    for i,n in enumerate(SLOT_LENGTHS):
        off=len(HEADER)+sum(SLOT_LENGTHS[:i])
        part=blob[off:off+n]
        need(crc(part)==EXPECTED_SLOT_CRC32[i],"slot CRC32 mismatch index "+str(i))
        need(sha(part)==EXPECTED_SLOT_SHA256[i],"slot SHA256 mismatch index "+str(i))
    need(sha(blob)==EXPECTED_ROM_SHA256,"complete ROM digest mismatch")
    return True
def prepare_blob(recipe,romdir):
    validate_recipe(recipe)
    sources=read_sources(recipe,romdir)
    raw=reconstruct(recipe,sources)
    need({k:sha(v) for k,v in raw.items()}==EXPECTED_RAW_SHA256,"raw MAME region digest mismatch")
    t0,t1,t2=pack_tiles(raw)
    need(dict(zip(("tiles1","tiles2","tiles3"),map(sha,(t0,t1,t2))))==EXPECTED_TILE_SHA256,"packed tile digest mismatch")
    need((len(t0),len(t1),len(t2))==(0x20000,0x100000,0x800000),"unexpected tile output geometry")
    slots=(raw["maincpu"],raw["audiocpu"],t0+t1+bytes(0x20000)+t2[:0x400000],
           sprites_pack(raw["c355spr"]),bytes(0x100000)+t2[0x400000:],
           raw["oki1"],raw["oki2"][:0x80000],raw["oki2"][0x80000:],bytes(8))
    need(tuple(map(len,slots))==SLOT_LENGTHS,"segment lengths do not match L001 contract")
    need(slots[2][0x140000:]+slots[4][0x100000:]==t2,"split packed tile2 not contiguous")
    need(slots[6]+slots[7]==raw["oki2"],"split OKI2 mismatch")
    need(not any(slots[2][0x120000:0x140000]) and not any(slots[4][:0x100000]) and not any(slots[8]),"sentinel/padding nonzero")
    blob=HEADER+b"".join(slots)
    verify_rom_bytes(blob)
    report={"status":"PASS_LNL1_LOCAL_INPUT_INTEGRITY_ONLY","target":TARGET,
      "header":"LNL1 / region 0","input_files_verified_crc32_sha1":len(sources),
      "recipe_sha256":sha(RECIPE_PATH.read_bytes()),"mame_reference_sha256":MAME_SHA256,
      "region_sha256":{k:sha(v) for k,v in raw.items()},
      "packed_tile_sha256":dict(zip(("tiles1","tiles2","tiles3"),map(sha,(t0,t1,t2)))),
      "checks":["source CRC32/SHA1","pinned recipe and raw-region SHA256","exact region fill/no overlap","inverse interleave/CONTINUE","DECO74 plane packing inverse","sprite page permutation/inverse","split tile/OKI parity","zero padding"],
      "slots":[{"index":i,"offset":len(HEADER)+sum(SLOT_LENGTHS[:i]),"bytes":len(b),"crc32":crc(b),"sha256":sha(b)} for i,b in enumerate(slots)],
      "bytes":len(blob),"sha256":sha(blob),"hardware_verified":False}
    return blob,report
def build(recipe,romdir,out,receipt):
    need(out.is_absolute() and receipt.is_absolute(),"explicit absolute output and receipt paths required")
    need(out.suffix.lower()==".rom" and not out.exists() and not receipt.exists(),"refuse overwrite or invalid suffix")
    need(out.parent.is_dir() and receipt.parent.is_dir(),"select existing private output and receipt directories")
    blob,report=prepare_blob(recipe,romdir)
    report["output"]=out.name
    tmp=out.with_suffix(out.suffix+".pending")
    need(not tmp.exists(),"pending output exists")
    try:
        write_new(tmp,blob)
        need(sha(tmp.read_bytes())==report["sha256"],"post-write digest mismatch")
        # rename cannot overwrite another target on Windows; explicitly refuse any collision.
        need(not out.exists(),"output appeared during build")
        tmp.rename(out)
        try:write_new(receipt,(json.dumps(report,indent=2)+"\n").encode("utf-8"))
        except BaseException:
            out.unlink(missing_ok=True);raise
    finally:
        tmp.unlink(missing_ok=True)
    return report
def self_test(romdir,existing,receipt):
    recipe_data=RECIPE_PATH.read_bytes()
    recipe=load_recipe_bytes(recipe_data)
    fresh,report=prepare_blob(recipe,romdir)
    original=existing.read_bytes()
    verify_rom_bytes(original)
    need(fresh==original,"repeat production differs from private verified input")
    rejected=[]
    def negative(name,fn):
        try:fn()
        except ValueError:rejected.append(name)
        else:raise AssertionError("negative accepted: "+name)
    negative("wrong magic",lambda:verify_rom_bytes(b"DGR2"+fresh[4:]))
    negative("wrong region",lambda:verify_rom_bytes(fresh[:4]+struct.pack(">I",1)+fresh[8:]))
    negative("truncated",lambda:verify_rom_bytes(fresh[:-1]))
    negative("trailing",lambda:verify_rom_bytes(fresh+b"\x00"))
    negative("modified recipe",lambda:load_recipe_bytes(recipe_data+b" "))
    negative("missing local archive",lambda:read_sources(recipe,romdir/"__lnl1_negative_not_present__"))
    for i in range(len(SLOT_LENGTHS)):
        bad=bytearray(fresh)
        off=len(HEADER)+sum(SLOT_LENGTHS[:i])
        bad[off]^=1
        negative("corrupt slot "+str(i),lambda:verify_rom_bytes(bad))
    result={"status":"PASS_LNL1_PINNED_REPEAT_AND_NEGATIVE_TESTS","target":TARGET,
            "exact_repeat_sha256":sha(fresh),"pins":{"recipe":RECIPE_SHA256,"rom":EXPECTED_ROM_SHA256,"slot_crc32":EXPECTED_SLOT_CRC32},
            "negative_cases_rejected":rejected,"rom_files_created":0,"hardware_verified":False}
    write_new(receipt,(json.dumps(result,indent=2)+"\n").encode("utf-8"))
    return result
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--derive-recipe",type=Path,help="pin ROM metadata from exact local MAME reference; exclusive recipe creation")
    p.add_argument("--schema-check",action="store_true")
    p.add_argument("--self-test",type=Path,help="compare in-memory rebuild against an existing private output, reject corrupted variants")
    p.add_argument("--verify",type=Path,help="validate exact existing LNL1 ROM without writing anything")
    p.add_argument("--romdir",type=Path)
    p.add_argument("--out",type=Path)
    p.add_argument("--receipt",type=Path)
    p.add_argument("--confirm-owned-local-inputs",action="store_true")
    a=p.parse_args()
    if a.derive_recipe:
        recipe=recipe_from_mame(a.derive_recipe)
        recipe_bytes=(json.dumps(recipe,indent=2)+"\n").encode("utf-8")
        load_recipe_bytes(recipe_bytes)
        write_new(RECIPE_PATH,recipe_bytes)
        print(json.dumps({"status":"PASS_RECIPE","files":len(recipe["files"]),"sha256":sha(RECIPE_PATH.read_bytes())}));return
    if a.schema_check:
        print(json.dumps(schema_check(),indent=2));return
    if a.verify:
        need(a.confirm_owned_local_inputs,"confirm local input ownership")
        verify_rom_bytes(a.verify.read_bytes())
        print(json.dumps({"status":"PASS_LNL1_PINNED_IMAGE","sha256":EXPECTED_ROM_SHA256,"bytes":TOTAL}));return
    if a.self_test:
        need(a.confirm_owned_local_inputs and a.romdir and a.receipt,"self-test requires owned inputs, archive path and new receipt")
        print(json.dumps(self_test(a.romdir,a.self_test,a.receipt)));return
    need(a.confirm_owned_local_inputs and a.romdir and a.out and a.receipt,
         "explicit local input archive, output, receipt and ownership confirmation required")
    schema_check()
    recipe=load_recipe_bytes(RECIPE_PATH.read_bytes())
    report=build(recipe,a.romdir,a.out.resolve(),a.receipt.resolve())
    print(json.dumps({"status":report["status"],"bytes":report["bytes"],"sha256":report["sha256"],
                      "slots":[{"index":s["index"],"crc32":s["crc32"]} for s in report["slots"]]}))
if __name__=="__main__":main()

