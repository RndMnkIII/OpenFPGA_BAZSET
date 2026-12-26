#!/usr/bin/env python3
"""Fetch one verified MAME screenshot for every BAZSET MRA set and custom-builder game.

Images are historical arcade references, not Pocket captures. This tool never
reads, modifies, packages, or uploads game ROMs or FPGA build artifacts.
"""
from pathlib import Path
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor, as_completed
import csv, hashlib, html, re, struct, urllib.request, xml.etree.ElementTree as ET, zlib

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
SOURCE_BASE = "https://data.spludlow.co.uk/mame/machine/"
MARKER_START = "<!-- BAZSET_MAME_SCREENSHOTS_START -->"
MARKER_END = "<!-- BAZSET_MAME_SCREENSHOTS_END -->"

def core_slug(value):
    aliases = {"Seta_68K": "seta_68k", "Toaplan68K": "toaplan68k"}
    if value in aliases:
        return aliases[value]
    value = re.sub(r"([a-z0-9])([A-Z])", r"\1_\2", value)
    return re.sub(r"[^a-zA-Z0-9]+", "_", value).strip("_").lower()

def collect():
    result = []
    ignored = {".git", "docs", "tools", "Pocket_Manager_Public"}
    for core in sorted(p for p in ROOT.iterdir() if p.is_dir() and p.name not in ignored):
        mra_dir = core / "mra"
        if not mra_dir.is_dir():
            continue
        for path in sorted(mra_dir.glob("*.mra")):
            try:
                root = ET.parse(path).getroot()
                name, setname = root.findtext("name"), root.findtext("setname")
                if not name or not setname or not re.fullmatch(r"[A-Za-z0-9_.-]+", setname):
                    continue
                result.append((core.name, name, setname))
            except (ET.ParseError, OSError):
                continue
    # Additional supported game/set entries absent from checked-in MRA recipes:
    # six custom-builder single-game cores, four CPS3 titles, four UPL sets and two Galaxian sets.
    # Mappings come from project manifests/docs and are verified against MAME machine records.
    result.extend([
        ("B_Rap_Boys", "B.Rap Boys (World)", "brapboys"),
        ("Gals_Panic_II", "Gals Panic II (Asia)", "galpani2"),
        ("Gorf", "Gorf", "gorf"),
        ("Meikyu_Jima", "Meikyu Jima (Japan)", "kikcubic"),
        ("Toki", "Toki (World, set 1)", "toki"),
        ("Wizard_of_Wor", "Wizard of Wor", "wow"),
        ("CPS3", "Street Fighter III: New Generation (Asia 970204, NO CD, BIOS set 1)", "sfiiin"),
        ("CPS3", "Red Earth (Asia 961121, NO CD)", "redearthn"),
        ("CPS3", "JoJo's Venture (Asia 990128, NO CD)", "jojon"),
        ("CPS3", "Street Fighter III 2nd Impact: Giant Attack (Asia 970930, NO CD)", "sfiii2n"),
        ("UPL_Arcade_Collection", "Ninja-Kid II / NinjaKun Ashura no Shou (set 1)", "ninjakd2"),
        ("UPL_Arcade_Collection", "Ninja-Kid II / NinjaKun Ashura no Shou (set 4)", "ninjakd2c"),
        ("UPL_Arcade_Collection", "Rad Action / NinjaKun Ashura no Shou", "rdaction"),
        ("UPL_Arcade_Collection", "JT 104 / NinjaKun Ashura no Shou", "jt104"),
        ("Galaxian_Hardware", "Moon Cresta (Nichibutsu)", "mooncrst"),
        ("Galaxian_Hardware", "Victory (Comsoft)", "victoryc"),
    ])
    return result

def png_dimensions(data):
    signature = b"\x89PNG\r\n\x1a\n"
    if not data.startswith(signature):
        raise ValueError("response is not a PNG")
    offset, width, height, idat, ended = 8, 0, 0, [], False
    while offset + 12 <= len(data):
        length = struct.unpack(">I", data[offset:offset+4])[0]
        kind = data[offset+4:offset+8]
        end = offset + 8 + length
        if end + 4 > len(data):
            raise ValueError("truncated PNG chunk")
        payload = data[offset+8:end]
        crc = struct.unpack(">I", data[end:end+4])[0]
        if zlib.crc32(kind + payload) & 0xffffffff != crc:
            raise ValueError("PNG chunk CRC mismatch")
        if kind == b"IHDR":
            if length != 13:
                raise ValueError("invalid PNG IHDR")
            width, height = struct.unpack(">II", payload[:8])
        elif kind == b"IDAT":
            idat.append(payload)
        elif kind == b"IEND":
            ended = True
            break
        offset = end + 4
    if not ended or not idat or not width or not height:
        raise ValueError("incomplete PNG")
    zlib.decompress(b"".join(idat))
    return width, height

