"""Synchronize website core summaries and ROM tables from the public release catalogue.

Run after the release README, compatibility dashboard and public Manager catalogue
agree. No binaries or game files are read or modified. Existing historical
descriptions, control guides, artwork and qualification notes are preserved.
"""
import argparse
import html
import json
import re
from pathlib import Path, PurePosixPath
from urllib.parse import urlencode, quote

ROOT = Path(__file__).resolve().parents[1]
SITE = ROOT / "docs/index.html"
REPO = "https://github.com/bazset/OpenFPGA_BAZSET"
GUIDE = REPO + "/blob/main/docs/ROM_BUILDER_GUIDE.md"
COMPAT = REPO + "/blob/main/docs/COMPATIBILITY.md"
CARD = re.compile(r'<article class="game-card"[^>]*>.*?</article>', re.S)
QUICK = re.compile(r'<section class="playbook release-quick"[^>]*>.*?</section>', re.S)
ROM_SECTION = re.compile(r'<section class="release-roms"[^>]*>.*?</section>', re.S)
ESC = html.escape
def plain(s):
    return html.unescape(re.sub(r"<[^>]+>", "", s)).strip()
def link(url, name, cls=""):
    return f'<a{f" class={chr(34)}{cls}{chr(34)}" if cls else ""} href="{ESC(url)}">{ESC(name)}</a>'
def report_link(game, scope):
    """Link to a user-submitted report; exact game name is a custom text field."""
    url=REPO+"/issues/new?"+urlencode(
        {"template":"core_bug.yml","title":"[Bug] "+game+": ","core":game},
        quote_via=quote)
    return (f'<a class="button quiet report-bug" data-bug-report="{scope}" href="{ESC(url)}" '
            f'target="_blank" rel="noopener noreferrer" '
            f'aria-label="{ESC("Report a bug for "+game+" (opens in a new tab)")}">Report a bug</a>')
def root_cards():
    out = {}
    for cell in re.findall(r'<td\b[^>]*>.*?</td>', (ROOT/"README.md").read_text(encoding="utf-8"), re.S):
        title = re.search(r'<h3><a href="([^"]+)/">(.*?)</a></h3>', cell, re.S)
        if not title:
            continue
        genre = re.search(r'<em>(.*?)</em>', cell, re.S)
        studio = re.search(r'<strong>(.*?)</strong>', cell, re.S)
        ctrl = re.search(r'<a href="([^"]+)">(?:Controls|Control notes)</a>', cell)
        out[title[1].casefold()] = dict(directory=title[1], title=plain(title[2]),
            studio=plain(studio[1]) if studio else "",
            genre=plain(genre[1]).split(" · ")[0] if genre else "",
            controls=REPO+"/blob/main/"+ctrl[1].replace("/#", "/README.md#") if ctrl else None)
    return out
def dashboard():
    data = {}
    for row in (ROOT/"docs/COMPATIBILITY.md").read_text(encoding="utf-8").splitlines():
        m = re.match(r'\| \[[^]]+\]\(\.\./([^/]+)/\) \|', row)
        if not m:
            continue
        cols = [s.strip() for s in row.split("|")[1:-1]]
        item = data.setdefault(m[1].casefold(), {})
        if len(cols)==6:
            item.update(status=cols[1].removeprefix("🟢 ").removeprefix("🟠 "),
                        build=cols[2], orientation=cols[3], qualification=cols[4],
                        download=(re.search(r'\((https://[^)]+)\)',cols[5]) or [None,None])[1])
        elif len(cols)==4:
            item.update(rom_input=cols[1], builder=cols[3])
    return data
def rom_rows(package):
    rows = []
    for game in package["games"]:
        name = game["title"]
        archives = game.get("archives", [])
        if package["id"] == "sega_system_1_2":
            # This native batch adapter takes a directory and records the archive
            # ID in the original title rather than the archives array. The two
            # additions are named explicitly in the published website catalogue.
            arc = re.search(r'\[([a-z0-9_]+)\]$', name)
            regional = {"Ninja Princess (Japan)": "nprinceso.zip",
                        "Seishun Scandal (Japan)": "sscandal.zip"}
            if not archives:
                archives = [arc[1]+".zip"] if arc else [regional[name]] if name in regional else []
            name = PurePosixPath(game.get("canonical_output",game["output"])).stem
        rows.append((name, archives))
    return sorted(rows, key=lambda row:row[0].casefold())
