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

Cores whose slot/pad/video nets are consumed by several instances (not by one "glue" instance) list them in
"rewire" (module, instance, nets to rename) and name their data-slot nets in "slot".  A tap expression may be
{"expr": "...", "delay": N}: the generator then registers it N cycles on the level's own "clk" tap, which gives the
same alignment as the author's own delayed sync/enable signals.

Cores whose top level owns the raster and the data-slot logic list "inline_tap" (tap expressions evaluated in the top
module, no glue instance) and "patches" (exact text replacements, each must match exactly "count" times, default 1:
the generator stops if the author's text changes).

Cores whose APF shell is several modules deep (a thin core_top forwarding every port) integrate at the module that
owns the APF ports ("top_module"/"top"), and use: "top_tap" (tap keys evaluated in that top module, e.g. clk and locked,
the chain then provides only the rest), "cart_disconnect" ({module, instance}: the author's cartridge-port tie-offs live
in a submodule, so its 13 cartridge connections are left open instead of removing 13 assigns), "slot_router":
"external" (the data-slot router is inserted in the author's own bridge-command wiring with "patches", using
common/analogizer/bazset_slot_router.sv, so the Analogizer instance gets its slot ports tied off), "reset_net" (net that
carries the APF reset_n at the top) and "exports" (extra signals threaded up from a deep module to the top through
every level: name, width, expr evaluated in the origin module, levels = origin first, top last, each upper level
naming the instance of the previous level's module).

"lean": true builds the layer without the scandoubler and HQ2x (bazset_analogizer parameter LEAN=1): a size-saving
build for cores that do not fit with the full layer. The 15 kHz RGBS / YPbPr / Y/C outputs and the SNAC pads are
unchanged; the scandoubler and HQ2x options of analogizer.bin then pass the 15 kHz video through.

"links" (optional) lists symlinks the author's own build layout needs (for example a relative
MIF path that only resolves from another folder); they are created in the working tree only. With "if_missing": true
a link is made only when the author's tree does not have the file (the four unmodified APF template files that Seta
68K leaves out are taken from the identical copies in Qix; once the author adds them the link is skipped).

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


def add_port(text, module, decl):
    """Append one port declaration (e.g. "output wire ana_x") to the ANSI port list of `module`."""
    code = blank_comments(text)
    _, close, _ = module_span(code, module)
    return insert_in_port_list(text, close, "\n // Analogizer export (generated).\n " + decl)


def add_conn(text, module, inst, conn):
    """Append one named connection to the instance `module inst(...)`."""
    code = blank_comments(text)
    op, cl = instance_span(code, module, inst)
    seg = text[op + 1: cl]
    cseg = blank_comments(seg)
    j = len(seg) - 1
    while cseg[j].isspace():
        j -= 1
    seg = seg[: j + 1] + ",\n " + conn + seg[j + 1:]
    return text[: op + 1] + seg + text[cl:]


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


