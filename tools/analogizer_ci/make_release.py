#!/usr/bin/env python3
"""Draft a release from the Analogizer builds that are already published, without compiling anything.

Takes the ZIPs of the cores that have the full Analogizer layer (enabled in cores.json and not 'lean') from the
rolling pre-release, checks each one against its .build.json, and creates a DRAFT release with them. Optionally
removes the diagnostic 'bisect' ZIPs from the diagnostics pre-release.

  make_release.py --repo OWNER/REPO --tag analogizer-2026-12-20 [--target SHA_OR_BRANCH] [--dry-run] [--keep-bisect]

Needs the GitHub CLI with a token that can write releases (the workflow's GITHUB_TOKEN). Nothing is published:
the draft is reviewed and published by hand on GitHub. Any failed check stops the run before anything is created.
"""
import argparse, collections, datetime, hashlib, json, os, pathlib, re, subprocess, sys, tempfile, zipfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
DIAG_BODY = ("Diagnostic builds, not releases: the author's unmodified sources compiled with the same Quartus and settings "
             "as the Analogizer builds, with no Analogizer layer. Each installs as its own core (RndMnkIII, name ending in "
             "_BaselineTest). They exist to tell whether a problem comes from the rebuild or from the Analogizer layer.")


def gh(*args, binary=False, check=True):
    r = subprocess.run(["gh", *args], capture_output=True, check=False)
    if check and r.returncode:
        sys.exit("gh %s failed: %s" % (" ".join(args[:3]), r.stderr.decode(errors="replace").strip()))
    return r.stdout if binary else r.stdout.decode()


def release_assets(repo, tag):
    return {a["name"]: a["id"] for a in json.loads(gh("api", f"repos/{repo}/releases/tags/{tag}"))["assets"]}


def full_cores():
    cfg = json.loads((ROOT / ".github/analogizer/cores.json").read_text())
    out = []
    for c in cfg["cores"]:
        if c.get("enabled", True) is False:
            continue
        if (c.get("integration") or {}).get("lean"):
            continue
        out.append(c["id"])
    return out


