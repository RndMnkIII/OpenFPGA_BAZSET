#!/usr/bin/env python3
"""Document the exact Analogue Pocket button mappings shipped in each core ZIP."""
from pathlib import Path
import csv, html, json, zipfile

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
START = "<!-- BAZSET_POCKET_INPUT_START -->"
END = "<!-- BAZSET_POCKET_INPUT_END -->"
METADATA_END = "<!-- BAZSET_MAME_METADATA_END -->"
KEYS = {
    "pad_btn_a": "A", "pad_btn_b": "B", "pad_btn_x": "X", "pad_btn_y": "Y",
    "pad_btn_start": "Start", "pad_btn_select": "Select",
    "pad_trig_l": "L", "pad_trig_r": "R",
    "pad_dpad_up": "D-pad Up", "pad_dpad_down": "D-pad Down",
    "pad_dpad_left": "D-pad Left", "pad_dpad_right": "D-pad Right",
}

def pocket_label(key):
    return KEYS.get(key, key)

def load_core(core):
    zips = sorted(core.glob("*_Pocket.zip"))
    if len(zips) != 1:
        raise ValueError(f"expected one Pocket ZIP, found {len(zips)}")
    with zipfile.ZipFile(zips[0]) as archive:
        paths = [p for p in archive.namelist()
                 if p.lower().startswith("cores/") and p.lower().endswith("/input.json")]
        if len(paths) != 1:
            raise ValueError(f"expected one packaged input.json, found {len(paths)}")
        payload = json.loads(archive.read(paths[0]).decode("utf-8-sig"))
    inp = payload.get("input", {})
    controllers = inp.get("controllers", []) if isinstance(inp, dict) else []
    return zips[0].name, paths[0], controllers

def make_block(zipname, input_path, controllers):
    rows = []
    all_keys = []
    for player, controller in enumerate(controllers, 1):
        for mapping in controller.get("mappings", []):
            key = mapping.get("key")
            name = mapping.get("name")
            if key and name:
                if key not in all_keys:
                    all_keys.append(key)
                rows.append((player, key, name))
    lines = [START, "## Analogue Pocket button mappings", ""]
    if not rows:
        lines += ["The shipped input.json declares no custom button mappings for this core. "
                  "No Pocket button actions are inferred here.", ""]
    else:
        players = max(player for player, _, _ in rows)
        lines += ["This table is transcribed from the input.json inside the shipped "
                  f"[{html.escape(zipname)}]({html.escape(zipname)}). It documents the core's "
                  "explicit Pocket button mappings; it does not infer D-pad or analog behavior.", "",
                  "| Pocket input | " + " | ".join(f"Controller {i}" for i in range(1, players+1)) + " |",
                  "|---|" + "|".join("---" for _ in range(players)) + "|"]
        for key in all_keys:
            actions = []
            for player in range(1, players+1):
                values = [name for p, k, name in rows if p == player and k == key]
                actions.append(html.escape(" / ".join(values) if values else "—"))
            lines.append("| " + html.escape(pocket_label(key)) + " | " + " | ".join(actions) + " |")
        lines.append("")
    lines += [f"*Packaged definition: {html.escape(input_path)}. Original arcade controls are documented separately in the MAME reference table above.*",
              "", END]
    return "\n".join(lines)

def insert(readme, block):
    if START in readme and END in readme:
        before, rest = readme.split(START, 1)
        _, after = rest.split(END, 1)
        readme = before.rstrip() + "\n\n" + after.lstrip()
    if METADATA_END in readme:
        pos = readme.index(METADATA_END) + len(METADATA_END)
        return readme[:pos] + "\n\n" + block + "\n\n" + readme[pos:].lstrip()
    return readme.rstrip() + "\n\n" + block + "\n"

def main():
    audit = []
    updated = []
    for core in sorted(p for p in ROOT.iterdir() if p.is_dir() and p.name not in {".git","docs","tools","Pocket_Manager_Public"}):
        readme = core / "README.md"
        if not readme.exists():
            continue
        try:
            zipname, input_path, controllers = load_core(core)
        except Exception as exc:
            print("ERROR", core.name, exc)
            continue
        for player, controller in enumerate(controllers, 1):
            for mapping in controller.get("mappings", []):
                audit.append({
                    "core": core.name, "zip": zipname, "input_path": input_path,
                    "controller": player, "pocket_input": pocket_label(mapping.get("key", "")),
                    "key": mapping.get("key", ""), "core_action": mapping.get("name", "")
                })
        block = make_block(zipname, input_path, controllers)
        readme.write_text(insert(readme.read_text(encoding="utf-8"), block),
                          encoding="utf-8", newline="\n")
        updated.append(core.name)
    out = DOCS / "POCKET_INPUT_MAPPING_AUDIT.tsv"
    fields = ["core","zip","input_path","controller","pocket_input","key","core_action"]
    with out.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fields, delimiter="\t")
        writer.writeheader()
        writer.writerows(audit)
    print(f"README control tables updated: {len(updated)} | explicit mappings: {len(audit)}")
    print(f"Audit: {out}")

if __name__ == "__main__":
    main()