def rewrite_top(text, integ, bisect=0):
    if "bazset_analogizer" in text:
        fail("core_top already instantiates bazset_analogizer (hand-made support): "
             "remove 'integration' from cores.json for this core")
    top = integ.get("top_module", "core_top")
    glue_mod, glue_inst = integ.get("glue_module"), integ.get("glue_instance")
    inline = integ.get("inline_tap")
    if not inline and not (glue_mod and glue_inst):
        fail("integration needs glue_module and glue_instance (or inline_tap)")
    mclk, length = int(integ["master_clk"]), int(integ["line_length"])
    ntsc, pal = phase_incs(mclk)
    cb = colorburst(mclk)
    top_tap = integ.get("top_tap", {})
    glue_keys = [k for k in TAP_KEYS if k not in top_tap]
    ext_router = integ.get("slot_router") == "external"
    reset_net = integ.get("reset_net", "reset_n")
    if ext_router and "slot_router" in integ and integ["slot_router"] != "external":
        fail("slot_router must be 'external'")

    # 1) rewire the instances that consume the data-slot, pad and video nets
    slot = integ.get("slot", {"req": "slot_req", "id": "slot_id", "ack": "slot_ack", "ok": "slot_ok"})
    rewire = integ.get("rewire")
    if rewire is None:
        if not glue_mod:
            fail("an inline integration must list 'rewire' (it may be empty when 'patches' do the renaming)")
        rewire = [{
            "module": glue_mod, "instance": glue_inst,
            "nets": {slot["req"]: "loader_slot_req", slot["ack"]: "loader_slot_ack", slot["ok"]: "loader_slot_ok",
                     "cont1_key": "cont1_key_ana", "cont2_key": "cont2_key_ana", "video_rgb": "video_rgb_core"}}]
    for r in rewire:
        code = blank_comments(text)
        op, cl = instance_span(code, r["module"], r["instance"])
        body = text[op + 1: cl]
        for net, new in r["nets"].items():
            pat = re.compile(rf"(\.\w+\s*\(\s*){re.escape(net)}(\s*\))")
            found = pat.findall(blank_comments(body))
            if len(found) != 1:
                fail(f"instance '{r['module']} {r['instance']}': net '{net}' connected {len(found)} times (expected 1)")
            body = pat.sub(rf"\g<1>{new}\g<2>", body)
        text = text[: op + 1] + body + text[cl:]
    if not inline:
        # the glue instance also receives the exported native raster
        code = blank_comments(text)
        op, cl = instance_span(code, glue_mod, glue_inst)
        body = text[op + 1: cl]
        j = len(body) - 1
        cbody = blank_comments(body)
        while cbody[j].isspace():
            j -= 1
        conn = ",".join(f".ana_{k}(ana_{k})" for k in glue_keys)
        if not top_tap:  # keep the long-standing layout of the generated text
            conn = (".ana_clk(ana_clk),.ana_locked(ana_locked),.ana_ce(ana_ce),.ana_hs(ana_hs),.ana_vs(ana_vs),\n"
                    " .ana_hblank(ana_hblank),.ana_vblank(ana_vblank),.ana_rgb(ana_rgb)")
        body = body[: j + 1] + ",\n " + conn + body[j + 1:]
        text = text[: op + 1] + body + text[cl:]
    # extra signals threaded up to this top module (the upper end of each export)
    for ex in integ.get("exports", []):
        lv = ex["levels"]
        if lv[-1]["module"] != top or len(lv) < 2:
            fail(f"export {ex['name']}: the last level must be the top module '{top}' and there must be at least two levels")
        text = add_conn(text, lv[-2]["module"], lv[-1]["instance"], f".{ex['name']}({ex['name']})")

    # 2) cartridge-port block
    cd = integ.get("cart_disconnect")
    cart_off = bool(bisect & 4)  # diagnostic build: the author's cartridge tie-offs stay, the layer drives dummy wires
    if cart_off:
        pass
    elif cd:
        # the author's tie-offs sit in a submodule: leave its 13 cartridge connections open, so that the only
        # driver of these pins in the top module is the Analogizer
        code = blank_comments(text)
        op, cl = instance_span(code, cd["module"], cd["instance"])
        body = text[op + 1: cl]
        for port in CART_PORTS:
            pat = re.compile(rf"(\.{port}\s*\()\s*{port}\s*(\))")
            n = len(pat.findall(blank_comments(body)))
            if n != 1:
                fail(f"instance '{cd['module']} {cd['instance']}': cartridge connection '{port}' found {n} times (expected 1)")
            body = pat.sub(r"\g<1>\g<2>", body)
        text = text[: op + 1] + body + text[cl:]
    else:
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

    # 3) bridge read-back window (skipped when a patch already wired ana_bridge_hit into the author's block)
    code = blank_comments(text)
    if not re.search(r"\bana_bridge_hit\b", code):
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
            + ("" if ext_router else "wire loader_slot_req,loader_slot_ack,loader_slot_ok;\n")
            + "wire [31:0] cont1_key_ana,cont2_key_ana;\n"
            "wire ana_pocket_blank;\nwire [23:0] video_rgb_core;\n"
            "wire ana_clk,ana_locked,ana_ce,ana_hs,ana_vs,ana_hblank,ana_vblank;\nwire [23:0] ana_rgb;\n")
    if cart_off:
        decl += ("wire [7:0] ana_cart_b1,ana_cart_b2,ana_cart_b3;wire [7:4] ana_cart_b0;\n"
                 "wire ana_cart_b0_dir,ana_cart_b1_dir,ana_cart_b2_dir,ana_cart_b3_dir,ana_cart_p30,ana_cart_p30_dir,ana_cart_p30_rst,"
                 "ana_cart_p31,ana_cart_p31_dir;\n")
    for ex in integ.get("exports", []):
        w = int(ex.get("width", 1))
        decl += f"wire {'[' + str(w - 1) + ':0] ' if w > 1 else ''}{ex['name']};\n"
    semi = code.index(";", close)
    text = text[: semi + 1] + "\n" + decl + text[semi + 1:]

    # 5) final instantiation, before endmodule of the top
    code = blank_comments(text)
    _, _, endmod = module_span(code, top)
    src = glue_mod if glue_mod else top
    if inline and set(inline) != set(TAP_KEYS):
        fail(f"inline_tap must define {sorted(set(TAP_KEYS) - set(inline))}")
    if inline and top_tap:
        fail("inline_tap and top_tap are mutually exclusive")
    own_top = inline or top_tap
    tap_text = (" // Analogizer export only (generated from .github/analogizer/cores.json).\n"
                + tap_assigns(own_top, "the top module")) if own_top else ""
    if ext_router:
        slot_conn = (".slot_req(1'b0),.slot_id(16'd0),\n .core_slot_req(),.core_slot_ack(1'b0),.core_slot_ok(1'b0),\n"
                     " .slot_ack(),.slot_ok(),")
    else:
        slot_conn = (f".slot_req({slot['req']}),.slot_id({slot['id']}),\n"
                     " .core_slot_req(loader_slot_req),.core_slot_ack(loader_slot_ack),.core_slot_ok(loader_slot_ok),\n"
                     f" .slot_ack({slot['ack']}),.slot_ok({slot['ok']}),")
    lean_param = "\n .LEAN(1)," if integ.get("lean") else ""
    if bisect & 3:
        lean_param += f"\n .BISECT(2'd{bisect & 3}),"
    cart = {p: p for p in CART_PORTS}
    if cart_off:
        cart.update({"cart_tran_bank2": "ana_cart_b2", "cart_tran_bank2_dir": "ana_cart_b2_dir",
                     "cart_tran_bank3": "ana_cart_b3", "cart_tran_bank3_dir": "ana_cart_b3_dir",
                     "cart_tran_bank1": "ana_cart_b1", "cart_tran_bank1_dir": "ana_cart_b1_dir",
                     "cart_tran_bank0": "ana_cart_b0", "cart_tran_bank0_dir": "ana_cart_b0_dir",
                     "cart_tran_pin30": "ana_cart_p30", "cart_tran_pin30_dir": "ana_cart_p30_dir",
                     "cart_pin30_pwroff_reset": "ana_cart_p30_rst",
                     "cart_tran_pin31": "ana_cart_p31", "cart_tran_pin31_dir": "ana_cart_p31_dir"})
    inst = f"""
// ---------------------------------------------------------------------------
// Analogizer (always on), generated. Native raster exported by {src}:
// clk_vid {mclk} Hz, {length} visible pixels per line. Provisional sync timing.
// Pocket video is untouched except for the optional "blank Pocket screen"
// setting, which only zeroes active-area pixels (APF control words kept).
// ---------------------------------------------------------------------------
assign video_rgb=(ana_pocket_blank&&video_de)?24'd0:video_rgb_core;

bazset_analogizer #(
 .MASTER_CLK_FREQ({mclk}),.LINE_LENGTH({length}),{lean_param}
 .NTSC_PHASE_INC(40'd{ntsc}),.PAL_PHASE_INC(40'd{pal}),
 .COLORBURST_RANGE({{7'd{cb[0]},10'd{cb[1]},10'd{cb[2]}}})
) analogizer_if(
 .clk_74a(clk_74a),.reset_n({reset_net}),.pll_locked(ana_locked),
 .bridge_endian_little(bridge_endian_little),.bridge_addr(bridge_addr),.bridge_rd(bridge_rd),
 .bridge_wr(bridge_wr),.bridge_wr_data(bridge_wr_data),
 .bridge_rd_hit(ana_bridge_hit),.bridge_rd_data(ana_bridge_rd_data),
 {slot_conn}
 .cont1_key_in(cont1_key),.cont2_key_in(cont2_key),.cont1_key_out(cont1_key_ana),.cont2_key_out(cont2_key_ana),
 .clk_vid(ana_clk),.ce_pix(ana_ce),.r(ana_rgb[23:16]),.g(ana_rgb[15:8]),.b(ana_rgb[7:0]),
 .hs(ana_hs),.vs(ana_vs),.hblank(ana_hblank),.vblank(ana_vblank),
 .pocket_blank_screen(ana_pocket_blank),
 .cart_tran_bank2({cart['cart_tran_bank2']}),.cart_tran_bank2_dir({cart['cart_tran_bank2_dir']}),
 .cart_tran_bank3({cart['cart_tran_bank3']}),.cart_tran_bank3_dir({cart['cart_tran_bank3_dir']}),
 .cart_tran_bank1({cart['cart_tran_bank1']}),.cart_tran_bank1_dir({cart['cart_tran_bank1_dir']}),
 .cart_tran_bank0({cart['cart_tran_bank0']}),.cart_tran_bank0_dir({cart['cart_tran_bank0_dir']}),
 .cart_tran_pin30({cart['cart_tran_pin30']}),.cart_tran_pin30_dir({cart['cart_tran_pin30_dir']}),
 .cart_pin30_pwroff_reset({cart['cart_pin30_pwroff_reset']}),
 .cart_tran_pin31({cart['cart_tran_pin31']}),.cart_tran_pin31_dir({cart['cart_tran_pin31_dir']}));
"""
    text = text[:endmod] + tap_text + inst.lstrip("\n") + text[endmod:]
    code = blank_comments(text)
    checked = ("cont1_key_ana", "cont2_key_ana", "video_rgb_core")
    if not ext_router:
        checked = ("loader_slot_req", "loader_slot_ack", "loader_slot_ok") + checked
    for net in checked:
        if len(re.findall(rf"\b{net}\b", code)) < 3:
            fail(f"net '{net}' is declared and wired to the Analogizer but nothing in the core uses it "
                 f"(add it to 'rewire' or 'patches')")
    return notice("instantiates bazset_analogizer (cartridge port, SNAC pads, analogizer.bin slot)") + text


