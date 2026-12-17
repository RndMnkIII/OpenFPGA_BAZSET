#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Check whether an upstream core can be handled by the Analogizer generator, and propose its manifest entry.

The generator (apply_analogizer.py) edits a standard APF `core_top` and one "glue" module that owns the
core's native raster.  This tool reads a core's sources, runs the same anchor checks without writing
anything, and prints:

  * which anchors match (13 cartridge-port assigns, the bridge_rd_data block, the glue instance that
    carries slot_req/slot_ack/slot_ok, cont1_key, cont2_key and video_rgb exactly once);
  * the glue module and the file that defines it;
  * candidate signal names for the tap (clock, pixel enable, syncs, blanks, RGB), found in the glue
    module and, when the glue only forwards them, one level below it.

It never decides the tap on its own: the proposal is a starting point that a person (or the next CI
step, `apply_analogizer.py --dry-run`) confirms.  Used for the "a new core appears upstream" review.

Usage:
  probe_core.py <core_top file> [--root DIR] [--json]
"""
import argparse
import importlib.util
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("apply_analogizer", HERE / "apply_analogizer.py")
gen = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(gen)

HINTS = {
    "clk": r"^(clk_vid|vid_clk|clk_video|video_clk|vidclk|pix_?clk|pixel_clk|clk_pix|sys_clk|board_clk|clk_sys|clk_game|game_clk|clk)$",
    "locked": r"^(locked|pll_locked|pll_lock|lock(ed)?_?\w*)$",
    "ce": r"^(ce_pix|pix_ce|pixel_ce|ce_pixel|pixce|ce|clk_en|pix_en|pixel_en|video_ce|pce)$",
    "hs": r"^(hs|hsync|hsync_n|hs_n|video_hs|hsync_o|h_sync|hsy)$",
    "vs": r"^(vs|vsync|vsync_n|vs_n|video_vs|vsync_o|v_sync|vsy)$",
    "hblank": r"^(hb|hblank|hblk|hblank_n|video_hblank|hbl|hblank_o)$",
    "vblank": r"^(vb|vblank|vblk|vblank_n|video_vblank|vbl|vblank_o)$",
    "rgb": r"^(rgb|video_rgb|vid_rgb|rgb24|pix_rgb|rgb_out|pixel|r|g|b|red|green|blue)$",
}


def read(p):
    return Path(p).read_text(encoding="utf-8", errors="replace")


def enclosing_open(code, pos):
    """Index of the unmatched '(' that encloses `pos`, or -1."""
    depth = 0
    for i in range(pos - 1, -1, -1):
        c = code[i]
        if c == ")":
            depth += 1
        elif c == "(":
            if depth == 0:
                return i
            depth -= 1
    return -1


def instance_head(code, open_idx):
    """(module, instance) for the connection list opened at open_idx, or None."""
    i = open_idx - 1
    while i >= 0 and code[i].isspace():
        i -= 1
    j = i
    while j >= 0 and (code[j].isalnum() or code[j] in "_$\\"):
        j -= 1
    inst = code[j + 1: i + 1]
    k = j
    while k >= 0 and code[k].isspace():
        k -= 1
    if k >= 0 and code[k] == ")":  # parameter list: walk back to its '('
        depth = 0
        while k >= 0:
            if code[k] == ")":
                depth += 1
            elif code[k] == "(":
                depth -= 1
                if depth == 0:
                    break
            k -= 1
        k -= 1
        while k >= 0 and code[k].isspace():
            k -= 1
        if k >= 0 and code[k] == "#":
            k -= 1
            while k >= 0 and code[k].isspace():
                k -= 1
    e = k
    while k >= 0 and (code[k].isalnum() or code[k] in "_$"):
        k -= 1
    mod = code[k + 1: e + 1]
    if not mod or not inst:
        return None
    return mod, inst


def check_top(text):
    code = gen.blank_comments(text)
    res = {}
    # cartridge block
    pat = re.compile(r"^\s*assign\s+(\w+)\s*=", re.M)
    names = [m.group(1) for m in pat.finditer(code) if m.group(1) in gen.CART_PORTS]
    missing = sorted(set(gen.CART_PORTS) - set(names))
    res["cart_assigns"] = {"ok": not missing and len(names) == len(gen.CART_PORTS), "missing": missing,
                           "duplicates": len(names) - len(set(names))}
    # bridge block
    n = 0
    for m in re.finditer(r"always\s*@\s*\*\s*begin", code):
        try:
            end = gen.closing_end(code, m.end() - 5)
        except gen.GenError:
            continue
        if "bridge_rd_data" in code[m.start(): end + 3]:
            n += 1
    res["bridge_block"] = {"ok": n == 1, "found": n}
    # glue instance
    found = {}
    for net, _ in gen.REWIRE:
        hits = []
        for m in re.finditer(rf"\.\w+\s*\(\s*{net}\s*\)", code):
            op = enclosing_open(code, m.start())
            head = instance_head(code, op) if op >= 0 else None
            hits.append(head)
        found[net] = hits
    # The APF bridge command block drives slot_req and reads slot_ack/slot_ok in every core: not a glue.
    std = {"core_bridge_cmd"}
    found = {k: [h for h in v if not (h and h[0] in std)] for k, v in found.items()}
    heads = {h for hs in found.values() for h in hs if h}
    ok = len(heads) == 1 and all(len(v) == 1 for v in found.values())
    res["glue_instance"] = {
        "ok": ok,
        "module": next(iter(heads))[0] if len(heads) == 1 else None,
        "instance": next(iter(heads))[1] if len(heads) == 1 else None,
        "connections": {k: len(v) for k, v in found.items()},
        "candidates": sorted({f"{m} {i}" for m, i in heads}),
    }
    top = re.search(r"\bmodule\s+(\w+)", code)
    res["top_module"] = top.group(1) if top else None
    res["already_integrated"] = "bazset_analogizer" in code
    return res


def find_module_file(root, start_dir, module):
    pat = re.compile(rf"\bmodule\s+{re.escape(module)}\b")
    best = None
    for base in (start_dir, start_dir.parent, start_dir.parent.parent, root):
        for p in sorted(base.rglob("*")):
            if p.suffix.lower() in (".v", ".sv") and p.is_file():
                try:
                    if pat.search(gen.blank_comments(read(p))):
                        return p
                except OSError:
                    continue
        if best:
            break
    return best


def module_names(text, module):
    code = gen.blank_comments(text)
    try:
        s, close, end = gen.module_span(code, module)
    except gen.GenError:
        return {}, code, None
    body = code[s:end]
    out = {}
    for key, rx in HINTS.items():
        names = []
        for m in re.finditer(r"\b(?:output|input|wire|reg|logic)\b[^;(),]*?(\b\w+)\s*(?=[,;)=\n])", body):
            nm = m.group(1)
            if re.match(rx, nm) and nm not in names:
                names.append(nm)
        out[key] = names
    return out, code, (s, close, end)


def children(code, span, modfile_dir, root):
    """Module/instance pairs instantiated inside the module, for the 'chain' proposal."""
    s, close, end = span
    body = code[close:end]
    pairs = []
    for m in re.finditer(r"^\s*(\w+)\s*(#\s*\([^;]*?\))?\s*(\w+)\s*\(", body, re.M | re.S):
        mod, inst = m.group(1), m.group(3)
        if mod in ("module", "input", "output", "wire", "reg", "assign", "always", "if", "else", "for", "case",
                   "begin", "end", "function", "task", "generate", "initial", "parameter", "localparam", "logic"):
            continue
        pairs.append((mod, inst))
    return pairs


def probe(top_path, root):
    top_path = Path(top_path)
    text = read(top_path)
    res = check_top(text)
    res["top"] = str(top_path.relative_to(root)) if top_path.is_absolute() or root in top_path.parents else str(top_path)
    gi = res["glue_instance"]
    res["glue"] = None
    if gi["module"]:
        gf = find_module_file(root, top_path.parent, gi["module"])
        if gf:
            gtext = read(gf)
            names, code, span = module_names(gtext, gi["module"])
            res["glue"] = {"file": str(gf.relative_to(root)), "tap_hints": names}
            if span:
                kids = []
                for mod, inst in children(code, span, gf.parent, root):
                    kf = find_module_file(root, gf.parent, mod)
                    if kf:
                        kn, _, ks = module_names(read(kf), mod)
                        hit = {k: v for k, v in kn.items() if v}
                        if hit:
                            kids.append({"module": mod, "instance": inst, "file": str(kf.relative_to(root)), "tap_hints": hit})
                res["glue"]["children_with_hints"] = kids[:6]
    return res


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("top")
    ap.add_argument("--root", default=".")
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    root = Path(a.root).resolve()
    r = probe((root / a.top).resolve(), root)
    if a.json:
        print(json.dumps(r, indent=1))
        return 0
    ok = r["cart_assigns"]["ok"] and r["bridge_block"]["ok"] and r["glue_instance"]["ok"]
    print(f"{r['top']}: {'GENERATOR ANCHORS MATCH' if ok else 'anchors do not all match'}"
          f"{' (already integrated)' if r['already_integrated'] else ''}")
    print(f"  cart assigns : {r['cart_assigns']}")
    print(f"  bridge block : {r['bridge_block']}")
    print(f"  glue instance: {r['glue_instance']}")
    if r["glue"]:
        print(f"  glue file    : {r['glue']['file']}")
        for k, v in r["glue"]["tap_hints"].items():
            print(f"    {k:7}: {v}")
        for kid in r["glue"].get("children_with_hints", []):
            print(f"    child {kid['module']} {kid['instance']} ({kid['file']}): {kid['tap_hints']}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