def check_zip(core, zpath, build):
    errs = []
    if hashlib.sha256(zpath.read_bytes()).hexdigest() != build["zip_sha256"]:
        errs.append("ZIP sha256 differs from .build.json")
    if build.get("hardware_tested"):
        errs.append("unexpected hardware_tested flag")
    zf = zipfile.ZipFile(zpath)
    names = zf.namelist()
    cj = [n for n in names if re.fullmatch(r"Cores/[^/]+/core\.json", n)]
    if len(cj) != 1:
        return errs + ["no single core.json"]
    meta = json.loads(zf.read(cj[0]))["core"]["metadata"]
    if meta.get("author") != "RndMnkIII" or not meta.get("shortname", "").endswith("_Analogizer"):
        errs.append("author/shortname not RndMnkIII/_Analogizer")
    if "analogizer" not in meta.get("platform_ids", []):
        errs.append("no analogizer platform id")
    slots = json.loads(zf.read(cj[0].replace("core.json", "data.json")))["data"]["data_slots"]
    if not any(s.get("id") == 10 for s in slots):
        errs.append("no data slot 10 (analogizer.bin)")
    if any(re.search(r"\.(rom|mra\.rom)$", n, re.I) or re.search(r"/roms?/[^/]+\.(zip|7z|bin)$", n, re.I) for n in names):
        errs.append("game data inside the ZIP")
    if build.get("worst_slack_ns") is not None:
        s = build["worst_slack_ns"]
        if min(float(v) for v in (s.values() if isinstance(s, dict) else [s])) <= 0:
            errs.append("timing slack not above 0")
    return errs


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--repo", required=True)
    ap.add_argument("--tag", required=True)
    ap.add_argument("--source-tag", default="analogizer-latest")
    ap.add_argument("--diag-tag", default="analogizer-diagnostics")
    ap.add_argument("--target", default="", help="what the release tag will point to; the tip of the branch the "
                    "workflow runs from (GitHub refuses a token that targets an older commit with a 403)")
    ap.add_argument("--keep-bisect", action="store_true", help="do not remove the diagnostic bisect ZIPs")
    ap.add_argument("--dry-run", action="store_true", help="download and check, but create and delete nothing")
    ap.add_argument("--workdir", default="")
    a = ap.parse_args()

    # tags/<tag> does not find drafts, so list every release (drafts included) and compare tag names
    existing = json.loads(gh("api", "--paginate", "--slurp", f"repos/{a.repo}/releases?per_page=100"))
    if any(r["tag_name"] == a.tag for page in existing for r in page):
        sys.exit(f"a release (possibly a draft) with tag {a.tag} already exists; choose another tag or delete it first")

    work = pathlib.Path(a.workdir or tempfile.mkdtemp(prefix="release-"))
    work.mkdir(parents=True, exist_ok=True)
    assets = release_assets(a.repo, a.source_tag)
    files, builds, problems = [], {}, []
    for cid in full_cores():
        zn, bn = f"{cid}-analogizer.zip", f"{cid}-analogizer.build.json"
        if zn not in assets or bn not in assets:
            print(f"::warning::{cid}: not in {a.source_tag}, left out")
            continue
        for n in (zn, bn):
            (work / n).write_bytes(gh("api", "-H", "Accept: application/octet-stream",
                                      f"repos/{a.repo}/releases/assets/{assets[n]}", binary=True))
        b = json.loads((work / bn).read_text())
        errs = check_zip(cid, work / zn, b)
        problems += [f"{cid}: {e}" for e in errs]
        builds[cid] = b
        files += [work / zn, work / bn]
    if problems:
        sys.exit("checks failed, nothing was created:\n  " + "\n  ".join(problems))
    if not builds:
        sys.exit("no core to release")

    sums = work / "SHA256SUMS.txt"
    sums.write_text("".join("%s  %s\n" % (hashlib.sha256(f.read_bytes()).hexdigest(), f.name) for f in sorted(files)))
    files.append(sums)

    commits = collections.Counter(b["source_commit"] for b in builds.values())
    main_commit = commits.most_common(1)[0][0]
    odd = [f"{b['core']} (commit {b['source_commit'][:7]}, built on {b['date_release']})"
           for b in builds.values() if b["source_commit"] != main_commit]
    commit_text = f"All were built from commit {main_commit[:7]}" + (f", except {', '.join(odd)}." if odd else ".")
    names = sorted(b["core"] for b in builds.values())
    body = (ROOT / ".github/analogizer/release-notes.md").read_text()
    body = (body.replace("{{DATE}}", datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d"))
                .replace("{{COUNT}}", str(len(builds))).replace("{{CORES}}", ", ".join(names) + ".")
                .replace("{{COMMITS}}", commit_text))
    notes = work / "RELEASE_NOTES.md"
    notes.write_text(body)

    print(f"{len(builds)} cores verified: {', '.join(names)}")
    print(f"target commit {main_commit[:7]}; {len(files)} files; notes in {notes}")
    bisect = [n for n in release_assets(a.repo, a.diag_tag) if "-bisect" in n] if not a.keep_bisect else []
    print("diagnostic ZIPs to remove:", bisect or "none")
    if a.dry_run:
        print("dry run: nothing created or deleted")
        return

    title = f"BAZSET cores with Analogizer support, {datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d}"
    target = a.target or main_commit
    failed = False

    # The diagnostic bisect ZIPs go first and on their own: removing them was asked for whatever happens to the draft
    if bisect:
        try:
            ids = release_assets(a.repo, a.diag_tag)
            for n in bisect:
                gh("api", "-X", "DELETE", f"repos/{a.repo}/releases/assets/{ids[n]}")
                print("removed", n, flush=True)
            rid = json.loads(gh("api", f"repos/{a.repo}/releases/tags/{a.diag_tag}"))["id"]
            gh("api", "-X", "PATCH", f"repos/{a.repo}/releases/{rid}", "-f", f"body={DIAG_BODY}")
        except SystemExit as e:
            failed = True
            print(f"::error::could not remove the diagnostic ZIPs: {e}", flush=True)

    # Draft release: created through the API so a refusal shows the response headers (which name the permission
    # GitHub wanted), then the files are attached one by one.
    r = subprocess.run(["gh", "api", "-i", "-X", "POST", f"repos/{a.repo}/releases", "-f", f"tag_name={a.tag}",
                        "-f", f"target_commitish={target}", "-f", f"name={title}", "-F", f"body=@{notes}",
                        "-F", "draft=true", "-F", "prerelease=false"], capture_output=True)
    out = r.stdout.decode(errors="replace") + r.stderr.decode(errors="replace")
    if r.returncode:
        print("::error::the draft release was not created. GitHub's answer:\n" + out, flush=True)
        print("The checked files stay available as the workflow artifact 'release-draft-files'; "
              "they can be attached by hand to a new release on GitHub.", flush=True)
        sys.exit(1)
    rel = json.loads(out[out.index("\r\n\r\n") + 4:] if "\r\n\r\n" in out else out[out.index("\n\n") + 2:])
    print(f"draft release {a.tag} created (id {rel['id']}, target {target[:12]})", flush=True)
    for f in files:
        r = subprocess.run(["gh", "release", "upload", a.tag, str(f), "--repo", a.repo], capture_output=True)
        if r.returncode:
            failed = True
            print(f"::error::could not attach {f.name}: {r.stderr.decode(errors='replace').strip()}", flush=True)
    if failed:
        sys.exit(1)
    print(f"{len(files)} files attached; review the draft on GitHub and publish it", flush=True)


if __name__ == "__main__":
    main()