# --------------------------------------------------------------------------- glue / adapter chain
TAP_WIDTH = {k: ("[23:0] " if k == "rgb" else "") for k in TAP_KEYS}


def chain_of(integ):
    """Levels from the glue (instantiated by core_top) down to the module that owns the native raster.

    Without an explicit "chain", the glue itself owns it and "tap" holds its expressions. With a chain, every
    level lists the expressions it defines itself in its own "tap"; the other signals are forwarded from the
    child instance ("child_module"/"child_instance"). The deepest level has no child.
    """
    if "chain" in integ:
        return integ["chain"]
    return [{"file": integ["glue"], "module": integ["glue_module"], "tap": integ["tap"]}]


def tap_assigns(own, where):
    """Verilog for a level's own tap expressions (plain assigns, or registered copies for {"expr","delay"})."""
    bad = set(own) - set(TAP_KEYS)
    if bad:
        fail(f"tap keys {sorted(bad)} are not valid (valid: {TAP_KEYS})")
    body = ""
    for k in TAP_KEYS:
        if k not in own:
            continue
        v = own[k]
        if isinstance(v, dict):  # registered copy, aligned like the author's own delayed signals
            n = int(v.get("delay", 0))
            clk = own.get("clk")
            if n < 1 or not isinstance(clk, str) or not v.get("expr"):
                fail(f"tap '{k}' in {where}: a delayed tap needs expr, delay >= 1 and a 'clk' tap on the same level")
            body += (f" reg [{n - 1}:0] ana_{k}_dly=0;\n always @(posedge {clk}) ana_{k}_dly<="
                     + (f"{{ana_{k}_dly[{n - 2}:0],({v['expr']})}}" if n > 1 else f"({v['expr']})") + ";\n"
                     f" assign ana_{k}=ana_{k}_dly[{n - 1}];\n")
        else:
            body += f" assign ana_{k}={v};\n"
    return body