def sync(site, root, compat, manifests):
    def card(m):
        s=m.group()
        ident=re.search(r'\bid="([^"]+)"',s)[1].casefold()
        status=re.search(r'\bdata-status="([^"]+)"',s)[1]
        g=root[ident]
        game_title=plain(re.search(r"<h3>(.*?)</h3>",s,re.S)[1])
        d=compat[ident]
        pkg=manifests.get(ident)
        released=status=="Released"
        if released and not pkg:
            raise ValueError(f"{ident}: released package missing in public catalogue")
        if released != (d["status"]=="Released"):
            raise ValueError(f"{ident}: inconsistent release status")
        if bool(pkg)!=bool(d["download"]):
            raise ValueError(f"{ident}: public manifest and download availability differ")
        guide=REPO+"/blob/main/"+g["directory"]+"/README.md"
        artwork=re.search(r'<div class="marquee[^"]*">.*?<img\b[^>]*src="([^"]+)"',s,re.S)[1]
        # Preserve the former quick panel's exact embedded builder path or link.
        old_quick=QUICK.search(s)
        old_links=re.findall(r'<a\b[^>]*href="([^"]+)"[^>]*>(.*?)</a>',s,re.S)
        builder_link=next((url for url,label in old_links if url.lower().endswith(".exe") and "builder" in plain(label).lower()),None)
        builder_code=next((plain(x) for x in re.findall(r'<code>(.*?)</code>',old_quick[0] if old_quick else "",re.S) if plain(x).lower().endswith(".exe")),None)
        permissions=next((url for url,label in old_links if plain(label)=="Permission request"),None)
        external_project=next((url for url,label in old_links if plain(label) in ("Project page","Project guide") and "/OpenFPGA_BAZSET/" not in url),None)
        # Normalize the main cards; exact second span is required by catalogue sorter.
        s=re.sub(r'(<div class="studio"><p class="eyebrow">).*?(</p>)',lambda x:x[1]+ESC(g["studio"])+x[2],s,count=1,flags=re.S)
        s=re.sub(r'<p class="card-genre">.*?</p>','',s,count=1,flags=re.S)
        s=re.sub(r'(<h3>.*?</h3>)',lambda x:x[1]+f'<p class="card-genre">{ESC(g["genre"])}</p>',s,count=1,flags=re.S)
        count=len(pkg["games"]) if pkg else 0
        if released:
            count_label=f"{count} selectable {'set' if count==1 else 'sets'}"
        elif pkg:
            count_label=f"{count} {'historical' if ident=='cps3' else 'experimental'} preview sets"
        else:
            count_label={"kyugo_arcade_collection":"6 planned games","qix":"1 planned game","seta_68k":"27 candidate profiles"}.get(ident,"No public package")
        meta=f'<div class="meta"><span>{ESC(count_label+" · "+d["orientation"])}</span><span>{ESC(d["build"])}</span></div>'
        s=re.sub(r'<div class="meta">.*?</div>',lambda _:meta,s,count=1,flags=re.S)
        action_label="Download core" if released else "Historical preview" if ident=="cps3" else "Experimental preview" if pkg else "Project guide"
        action_url=d["download"] or external_project or guide
        action_class="button primary" if released else "button secondary"
        s=re.sub(r'(<div class="card-actions">).*?(<details>)',lambda x:x[1]+link(action_url,action_label,action_class)+report_link(game_title,"card")+x[2],s,count=1,flags=re.S)
        s=re.sub(r'<summary>.*?</summary>',"<summary>Game info</summary>",s,count=1,flags=re.S)
        s=QUICK.sub("",s,count=1)
        s=ROM_SECTION.sub("",s,count=1)
        # Consistent summary without implying that catalogue conversion equals a playtest.
        fields=[("Status",d["status"]),("Package version",pkg["version"] if pkg else "Not released"),
                ("Build",d["build"]),("Original display",d["orientation"]),
                ("ROM catalogue",count_label),("Arcade publisher / year",g["studio"]),
                ("Genre",g["genre"])]
        builder_text=("Windows GUI included in the core ZIP" if released else
                      "Historical package-specific builder" if ident=="cps3" else
                      "Preview builder included" if pkg else "No public ROM Builder")
        if ident=="gorf" and released:
            builder_text="Windows GUI included; Python fallback"
        fields.append(("ROM Builder",builder_text))
        facts="".join(f"<div><dt>{ESC(k)}</dt><dd>{ESC(v)}"+(f": <code>{ESC(builder_code)}</code>" if k=="ROM Builder" and builder_code else "")+"</dd></div>" for k,v in fields)
        facts+=f'<div class="wide"><dt>Qualification and limitations</dt><dd>{ESC(d["qualification"])}</dd></div>'
        buttons=link(action_url,action_label,action_class)+" "
        if builder_link and pkg:
            buttons+=link(builder_link,"ROM Builder","button quiet")+" "
        if action_url!=guide:
            buttons+=link(guide,"Full game guide","button quiet")+" "
        if permissions:
            buttons+=link(permissions,"Permission request","button quiet")+" "
        buttons+=report_link(game_title,"dossier")+" "
        references=[link(COMPAT,"Compatibility"),link(artwork,"Full colour artwork")]
        if pkg:
            references.insert(0,link(GUIDE,"Installation tutorial"))
        if g["controls"]:
            references.append(link(g["controls"],"Controls" if released else "Control notes"))
        if pkg:
            availability="Use your own legally sourced arcade archives. No game ROMs are included."
            if not released:
                availability="Experimental package only; not a finished release. "+availability
        else:
            availability="No installable public release or public ROM Builder is available."
        quick=('<section class="playbook release-quick" data-core-info="v1"><h4>Core information</h4>'
               f'<dl class="release-facts">{facts}</dl><div class="detail-actions">{buttons.strip()}</div>'
               f'<p class="fine detail-links">{" · ".join(references)}</p>'
               f'<p class="fine availability">{ESC(availability)}</p></section>')
        if pkg:
            entries=rom_rows(pkg)
            heading="Selectable ROM sets" if released else "ROM sets in this preview"
            tr=[]
            for name,archives in entries:
                archive=" + ".join(f"<code>{ESC(x)}</code>" for x in archives) if archives else "See the matching builder guide"
                tr.append(f"<tr><td>{ESC(name)}</td><td>{archive}</td></tr>")
            note="Parent archives may also be required for split sets. ROM conversion availability does not establish individual gameplay qualification."
            if ident=="sega_system_1_2":
                note="Batch builder resolves required archives and parents from your local folder. Includes experimental special-control profiles; individual gameplay is not fully qualified."
            roms=(f'<section class="release-roms" data-core-roms="v1" data-set-count="{count}">'
                  f'<h4>{heading} <span>({count})</span></h4><p class="fine">{ESC(note)}</p>'
                  '<div class="rom-table-wrap"><table class="rom-table"><thead><tr><th scope="col">Game / variant</th>'
                  '<th scope="col">Local MAME archive(s)</th></tr></thead><tbody>'
                  +"".join(tr)+"</tbody></table></div></section>")
        else:
            roms=""
        # Existing detail material remains as game-specific background.
        # The regenerated ROM table above is the current package authority.
        s=s.replace('<div class="dossier">','<div class="dossier">'+quick+roms,1)
        return s
    return CARD.sub(card,site)
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--check",action="store_true")
    args=p.parse_args()
    site=SITE.read_text(encoding="utf-8")
    package=json.loads((ROOT/"Pocket_Manager_Public/catalogue.json").read_text(encoding="utf-8"))
    manifests={c["id"]:c for c in package["cores"]+package.get("previews",[])}
    r=root_cards()
    d=dashboard()
    expected=set(r)
    actual={re.search(r'\bid="([^"]+)"',m[0])[1].casefold() for m in CARD.finditer(site)}
    if actual!=expected or actual!=set(d):
        raise SystemExit("Website, README and compatibility projects disagree.")
    updated=sync(site,r,d,manifests)
    # Total is explicitly the regular released catalogue, excluding previews.
    total=sum(len(c["games"]) for c in package["cores"])
    updated=re.sub(r'<p>Explore (?:the original arcade history, controls and downloads\.|[\d,]+ selectable ROM sets across \d+ released cores, with original arcade history, controls and downloads\.)</p>',
        f'<p>Explore {total:,} selectable ROM sets across {len(package["cores"])} released cores, with original arcade history, controls and downloads.</p>',updated,count=1)
    if args.check:
        if updated!=site:
            raise SystemExit("Website core information is out of date. Run python tools/sync_website_core_info.py")
    else:
        SITE.write_text(updated,encoding="utf-8",newline="\n")
    print(f"Website: {len(actual)} projects; {len(package['cores'])} releases, {total} released ROM sets; {len(package.get('previews',[]))} installable previews.")
if __name__=="__main__":
    main()
