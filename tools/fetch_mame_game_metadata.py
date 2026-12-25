#!/usr/bin/env python3
"""Fetch MAME machine metadata and add source-linked original-arcade tables.

This documents original arcade records only. It does not claim Pocket compatibility
or modify any core, ROM builder, bitstream, or ROM data.
"""
from pathlib import Path
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor, as_completed
import csv, html, json, urllib.request

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
SOURCE = "https://data.spludlow.co.uk/mame/machine/"
START = "<!-- BAZSET_MAME_METADATA_START -->"
END = "<!-- BAZSET_MAME_METADATA_END -->"
GALLERY_END = "<!-- BAZSET_MAME_SCREENSHOTS_END -->"

def items():
    path = DOCS / "SCREENSHOT_SOURCE_AUDIT.tsv"
    with path.open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f, delimiter="\t"))

def as_list(value):
    if value is None:
        return []
    return value if isinstance(value, list) else [value]

def clock(value):
    if value in (None, ""):
        return ""
    try:
        n = float(value)
    except (ValueError, TypeError):
        return str(value)
    if n >= 1_000_000:
        return f"{n/1_000_000:.2f} MHz"
    if n >= 1_000:
        return f"{n/1_000:.1f} kHz"
    return f"{n:g} Hz"

def chips(machine, kind):
    values = []
    for chip in as_list(machine.get("chip")):
        if not isinstance(chip, dict) or chip.get("type") != kind:
            continue
        name = chip.get("name", "").strip()
        if not name or name.casefold() in {"speaker", "mono"}:
            continue
        value = name
        rate = clock(chip.get("clock"))
        if rate:
            value += " @ " + rate
        if value not in values:
            values.append(value)
    return "; ".join(values) if values else "not listed"

def display_data(machine):
    parts = []
    for d in as_list(machine.get("display")):
        if not isinstance(d, dict):
            continue
        size = ""
        if d.get("width") and d.get("height"):
            size = f'{d["width"]}×{d["height"]}'
        rotate = f'rotate {d["rotate"]}°' if d.get("rotate") not in (None, "") else ""
        refresh = f'{float(d["refresh"]):.2f} Hz' if d.get("refresh") not in (None, "") else ""
        desc = ", ".join(x for x in [size, rotate, refresh] if x)
        if desc and desc not in parts:
            parts.append(desc)
    return "; ".join(parts) if parts else "not listed"

def controls_data(machine):
    inp = machine.get("input") or {}
    controls = []
    for c in as_list(inp.get("control") if isinstance(inp, dict) else None):
        if not isinstance(c, dict):
            continue
        kind = c.get("type", "control")
        ways = c.get("ways")
        buttons = c.get("buttons")
        desc = kind
        if ways:
            desc += f' {ways}-way'
        if buttons:
            desc += f', {buttons} button(s)'
        if desc not in controls:
            controls.append(desc)
    players = inp.get("players", "") if isinstance(inp, dict) else ""
    return str(players or "not listed"), "; ".join(controls) if controls else "not listed"

def fetch(row):
    setname = row["setname"]
    mame_set = setname.lower()
    url = SOURCE + mame_set + ".json"
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "BAZSET-Arcade-Documentation/1.0"})
        with urllib.request.urlopen(req, timeout=12) as response:
            payload = json.loads(response.read().decode("utf-8-sig"))
        machine = payload.get("machine", {})
        if not machine or machine.get("name") != mame_set:
            raise ValueError("MAME JSON machine name does not match requested set")
        players, controls = controls_data(machine)
        return {
            "core": row["core"], "project_title": row["title"], "setname": setname,
            "mame_title": machine.get("description", ""), "year": machine.get("year", ""),
            "manufacturer": machine.get("manufacturer", ""), "players": players,
            "display": display_data(machine), "cpu": chips(machine, "cpu"),
            "audio": chips(machine, "audio"), "controls": controls,
            "driver_status": (machine.get("driver") or {}).get("status", ""),
            "sourcefile": machine.get("sourcefile", ""), "source_url": SOURCE + mame_set,
            "status": "OK"
        }
    except Exception as exc:
        return {
            "core": row["core"], "project_title": row["title"], "setname": setname,
            "mame_title": "", "year": "", "manufacturer": "", "players": "",
            "display": "", "cpu": "", "audio": "", "controls": "",
            "driver_status": "", "sourcefile": "", "source_url": SOURCE + mame_set,
            "status": "ERROR: " + str(exc)
        }

