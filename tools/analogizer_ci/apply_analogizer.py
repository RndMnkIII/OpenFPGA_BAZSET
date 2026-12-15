#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Add the Analogizer layer to an upstream BAZSET core, in the working tree.

The generator is the "unified" part of the Analogizer support: everything that is
the same in every core (cartridge-port block, SNAC pad mix, analogizer.bin slot
router, bridge read-back window, video blanking gate, QIP in the .qsf) is done
here, mechanically, on whatever the author's sources currently contain.  The only
core-specific part is the "tap": the names of the core's own native raster signals
(clock, pixel enable, syncs, blanks, RGB).  They live in .github/analogizer/cores.json
under the core's "integration" key.

Every edit is anchored on a pattern.  If the author changes the code so that a
pattern no longer matches, the generator stops with an error that names the
pattern: it never guesses.  Nothing is written to git; the CI runs it on the
checkout right before Quartus and publishes the resulting diff in the job log.

Usage:
  apply_analogizer.py --core <id> [--root DIR] [--manifest FILE] [--dry-run] [--diff]
  apply_analogizer.py --self-test            (formula checks, no files touched)
"""
import argparse
import datetime
import difflib
import json
import os
import re
import sys
from pathlib import Path

CART_PORTS = (
    "cart_tran_bank3", "cart_tran_bank3_dir", "cart_tran_bank2", "cart_tran_bank2_dir",
    "cart_tran_bank1", "cart_tran_bank1_dir", "cart_tran_bank0", "cart_tran_bank0_dir",
    "cart_tran_pin30", "cart_tran_pin30_dir", "cart_pin30_pwroff_reset",
    "cart_tran_pin31", "cart_tran_pin31_dir",
)
QIP_REL = "common/analogizer/analogizer.qip"
TAP_KEYS = ("clk", "locked", "ce", "hs", "vs", "hblank", "vblank", "rgb")
# Port renames on the glue instance: (regex of the connected net, replacement net).
REWIRE = (
    ("slot_req", "loader_slot_req"), ("slot_ack", "loader_slot_ack"), ("slot_ok", "loader_slot_ok"),
    ("cont1_key", "cont1_key_ana"), ("cont2_key", "cont2_key_ana"), ("video_rgb", "video_rgb_core"),
)


class GenError(Exception):
    pass


def fail(msg):
    raise GenError(msg)


# --------------------------------------------------------------------------- text helpers
def blank_comments(text):
    """Same-length copy of `text` with comments and string literals replaced by spaces."""
    out = list(text)
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if text.startswith("//", i):
            j = text.find("\n", i)
            j = n if j < 0 else j
            for k in range(i, j):
                out[k] = " "
            i = j
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2)
            j = n if j < 0 else j + 2
            for k in range(i, j):
                if out[k] != "\n":
                    out[k] = " "
            i = j
        elif c == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            for k in range(i + 1, min(j, n)):
                out[k] = " "
            i = j + 1
        else:
            i += 1
    return "".join(out)


def match_paren(code, open_idx):
    depth = 0
    for i in range(open_idx, len(code)):
        if code[i] == "(":
            depth += 1
        elif code[i] == ")":
            depth -= 1
            if depth == 0:
                return i
    fail("unbalanced parenthesis")


def module_span(code, name):
    """(start of 'module', index of the ')' closing the port list, index of 'endmodule')."""
    ms = [m for m in re.finditer(rf"\bmodule\s+{re.escape(name)}\b", code)]
    if len(ms) != 1:
        fail(f"module '{name}' found {len(ms)} times (expected 1)")
    m = ms[0]
    i = m.end()
    while code[i].isspace():
        i += 1
    if code[i] == "#":
        i = code.index("(", i)
        i = match_paren(code, i) + 1
        while code[i].isspace():
            i += 1
    if code[i] != "(":
        fail(f"module '{name}': no ANSI port list")
    close = match_paren(code, i)
    end = code.find("endmodule", close)
    if end < 0:
        fail(f"module '{name}': no endmodule")
    return m.start(), close, end


def insert_in_port_list(text, close_idx, addition):
    """Append `,<addition>` after the last code character before the closing paren."""
    code = blank_comments(text)
    j = close_idx - 1
    while code[j].isspace():
        j -= 1
    return text[: j + 1] + "," + addition + text[j + 1:]


def instance_span(code, module, inst):
    """(open, close) of the connection list of `module inst (...)`."""
    hits = []
    for m in re.finditer(rf"\b{re.escape(module)}\b", code):
        if re.search(r"\bmodule\s*$", code[max(0, m.start() - 12): m.start()]):
            continue
        i = m.end()
        while code[i].isspace():
            i += 1
        if code[i] == "#":
            i = code.index("(", i)
            i = match_paren(code, i) + 1
            while code[i].isspace():
                i += 1
        mm = re.match(rf"{re.escape(inst)}\s*\(", code[i:])
        if mm:
            op = i + mm.end() - 1
            hits.append((op, match_paren(code, op)))
    if len(hits) != 1:
        fail(f"instance '{module} {inst}' found {len(hits)} times (expected 1)")
    return hits[0]


def closing_end(code, begin_idx):
    """Index of the `end` that closes the `begin` at begin_idx."""
    depth = 0
    for m in re.finditer(r"\b(begin|end)\b", code[begin_idx:]):
        depth += 1 if m.group(1) == "begin" else -1
        if depth == 0:
            return begin_idx + m.start()
    fail("unbalanced begin/end")


# --------------------------------------------------------------------------- derived values
def phase_incs(mclk):
    ntsc = round(315e6 / 88 * 2 ** 40 / mclk)
    pal = round(4433618.75 * 2 ** 40 / mclk)
    return ntsc, pal


def colorburst(mclk):
    # Time based: the gate opens 0.833 us after line start, closes at 4.167 us, line gate 5 us.
    return round(mclk / 6e6 * 5), round(mclk / 6e6 * 25), round(mclk / 6e6 * 30)


def self_test():
    known = {  # master clock -> values used by the hand-made integrations
        48_000_000: (81994830196, 101558653516, (40, 200, 240)),
        49_218_750: (79964482020, 99043867810, (41, 205, 246)),
        60_000_000: (65595864157, 81246922813, (50, 250, 300)),
    }
    for f, (n, p, cb) in known.items():
        got = (*phase_incs(f), colorburst(f))
        if got != (n, p, cb):
            fail(f"formula mismatch for {f}: {got} != {(n, p, cb)}")
    print("self-test OK: phase increments and colorburst range reproduce the 4 hand-made cores")


# --------------------------------------------------------------------------- core_top rewrite
def notice(kind):
    d = datetime.date.today().isoformat()
    return (f"// Modified {d} by the Analogizer CI generator (tools/analogizer_ci/apply_analogizer.py): "
            f"{kind}. Analogizer support only; core logic unchanged. See Analogizer.md.\n")


def rewrite_top(text, integ):
    if "bazset_analogizer" in text:
        fail("core_top already instantiates bazset_analogizer (hand-made support): "
             "remove 'integration' from cores.json for this core")
    top = integ.get("top_module", "core_top")
    glue_mod, glue_inst = integ["glue_module"], integ["glue_instance"]
    mclk, length = int(integ["master_clk"]), int(integ["line_length"])
    ntsc, pal = phase_incs(mclk)
    cb = colorburst(mclk)

    # 1) rewire the glue instance
    code = blank_comments(text)
    op, cl = instance_span(code, glue_mod, glue_inst)
    body = text[op + 1: cl]
    for net, new in REWIRE:
        pat = re.compile(rf"(\.\w+\s*\(\s*){net}(\s*\))")
        found = pat.findall(blank_comments(body))
        if len(found) != 1:
            fail(f"glue instance '{glue_mod} {glue_inst}': net '{net}' connected {len(found)} times (expected 1)")
        body = pat.sub(rf"\g<1>{new}\g<2>", body)
    j = len(body) - 1
    cbody = blank_comments(body)
    while cbody[j].isspace():
        j -= 1
    body = (body[: j + 1] + ",\n .ana_clk(ana_clk),.ana_locked(ana_locked),.ana_ce(ana_ce),.ana_hs(ana_hs),.ana_vs(ana_vs),\n"
            " .ana_hblank(ana_hblank),.ana_vblank(ana_vblank),.ana_rgb(ana_rgb)" + body[j + 1:])
    text = text[: op + 1] + body + text[cl:]

    # 2) cartridge-port block
    lines = text.split("\n")
    pat = re.compile(r"^\s*assign\s+(\w+)\s*=")
    idx = [i for i, l in enumerate(lines) if (m := pat.match(l)) and m.group(1) in CART_PORTS]
    names = [pat.match(lines[i]).group(1) for i in idx]
    if sorted(names) != sorted(CART_PORTS):
        fail(f"cartridge block: expected the 13 standard assigns, found {sorted(set(CART_PORTS) - set(names))} missing "
             f"and {len(names) - len(set(names))} duplicates")
    a, b = idx[0], idx[-1]
    for i in range(a, b + 1):
        l = lines[i].strip()
        if i not in idx and l and not l.startswith("//"):
            fail(f"cartridge block: unexpected code between the standard assigns (line {i + 1}): {l[:60]}")
    while a > 0 and lines[a - 1].strip().startswith("//"):
        a -= 1
    lines[a: b + 1] = ["// Cartridge port: driven by the Analogizer adapter (bazset_analogizer below)."]
    text = "\n".join(lines)

    # 3) bridge read-back window
    code = blank_comments(text)
    ms = [m for m in re.finditer(r"always\s*@\s*\*\s*begin", code)]
    ms = [m for m in ms if "bridge_rd_data" in code[m.start(): closing_end(code, m.end() - 5) + 3]]
    if len(ms) != 1:
        fail(f"bridge_rd_data combinational block found {len(ms)} times (expected 1)")
    endi = closing_end(code, ms[0].end() - 5)
    k = endi - 1
    while code[k].isspace():
        k -= 1
    if code[k] != ";":
        fail("bridge_rd_data block does not end with a statement")
    text = (text[: k + 1] + "\n else if(ana_bridge_hit) bridge_rd_data=ana_bridge_rd_data;\n" + text[k + 1:])

    # 4) declarations after the module header
    code = blank_comments(text)
    _, close, endmod = module_span(code, top)
    decl = ("\n// Analogizer: bridge read-back window, data-slot router and SNAC pad mix.\n"
            "wire ana_bridge_hit;\nwire [31:0] ana_bridge_rd_data;\n"
            "wire loader_slot_req,loader_slot_ack,loader_slot_ok;\n"
            "wire [31:0] cont1_key_ana,cont2_key_ana;\n"
            "wire ana_pocket_blank;\nwire [23:0] video_rgb_core;\n"
            "wire ana_clk,ana_locked,ana_ce,ana_hs,ana_vs,ana_hblank,ana_vblank;\nwire [23:0] ana_rgb;\n")
    semi = code.index(";", close)
    text = text[: semi + 1] + "\n" + decl + text[semi + 1:]

    # 5) final instantiation, before endmodule of the top
    code = blank_comments(text)
    _, _, endmod = module_span(code, top)
    inst = f"""
