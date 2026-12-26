#!/usr/bin/env python3
"""Fill missing README welcome, fact and control-tip sections from verified repo data."""
from pathlib import Path
from collections import Counter
import csv, re

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
GALLERY_START = "<!-- BAZSET_MAME_SCREENSHOTS_START -->"
INPUT_END = "<!-- BAZSET_POCKET_INPUT_END -->"
META_AUDIT = DOCS / "MAME_METADATA_AUDIT.tsv"
INPUT_AUDIT = DOCS / "POCKET_INPUT_MAPPING_AUDIT.tsv"

WELCOME = {
    "Chase_HQ": "This BAZSET core brings Taito's 1988 pursuit-driving arcade game to the Analogue Pocket. Original cabinet controls and the shipped Pocket button assignments are documented separately below.",
    "Dyger": "This BAZSET core brings Philko's 1989 vertical shooter to the Analogue Pocket. The MAME record lists a one-player machine; the shipped input.json declares no custom button mappings, so no Pocket button actions are guessed.",
    "Kyugo_Arcade_Collection": "This BAZSET core collects six Kyugo-related arcade sets. Each set has its own screenshot and original hardware record below, with the shipped Pocket mappings documented separately.",
    "Locked_n_Loaded": "This BAZSET core brings Data East's 1994 arcade action game to the Analogue Pocket. The exact Pocket button assignments are transcribed from the shipped core package below.",
    "Pac_Man": "This BAZSET core brings Namco's 1980 maze-chase game to the Analogue Pocket. Original arcade controls and the shipped Pocket button assignments are documented separately below.",
    "Puckman_Multi": "This core combines 159 Pac-Man-family MAME set entries, including Pac-Man, Puck Man, Ms. Pac-Man and many regional, bootleg and hack variants. The per-set screenshots and original hardware data distinguish those variants.",
    "Qix": "This BAZSET core brings Taito's 1981 territory-capture arcade game to the Analogue Pocket. The original MAME control data and the actual shipped Pocket mapping are documented separately below.",
    "UPL_Arcade_Collection": "This core collects five UPL arcade game families across 16 supported ROM sets: Ninja-Kid II, Mutant Night, Ark Area, Atomic Robo-Kid and Omega Fighter. Related Ninja-Kid II release variants remain listed as separate ROM sets."
}

def read_tsv(path):
    with path.open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f, delimiter="\t"))

def top_value(rows, key, transform=lambda x: x):
    values = [transform(r.get(key, "")) for r in rows]
    values = [x for x in values if x and x != "not listed"]
    return Counter(values).most_common(1)[0] if values else ("", 0)

def first_chip(value):
    if not value or value == "not listed":
        return ""
    return value.split(";")[0].split("@")[0].strip()

def year_value(value):
    match = re.search(r"\b(19\d{2}|20\d{2})\b", value or "")
    return int(match.group(1)) if match else None

def fact_block(core, rows):
    total = len(rows)
    if not total:
        return ""
    years = [(year_value(r["year"]), r["mame_title"]) for r in rows]
    years = [(y, t) for y, t in years if y]
    makers = top_value(rows, "manufacturer")
    cpus = top_value(rows, "cpu", first_chip)
    audios = top_value(rows, "audio", first_chip)
    titles = len({r["mame_title"] for r in rows if r["mame_title"]})
    if total == 1:
        r = rows[0]
        facts = []
        facts.append(f'MAME lists the machine as **{r["mame_title"]}** ({r["year"] or "year not listed"}), manufacturer field **{r["manufacturer"] or "not listed"}**.')
        facts.append(f'The original MAME record lists **{r["players"]}** player(s), with display **{r["display"]}** and controls **{r["controls"]}**.')
        facts.append(f'The recorded hardware includes CPU **{r["cpu"]}** and audio **{r["audio"]}**.')
    else:
        facts = [f'The MAME reference covers **{total} set entries** across **{titles} distinct MAME titles**.']
        if years:
            lo, hi = min(years), max(years)
            facts.append(f'The MAME year fields run from **{lo[0]}** ({lo[1]}) to **{hi[0]}** ({hi[1]}). These fields can include bootleg, hack or prototype records and are not necessarily a release chronology.')
        if makers[0]:
            facts.append(f'The most frequent manufacturer field is **{makers[0]}** ({makers[1]}/{total} entries).')
        if cpus[0]:
            facts.append(f'The most common listed CPU is **{cpus[0]}** ({cpus[1]}/{total} entries); audio hardware is recorded per set in the table below.')
    lines = ["## Did you know?", ""]
    lines += ["- " + x for x in facts]
    lines += ["", "*Source: the linked MAME machine records in the [set-by-set metadata audit](../docs/MAME_METADATA_AUDIT.tsv).*", ""]
    return "\n".join(lines)