def gallery_block(rows):
    cells = []
    for row in rows:
        title = html.escape(row["mame_title"] or row["project_title"], quote=True)
        link = html.escape(row["source_url"], quote=True)
        vals = [row["year"] or "not listed", row["manufacturer"] or "not listed",
                row["players"], row["display"], row["cpu"], row["audio"], row["controls"]]
        vals = [html.escape(str(x), quote=True) for x in vals]
        cells.append(
            "<tr>"
            f'<td><a href="{link}">{html.escape(row["setname"])}</a></td>'
            f"<td>{title}</td>" + "".join(f"<td>{v}</td>" for v in vals) +
            "</tr>"
        )
    n = len(cells)
    lines = [START, "## Verified original arcade game and hardware data", ""]
    if n > 12:
        lines += [f"<details><summary>View MAME data for all {n} supported sets</summary>", ""]
    lines += [
        "The following fields are taken from the matching MAME machine record. They describe the "
        "original arcade set, **not Pocket compatibility, Pocket controls, or BAZSET test results**.",
        "", "<table>", "<thead><tr><th>MAME set</th><th>MAME title</th><th>Year</th>"
        "<th>Manufacturer</th><th>Players</th><th>Original display</th><th>CPU</th>"
        "<th>Audio devices</th><th>Original controls</th></tr></thead><tbody>"
    ]
    lines += cells
    lines += ["</tbody></table>"]
    if n > 12:
        lines += ["", "</details>"]
    lines += ["", "*Source: [Spludlow Data Web MAME machine records](https://data.spludlow.co.uk/). "
              "The exact set-by-set values and source URLs are recorded in "
              "[MAME_METADATA_AUDIT.tsv](../docs/MAME_METADATA_AUDIT.tsv).*", "", END]
    return "\n".join(lines)

def insert(readme, block):
    if START in readme and END in readme:
        before, rest = readme.split(START, 1)
        _, after = rest.split(END, 1)
        readme = before.rstrip() + "\n\n" + after.lstrip()
    if GALLERY_END in readme:
        pos = readme.index(GALLERY_END) + len(GALLERY_END)
        return readme[:pos] + "\n\n" + block + "\n\n" + readme[pos:].lstrip()
    return readme.rstrip() + "\n\n" + block + "\n"

def main():
    source_rows = items()
    results = []
    with ThreadPoolExecutor(max_workers=12) as pool:
        futures = [pool.submit(fetch, row) for row in source_rows]
        for future in as_completed(futures):
            results.append(future.result())
    results.sort(key=lambda x: (x["core"], x["mame_title"].casefold(), x["setname"]))
    audit = DOCS / "MAME_METADATA_AUDIT.tsv"
    fields = ["core","project_title","setname","mame_title","year","manufacturer","players",
              "display","cpu","audio","controls","driver_status","sourcefile","source_url","status"]
    with audit.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields, delimiter="\t")
        writer.writeheader()
        writer.writerows(results)
    grouped = defaultdict(list)
    for row in results:
        if row["status"] == "OK":
            grouped[row["core"]].append(row)
    updated = []
    for core, rows in grouped.items():
        readme = ROOT / core / "README.md"
        if not readme.exists():
            continue
        text = insert(readme.read_text(encoding="utf-8"), gallery_block(rows))
        readme.write_text(text, encoding="utf-8", newline="\n")
        updated.append(core)
    errors = [r for r in results if r["status"] != "OK"]
    print(f"MAME metadata records: {len(results)} | verified: {len(results)-len(errors)} | errors: {len(errors)}")
    print(f"README hardware/game tables updated: {len(updated)} | audit: {audit}")
    for row in errors:
        print("ERROR", row["core"], row["setname"], row["status"])

if __name__ == "__main__":
    main()
