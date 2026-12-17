#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Choose which cores the Analogizer CI builds and emit a GitHub Actions matrix.

Environment (all optional):
  EVENT_NAME          github.event_name
  INPUT_CORES         'all' or a comma separated list of core ids (workflow_dispatch)
  SWEEP_SEEDS         comma separated Quartus fitter seeds: one job per core and seed (a seed sweep)
  CHANGED_FILES_FILE  text file with the files changed by a push, one per line, or the single
                      word ALL when unknown (new branch, forced push, 300+ files)
Writes matrix=<json> and any=<true|false> to $GITHUB_OUTPUT (and prints them).
"""
import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CFG = json.loads((ROOT / ".github/analogizer/cores.json").read_text())
CORES = CFG["cores"]
# "enabled" (default true): the core is part of 'all', of builds triggered by the shared layer and of push builds.
# "candidate": true: the core is not known to fit yet (or is known not to). It is built like any other core, but a
#   failure (no fit, timing not met) never turns the workflow red, and the core is released only when everything
#   passes. With "enabled": false a candidate is left out of 'all' and of shared-layer builds: it is retried only when
#   its own sources change (the author's updates) or when named.
# "enabled": false without "candidate": built only when named.
# "integration_pending": true: the Analogizer integration of this core is not written yet. The entry exists so that the
#   author's original sources can be compiled (the 'baseline' option) to see whether the core fits and closes timing on
#   its own. It is never part of 'all', of shared-layer builds or of push builds, and the workflow refuses to package it.
PENDING = lambda c: bool(c.get("integration_pending", False))
ON = [c for c in CORES if c.get("enabled", True) and not PENDING(c)]
RETRY = [c for c in CORES if (c.get("enabled", True) or c.get("candidate", False)) and not PENDING(c)]


def read_changed():
    path = os.environ.get("CHANGED_FILES_FILE")
    if not path or not os.path.isfile(path):
        return None
    text = Path(path).read_text().strip()
    if not text or text == "ALL":
        return None
    return [line.strip() for line in text.splitlines() if line.strip()]


def select(event, wanted):
    ids = [c["id"] for c in CORES]
    if event == "workflow_dispatch" or wanted:
        wanted = (wanted or "all").strip()
        if wanted == "all":
            return ON
        picks = [w.strip() for w in wanted.split(",") if w.strip()]
        unknown = [p for p in picks if p not in ids]
        if unknown:
            sys.exit("unknown core id(s): %s (known: %s)" % (", ".join(unknown), ", ".join(ids)))
        return [c for c in CORES if c["id"] in picks]
    files = read_changed()
    if files is None:
        return ON
    shared = ("common/analogizer/", "tools/analogizer_ci/", ".github/analogizer/", ".github/workflows/analogizer-build.yml")
    if any(f.startswith(shared) for f in files):
        return ON  # the shared layer or the build itself changed: every enabled Analogizer core is affected
    return [c for c in RETRY if any(f.startswith(p) for f in files for p in c.get("watch", []))]


def main():
    chosen = select(os.environ.get("EVENT_NAME", ""), os.environ.get("INPUT_CORES", ""))
    seeds = [s.strip() for s in os.environ.get("SWEEP_SEEDS", "").split(",") if s.strip()]
    include = []
    for c in chosen:
        # Without a sweep a core uses its recorded "fit_seed" (empty = the project's own seed).
        for seed in seeds or [str(c.get("fit_seed", ""))]:
            e = dict(c)
            e.pop("watch", None)
            e.pop("integration", None)  # the job reads it from cores.json (apply_analogizer.py)
            e.setdefault("diag_tcl", "")
            e.setdefault("metadata_dir", "")
            e["candidate"] = bool(c.get("candidate", False))
            e["seed"] = seed
            e["artifact"] = c["id"] + ("-seed" + seed if seeds else "")
            if seeds:
                e["name"] = "%s seed %s" % (c["name"], seed)
            include.append(e)
    matrix = json.dumps({"include": include}, separators=(",", ":"))
    lines = ["matrix=" + matrix, "any=" + ("true" if include else "false")]
    dest = os.environ.get("GITHUB_OUTPUT")
    if dest:
        with open(dest, "a") as fh:
            fh.write("\n".join(lines) + "\n")
    print("\n".join(lines))
    print("selected: " + (", ".join(c["id"] for c in chosen) or "none"), file=sys.stderr)


if __name__ == "__main__":
    main()