def rewrite_chain(texts, integ):
    """Patch every module of the chain in `texts` (path -> text). Returns the set of paths changed."""
    chain = chain_of(integ)
    exported = []  # keys each level exports, deepest first
    below = set()
    for lvl in reversed(chain):
        own = set(lvl.get("tap", {}))
        bad = own - set(TAP_KEYS)
        if bad:
            fail(f"tap keys {sorted(bad)} are not valid (valid: {TAP_KEYS})")
        below = own | below
        exported.append(below)
    exported.reverse()
    top_tap = set(integ.get("top_tap", {}))
    if exported[0] & top_tap:
        fail(f"the chain exports {sorted(exported[0] & top_tap)}, which top_tap already defines")
    need = set(TAP_KEYS) - top_tap
    if exported[0] != need:
        fail(f"the chain does not provide {sorted(need - exported[0])}")
    touched = set()
    for i, lvl in enumerate(chain):
        f = lvl["file"]
        text = texts[f]
        if re.search(r"\bana_clk\b", blank_comments(text)) and f not in touched:
            fail(f"{f} already exports ana_* (hand-made support)")
        own = lvl.get("tap", {})
        keys = [k for k in TAP_KEYS if k in exported[i]]
        # 1) the module's own assigns, before its endmodule
        code = blank_comments(text)
        _, close, endmod = module_span(code, lvl["module"])
        body = tap_assigns(own, f)
        # 2) forward what the child exports into this module's ports
        if i + 1 < len(chain):
            nxt = chain[i + 1]
            op, cl = instance_span(code, nxt["module"], lvl["child_instance"])
            fwd = [k for k in TAP_KEYS if k in exported[i + 1] and k not in own]
            conn = ",\n ".join(f".ana_{k}(ana_{k})" for k in fwd)
            seg = text[op + 1: cl]
            cseg = blank_comments(seg)
            j = len(seg) - 1
            while cseg[j].isspace():
                j -= 1
            seg = seg[: j + 1] + ",\n " + conn + seg[j + 1:]
            text = text[: op + 1] + seg + text[cl:]
            code = blank_comments(text)
            _, close, endmod = module_span(code, lvl["module"])
        if body:
            text = text[:endmod] + " // Analogizer export only (generated from .github/analogizer/cores.json).\n" + body + text[endmod:]
        # 3) output ports in the header (done last: it shifts the offsets above)
        code = blank_comments(text)
        _, close, _ = module_span(code, lvl["module"])
        ports = "\n // Analogizer export: native raster (generated)."
        for k in keys:
            ports += f"\n output wire {TAP_WIDTH[k]}ana_{k}" + ("," if k != keys[-1] else "")
        text = insert_in_port_list(text, close, ports)
        texts[f] = text
        touched.add(f)
    return touched