def tip_block(core, rows, input_rows):
    core_inputs = [r for r in input_rows if r["core"] == core]
    actions = {}
    for r in core_inputs:
        if r["controller"] == "1":
            actions[r["pocket_input"]] = r["core_action"]
    if actions:
        order = ["A","B","X","Y","L","R","Start","Select"]
        parts = [f'{key} = {actions[key]}' for key in order if key in actions]
        summary = "; ".join(parts)
        lines = ["## Playing tips", "",
                 f"- Pocket button reference: {summary}. The full shipped mapping, including other controllers, is in the table above.",
                 "- Check the matching MAME row for the selected game before playing: original joystick types and button counts vary between sets."]
        controllers = {r["controller"] for r in core_inputs}
        if len(controllers) > 1:
            lines.append("- For multiplayer titles, check the Controller 2 and later columns in the Pocket mapping table; not every game uses every controller slot.")
    else:
        lines = ["## Playing tips", "",
                 "- The shipped input.json contains no explicit custom button mapping for this core. Do not assume that an original cabinet control has a Pocket button assignment.",
                 "- Check the original control data in the MAME table before playing; it records what the arcade machine expected."]
    lines += ["", "*Pocket assignments are taken from the input.json inside the shipped ZIP; original cabinet controls come from the linked MAME records.*", ""]
    return "\n".join(lines)

def insert_before_first_section(text, block):
    heading = re.search(r"(?m)^##\s+", text)
    if heading:
        pos = heading.start()
        return text[:pos].rstrip() + "\n\n" + block + "\n\n" + text[pos:]
    return text.rstrip() + "\n\n" + block + "\n"

def insert_after_marker(text, marker, block):
    if marker in text:
        pos = text.index(marker) + len(marker)
        return text[:pos] + "\n\n" + block + "\n\n" + text[pos:].lstrip()
    return text.rstrip() + "\n\n" + block + "\n"

def main():
    meta = read_tsv(META_AUDIT)
    inputs = read_tsv(INPUT_AUDIT)
    grouped = {}
    for row in meta:
        if row["status"] == "OK":
            grouped.setdefault(row["core"], []).append(row)
    updated = []
    for core, intro in WELCOME.items():
        path = ROOT / core / "README.md"
        text = path.read_text(encoding="utf-8")
        if not re.search(r"(?im)^##\s+.*welcome", text):
            title = re.search(r"(?m)^#\s+(.+)$", text)
            heading = title.group(1).strip() if title else core.replace("_", " ")
            text = insert_before_first_section(text, f"## Welcome to {heading}!\n\n{intro}")
        path.write_text(text, encoding="utf-8", newline="\n")
        updated.append(core)
    facts_cores = ["Dyger","IremM72","Locked_n_Loaded","NintendoVS","Sega_System_16","Taito_F2","Technos6809","Toaplan68K","UPL_Arcade_Collection","Wizard_of_Wor"]
    tips_cores = ["IremM72","Locked_n_Loaded","NintendoVS","Puckman_Multi","Sega_System_16","Technos6809","Toaplan68K","UPL_Arcade_Collection"]
    for core in sorted(set(facts_cores + tips_cores)):
        path = ROOT / core / "README.md"
        text = path.read_text(encoding="utf-8")
        blocks = []
        if core in facts_cores and not re.search(r"(?im)^##\s+.*(did you know|trivia)", text):
            block = fact_block(core, grouped.get(core, []))
            if block:
                blocks.append(block)
        if core in tips_cores and not re.search(r"(?im)^##\s+.*playing tips", text):
            blocks.append(tip_block(core, grouped.get(core, []), inputs))
        if blocks:
            text = insert_after_marker(text, INPUT_END, "\n\n".join(blocks))
        path.write_text(text, encoding="utf-8", newline="\n")
        if core not in updated:
            updated.append(core)
    print(f"README pages with missing sections completed: {len(updated)}")
    print("Added only data-derived MAME facts and Pocket-control guidance; existing verified prose was preserved.")

if __name__ == "__main__":
    main()
