#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Compare a freshly assembled compressed RBF with the bitstream of the author's released ZIP.

Baseline diagnostics only: it answers "does this CI toolchain rebuild the author's owner-tested bitstream
bit for bit from the author's untouched sources?". The released ZIP stores the compressed RBF with the bits
of every byte reversed (package_local.py), so the new RBF gets the same translation before comparing.
Exit code is always 0 (informational); the verdict is printed and appended to the step summary.
"""
import argparse
import hashlib
import os
import sys
import zipfile

REV = bytes(int(f"{n:08b}"[::-1], 2) for n in range(256))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--base-zip", required=True)
    ap.add_argument("--rbf", required=True)
    a = ap.parse_args()
    with zipfile.ZipFile(a.base_zip) as z:
        names = [n for n in z.namelist() if n.startswith("Cores/") and n.endswith("/bitstream.rbf_r")]
        if len(names) != 1:
            print("::warning::expected one bitstream.rbf_r in the base ZIP, found %r" % names)
            return 0
        theirs = z.read(names[0])
    ours = open(a.rbf, "rb").read().translate(REV)
    n = min(len(theirs), len(ours))
    diff = sum(1 for i in range(n) if theirs[i] != ours[i]) + abs(len(theirs) - len(ours))
    first = next((i for i in range(n) if theirs[i] != ours[i]), None)
    sha = lambda b: hashlib.sha256(b).hexdigest()
    ident = theirs == ours
    lines = [
        "### Baseline reproducibility (author's released bitstream vs this toolchain)",
        "",
        "| | size | sha256 |",
        "|---|---|---|",
        "| author's release | %d | `%s` |" % (len(theirs), sha(theirs)),
        "| rebuilt here | %d | `%s` |" % (len(ours), sha(ours)),
        "",
        "**%s**: %d differing bytes of %d (first at offset %s)"
        % ("IDENTICAL" if ident else "DIFFERENT", diff, max(len(theirs), len(ours)), first),
    ]
    text = "\n".join(lines)
    print(text)
    out = os.environ.get("GITHUB_STEP_SUMMARY")
    if out:
        with open(out, "a") as f:
            f.write(text + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