def fetch(item):
    core, name, setname = item
    mame_set = setname.lower()
    rel = Path("docs/assets/references") / core_slug(core) / "mame" / f"{mame_set}.png"
    dest = ROOT / rel
    url = SOURCE_BASE + mame_set + ".png"
    try:
        if dest.exists():
            data = dest.read_bytes()
        else:
            request = urllib.request.Request(url, headers={"User-Agent": "BAZSET-Arcade-Documentation/1.0"})
            with urllib.request.urlopen(request, timeout=12) as response:
                data = response.read()
        width, height = png_dimensions(data)
        if width < 100 or height < 100:
            raise ValueError(f"image dimensions too small: {width}x{height}")
        if not dest.exists():
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
        return {"core": core, "title": name, "setname": setname, "path": rel.as_posix(),
                "source": url, "page": SOURCE_BASE + mame_set, "width": width, "height": height,
                "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest(), "status": "OK"}
    except Exception as exc:
        return {"core": core, "title": name, "setname": setname, "path": rel.as_posix(),
                "source": url, "page": SOURCE_BASE + mame_set, "width": "", "height": "",
                "bytes": "", "sha256": "", "status": "ERROR: " + str(exc)}

def make_gallery(rows):
    cells = []
    for row in rows:
        title = html.escape(row["title"], quote=True)
        path = "../" + row["path"].replace("docs/", "docs/")
        page = html.escape(row["page"], quote=True)
        cells.append(
            f'<td align="center" width="33%"><a href="{page}">'
            f'<img src="{path}" alt="{title} — original arcade gameplay screenshot" width="220"></a>'
            f'<br><b>{title}</b><br><a href="{page}">MAME set: {html.escape(row["setname"].lower())}</a></td>'
        )
    collapsible = len(cells) > 12
    lines = [MARKER_START, "## Game-by-game arcade screenshots", ""]
    if collapsible:
        lines += [f"<details><summary>View all {len(cells)} game/set screenshots</summary>", ""]
    lines += ["One original-arcade screenshot for **each checked-in MRA set** in this core. Regional, "
              "revision and bootleg MRA variants remain separate. Additional custom-builder entries have "
              "one representative screenshot for the game. These are historical MAME images, "
              "**not BAZSET Pocket captures**. Each image links to the matching MAME machine record.",
              "", "<table>"]
    for i in range(0, len(cells), 3):
        lines.append("<tr>" + "".join(cells[i:i+3]) + "</tr>")
    lines += ["</table>"]
    if collapsible:
        lines += ["", "</details>"]
    lines += ["", "*Screenshot source: [Spludlow Data Web — MAME machine database](https://data.spludlow.co.uk/). "
              "Image attribution and exact set-name mapping are recorded in "
              "[SCREENSHOT_SOURCE_AUDIT.tsv](../docs/SCREENSHOT_SOURCE_AUDIT.tsv).*", "", MARKER_END]
    return "\n".join(lines)

def insert_gallery(readme, gallery):
    if MARKER_START in readme and MARKER_END in readme:
        before, rest = readme.split(MARKER_START, 1)
        _, after = rest.split(MARKER_END, 1)
        readme = before.rstrip() + "\n\n" + after.lstrip()
    headings = list(re.finditer(r"(?m)^##\s+.*$", readme))
    welcome = next((h for h in headings if re.search(r"welcome", h.group(0), re.I)), None)
    if welcome:
        following = next((h for h in headings if h.start() > welcome.start()), None)
        target = following.start() if following else len(readme)
    else:
        target_heading = next((h for h in headings if re.search(
            r"did you know|playing tips|arcade gallery|play controls|pocket controls|pocket setup|installation|follow bazset",
            h.group(0), re.I)), None)
        target = target_heading.start() if target_heading else len(readme)
    return readme[:target].rstrip() + "\n\n" + gallery + "\n\n" + readme[target:].lstrip()

def main():
    items = collect()
    results = []
    with ThreadPoolExecutor(max_workers=12) as pool:
        futures = [pool.submit(fetch, item) for item in items]
        for future in as_completed(futures):
            results.append(future.result())
    results.sort(key=lambda x: (x["core"], x["title"].casefold(), x["setname"].casefold()))
    audit = DOCS / "SCREENSHOT_SOURCE_AUDIT.tsv"
    with audit.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=["core","title","setname","status","path","source","page","width","height","bytes","sha256"], delimiter="\t")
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
        text = readme.read_text(encoding="utf-8")
        text = insert_gallery(text, make_gallery(rows))
        readme.write_text(text, encoding="utf-8", newline="\n")
        updated.append(core)
    errors = [row for row in results if row["status"] != "OK"]
    print(f"Game/ROM sets: {len(items)} | verified screenshots: {len(results)-len(errors)} | errors: {len(errors)}")
    print(f"README galleries updated: {len(updated)} | source audit: {audit}")
    for row in errors:
        print("ERROR", row["core"], row["title"], row["setname"], row["status"])

if __name__ == "__main__":
    main()