// ---------------------------------------------------------------------------
// Analogizer (always on), generated. Native raster exported by {glue_mod}:
// clk_vid {mclk} Hz, {length} visible pixels per line. Provisional sync timing.
// Pocket video is untouched except for the optional "blank Pocket screen"
// setting, which only zeroes active-area pixels (APF control words kept).
// ---------------------------------------------------------------------------
assign video_rgb=(ana_pocket_blank&&video_de)?24'd0:video_rgb_core;

bazset_analogizer #(
 .MASTER_CLK_FREQ({mclk}),.LINE_LENGTH({length}),
 .NTSC_PHASE_INC(40'd{ntsc}),.PAL_PHASE_INC(40'd{pal}),
 .COLORBURST_RANGE({{7'd{cb[0]},10'd{cb[1]},10'd{cb[2]}}})
) analogizer_if(
 .clk_74a(clk_74a),.reset_n(reset_n),.pll_locked(ana_locked),
 .bridge_endian_little(bridge_endian_little),.bridge_addr(bridge_addr),.bridge_rd(bridge_rd),
 .bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .bridge_rd_hit(ana_bridge_hit),.bridge_rd_data(ana_bridge_rd_data),
 .slot_req(slot_req),.slot_id(slot_id),
 .core_slot_req(loader_slot_req),.core_slot_ack(loader_slot_ack),.core_slot_ok(loader_slot_ok),
 .slot_ack(slot_ack),.slot_ok(slot_ok),
 .cont1_key_in(cont1_key),.cont2_key_in(cont2_key),.cont1_key_out(cont1_key_ana),.cont2_key_out(cont2_key_ana),
 .clk_vid(ana_clk),.ce_pix(ana_ce),.r(ana_rgb[23:16]),.g(ana_rgb[15:8]),.b(ana_rgb[7:0]),
 .hs(ana_hs),.vs(ana_vs),.hblank(ana_hblank),.vblank(ana_vblank),
 .pocket_blank_screen(ana_pocket_blank),
 .cart_tran_bank2(cart_tran_bank2),.cart_tran_bank2_dir(cart_tran_bank2_dir),
 .cart_tran_bank3(cart_tran_bank3),.cart_tran_bank3_dir(cart_tran_bank3_dir),
 .cart_tran_bank1(cart_tran_bank1),.cart_tran_bank1_dir(cart_tran_bank1_dir),
 .cart_tran_bank0(cart_tran_bank0),.cart_tran_bank0_dir(cart_tran_bank0_dir),
 .cart_tran_pin30(cart_tran_pin30),.cart_tran_pin30_dir(cart_tran_pin30_dir),
 .cart_pin30_pwroff_reset(cart_pin30_pwroff_reset),
 .cart_tran_pin31(cart_tran_pin31),.cart_tran_pin31_dir(cart_tran_pin31_dir));
"""
    text = text[:endmod] + inst.lstrip("\n") + text[endmod:]
    return notice("instantiates bazset_analogizer (cartridge port, SNAC pads, analogizer.bin slot)") + text


# --------------------------------------------------------------------------- glue rewrite
def rewrite_glue(text, integ):
    tap = integ["tap"]
    missing = [k for k in TAP_KEYS if k not in tap]
    if missing:
        fail(f"integration.tap lacks {missing}")
    code = blank_comments(text)
    _, close, endmod = module_span(code, integ["glue_module"])
    if re.search(r"\bana_clk\b", code):
        fail("glue already exports ana_* (hand-made support)")
    ports = ("\n // Analogizer export: native raster (generated).\n"
             " output wire ana_clk,ana_locked,ana_ce,ana_hs,ana_vs,ana_hblank,ana_vblank,\n"
             " output wire [23:0] ana_rgb\n")
    body = ("\n // Analogizer export only (generated from .github/analogizer/cores.json).\n"
            f" assign ana_clk={tap['clk']};\n assign ana_locked={tap['locked']};\n assign ana_ce={tap['ce']};\n"
            f" assign ana_hs={tap['hs']};\n assign ana_vs={tap['vs']};\n"
            f" assign ana_hblank={tap['hblank']};\n assign ana_vblank={tap['vblank']};\n"
            f" assign ana_rgb={tap['rgb']};\n")
    text = text[:endmod] + body.lstrip("\n") + text[endmod:]
    text = insert_in_port_list(text, close, ports.rstrip("\n"))
    return notice("exports native video timing for the Analogizer video path") + text


def rewrite_qsf(text, project_dir):
    rel = os.path.relpath(QIP_REL, project_dir).replace(os.sep, "/")
    line = f"set_global_assignment -name QIP_FILE {rel}"
    if QIP_REL.split("/")[-1] in text:
        fail("qsf already references analogizer.qip")
    if not text.endswith("\n"):
        text += "\n"
    return text + "# Added by the Analogizer CI generator: Analogizer support only; core logic unchanged. See Analogizer.md.\n" + line + "\n"


# --------------------------------------------------------------------------- driver
def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--core")
    ap.add_argument("--root", default=".")
    ap.add_argument("--manifest", default=".github/analogizer/cores.json")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--diff", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    try:
        if a.self_test:
            self_test()
            return 0
        root = Path(a.root)
        cores = json.load(open(root / a.manifest))["cores"]
        core = next((c for c in cores if c["id"] == a.core), None)
        if not core:
            fail(f"core '{a.core}' not in manifest")
        integ = core.get("integration")
        if not integ:
            print(f"{a.core}: no 'integration' (hand-made support): nothing to do", file=sys.stderr)
            return 0
        qsf = Path(core["project_dir"]) / f"{core['revision']}.qsf"
        plan = [(Path(integ["top"]), lambda t: rewrite_top(t, integ)),
                (Path(integ["glue"]), lambda t: rewrite_glue(t, integ)),
                (qsf, lambda t: rewrite_qsf(t, core["project_dir"]))]
        for rel, fn in plan:
            p = root / rel
            old = p.read_text(encoding="utf-8")
            new = fn(old)
            if a.diff:
                sys.stdout.writelines(difflib.unified_diff(old.splitlines(True), new.splitlines(True),
                                                           f"a/{rel}", f"b/{rel}", n=2))
            if not a.dry_run:
                p.write_text(new, encoding="utf-8")
            print(f"{a.core}: {'checked' if a.dry_run else 'rewrote'} {rel}", file=sys.stderr)
        return 0
    except GenError as e:
        print(f"ERROR (generator pattern no longer matches the upstream sources): {e}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