def rewrite_exports(texts, integ):
    """Thread the "exports" signals from their origin module up to (not including) the top module.

    `texts` maps path -> text for every file of the non-top levels. Returns the set of paths changed.
    """
    top = integ.get("top_module", "core_top")
    touched = set()
    for ex in integ.get("exports", []):
        name, lv = ex["name"], ex["levels"]
        w = int(ex.get("width", 1))
        decl = f"output wire {'[' + str(w - 1) + ':0] ' if w > 1 else ''}{name}"
        for i, l in enumerate(lv[:-1]):  # the top level is done in rewrite_top
            f, text = l["file"], texts[l["file"]]
            if re.search(rf"\b{re.escape(name)}\b", blank_comments(text)) and f not in touched:
                fail(f"{f} already uses '{name}'")
            if i > 0:
                text = add_conn(text, lv[i - 1]["module"], l["instance"], f".{name}({name})")
            else:
                code = blank_comments(text)
                _, _, endmod = module_span(code, l["module"])
                text = (text[:endmod] + " // Analogizer export only (generated from .github/analogizer/cores.json).\n"
                        f" assign {name}={ex['expr']};\n" + text[endmod:])
            texts[f] = add_port(text, l["module"], decl)
            touched.add(f)
    return touched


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
    ap.add_argument("--bisect", type=int, default=0, choices=range(8),
                    help="diagnostic builds only: bit0 pads straight through, bit1 slot router as a wire, bit2 cartridge pins left to the author's tie-offs")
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
        old = {}
        new = {}

        def load(f):
            if f not in old:
                old[f] = (root / f).read_text(encoding="utf-8")
            return old[f]

        # exact text patches on the author's sources, applied before the standard rewrite
        pre = {}
        for pch in integ.get("patches", []):
            f = pch.get("file", integ["top"])
            t = pre.get(f, load(f))
            n, want = t.count(pch["old"]), int(pch.get("count", 1))
            if n != want:
                fail(f"patch in {f}: text found {n} times (expected {want}): {pch['old'][:70]!r}")
            pre[f] = t.replace(pch["old"], pch["new"])
        top = integ["top"]
        new[top] = rewrite_top(pre.get(top, load(top)), integ, a.bisect)
        texts = {}
        for lvl in chain_of(integ) if (integ.get("glue_module") and not integ.get("inline_tap")) else []:
            texts.setdefault(lvl["file"], pre.get(lvl["file"], load(lvl["file"])))
        for f in texts:
            load(f)
        touched = rewrite_chain(texts, integ) if texts else set()
        for f in sorted(touched):
            new[f] = notice("exports native video timing for the Analogizer video path") + texts[f]
        etexts = {}
        for ex in integ.get("exports", []):
            for l in ex["levels"][:-1]:
                if l["file"] in texts:
                    fail(f"{l['file']} is both a video-chain level and an export level")
                etexts.setdefault(l["file"], pre.get(l["file"], load(l["file"])))
        for f in etexts:
            load(f)
        for f in sorted(rewrite_exports(etexts, integ)):
            new[f] = notice("exports an APF signal for the Analogizer") + etexts[f]
        for f, t in pre.items():
            if f != top and f not in new:
                new[f] = notice("renames nets for the Analogizer data-slot router") + t
        q = str(qsf).replace(os.sep, "/")
        old[q] = (root / qsf).read_text(encoding="utf-8")
        new[q] = rewrite_qsf(old[q], core["project_dir"])
        for ln in integ.get("links", []):
            lp, target = root / ln["path"], ln["target"]
            if not (lp.parent / target).exists():
                fail(f"link target {target} (from {ln['path']}) does not exist")
            if lp.is_symlink() and os.readlink(lp) == target:
                continue
            if ln.get("if_missing") and (lp.exists() or lp.is_symlink()):
                print(f"{a.core}: {ln['path']} is present in the author's sources: not linked", file=sys.stderr)
                continue
            if lp.exists() or lp.is_symlink():
                fail(f"{ln['path']} already exists and is not the expected link to {target}")
            if not a.dry_run:
                lp.symlink_to(target)
            print(f"{a.core}: link {ln['path']} -> {target}", file=sys.stderr)
        for rel in new:
            if a.diff:
                sys.stdout.writelines(difflib.unified_diff(old[rel].splitlines(True), new[rel].splitlines(True),
                                                           f"a/{rel}", f"b/{rel}", n=2))
            if not a.dry_run:
                (root / rel).write_text(new[rel], encoding="utf-8")
            print(f"{a.core}: {'checked' if a.dry_run else 'rewrote'} {rel}", file=sys.stderr)
        return 0
    except GenError as e:
        print(f"ERROR (generator pattern no longer matches the upstream sources): {e}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
