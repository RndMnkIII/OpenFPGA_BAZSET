from pathlib import Path
import re
ROOT=Path(__file__).resolve().parents[1]
for path in sorted(ROOT.glob("*/README.md")):
    if path.parent.name == "Pocket_Manager_Public":
        continue
    text=path.read_text(encoding="utf-8")
    if re.search(r"(?im)^##\s+At a glance\s*$", text):
        continue
    patterns=[
      ("guide-history", r"(?im)^##\s+.*(?:did you know|trivia|history)"),
      ("guide-tips", r"(?im)^##\s+.*(?:playing tips|play tips)"),
      ("guide-board", r"(?im)^##\s+.*(?:hardware|arcade board)"),
      ("guide-buttons", r"(?im)^##\s+.*(?:pocket controls|play controls|controls)"),
      ("guide-install", r"(?im)^##\s+.*(?:installation|pocket setup|getting started|rom builder)"),
      ("guide-source", r"(?im)^##\s+.*(?:credits|developer information|release and development|source)")
    ]
    links=[]
    for anchor, pattern in patterns:
        m=re.search(pattern,text)
        if not m:
            continue
        if not re.search(rf'<a\s+(?:name|id)="{re.escape(anchor)}"',text):
            text=text[:m.start()]+f'<a name="{anchor}"></a>\n\n'+text[m.start():]
        label={"guide-history":"Trivia","guide-tips":"Tips","guide-board":"Hardware","guide-buttons":"Controls","guide-install":"Setup","guide-source":"Credits"}[anchor]
        links.append(f"[{label}](#{anchor})")
    links += ["[Website](https://bazset.github.io/OpenFPGA_BAZSET/)","[Compatibility](../docs/COMPATIBILITY.md)"]
    block="## At a glance\n\n"+" · ".join(links)+"\n"
    first=re.search(r"(?m)^##\s+",text)
    if first:
        text=text[:first.start()]+block+"\n"+text[first.start():]
    else:
        text=text.rstrip()+"\n\n"+block
    path.write_text(text,encoding="utf-8",newline="\n")
    print(path.parent.name, "added At a glance:", ", ".join(links))
