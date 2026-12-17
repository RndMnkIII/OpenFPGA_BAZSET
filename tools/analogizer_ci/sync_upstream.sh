#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Merge the original repository's main into the Analogizer branch of this fork.
#
# What it does, in order (see docs/ANALOGIZER_CI.md, "Following the original repository"):
#   1. fetch the original repository; stop quietly when there is nothing new;
#   2. stop with "needs-token" when the original changed files under .github/workflows and the
#      push could not carry them (GitHub refuses workflow-file changes pushed with the built-in
#      token; set the optional secret SYNC_TOKEN to allow it);
#   3. merge; on a conflict abort and report the files ("conflict");
#   4. check the merged tree before anything is pushed: the illustrated catalogue
#      (tools/sort_arcade_catalogue.py --check), that every enabled core still has its base ZIP
#      and that the build-time generator (apply_analogizer.py --dry-run) still matches the new
#      sources of every generated core ("checks-failed", the merge is dropped);
#   5. push the merge ("push-rejected" when the remote refuses it);
#   6. work out which cores the merge touches, with the same rules a push to the branch uses, and
#      list the new cores (a base ZIP that cores.json does not know) that still need the Analogizer review.
#
# The script never rewrites history and never force-pushes. It always exits 0 once it has
# reached a verdict; the workflow decides what to do with it.
#
# Environment (all optional):
#   UPSTREAM_URL      repository to follow           (default https://github.com/bazset/OpenFPGA_BAZSET.git)
#   UPSTREAM_BRANCH   its branch                     (default main)
#   TARGET_BRANCH     branch that receives the merge (default analogizer)
#   PUSH_REMOTE       remote to push to              (default origin)
#   HAVE_SYNC_TOKEN   "true" when the push may carry workflow-file changes
#   GITHUB_OUTPUT     file for status=, cores=, new_cores=, behind=, sha=
#   REPORT            Markdown report                (default sync_report.md)
set -uo pipefail

UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/bazset/OpenFPGA_BAZSET.git}"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-main}"
TARGET_BRANCH="${TARGET_BRANCH:-analogizer}"
PUSH_REMOTE="${PUSH_REMOTE:-origin}"
HAVE_SYNC_TOKEN="${HAVE_SYNC_TOKEN:-false}"
OUT="${GITHUB_OUTPUT:-/dev/null}"
REPORT="${REPORT:-sync_report.md}"
UP="upstream/$UPSTREAM_BRANCH"

out() { echo "$1=$2" >> "$OUT"; }

# finish <status> <text>: write the verdict and leave
finish() {
  out status "$1"
  {
    echo "## Upstream sync: $1"
    echo
    printf '%s\n' "$2"
    if [ -n "${NEW_COMMITS:-}" ]; then
      echo
      echo "New commits of $UPSTREAM_URL ($UPSTREAM_BRANCH):"
      echo
      printf '%s\n' "$NEW_COMMITS"
    fi
  } > "$REPORT"
  cat "$REPORT"
  exit 0
}

git config user.name "github-actions[bot]"
git config user.email "41898282+github-actions[bot]@users.noreply.github.com"

if git remote get-url upstream >/dev/null 2>&1; then git remote set-url upstream "$UPSTREAM_URL"; else git remote add upstream "$UPSTREAM_URL"; fi
if ! git fetch --no-tags upstream "+refs/heads/$UPSTREAM_BRANCH:refs/remotes/$UP" >/tmp/fetch.log 2>&1; then
  finish fetch-failed "Could not fetch $UPSTREAM_URL ($UPSTREAM_BRANCH):"$'\n\n'"$(tail -5 /tmp/fetch.log)"
fi

current="$(git rev-parse --abbrev-ref HEAD)"
if [ "$current" != "$TARGET_BRANCH" ]; then git checkout -q "$TARGET_BRANCH" || finish checks-failed "Cannot check out $TARGET_BRANCH."; fi
before="$(git rev-parse HEAD)"

behind="$(git rev-list --count "HEAD..$UP")"
out behind "$behind"
if [ "$behind" = 0 ]; then
  out cores ""
  finish uptodate "$TARGET_BRANCH already contains everything in $UP."
fi
NEW_COMMITS="$(git log --format='- %h %s' "HEAD..$UP" | head -40)"

# Workflow files changed by the original need a token that is allowed to push them.
wf="$(git diff --name-only "HEAD...$UP" -- .github/workflows)"
if [ -n "$wf" ] && [ "$HAVE_SYNC_TOKEN" != true ]; then
  finish needs-token "The original repository changed workflow files:"$'\n\n'"$(printf '%s\n' "$wf" | sed 's/^/- /')"$'\n\n'"GitHub refuses to push workflow-file changes made with the built-in token. Either add the repository secret SYNC_TOKEN (a fine-grained personal access token with Contents and Workflows write access to this fork) and run this workflow again, or merge $UP into $TARGET_BRANCH by hand."
fi

# Merge.
if ! git merge --no-ff --no-edit -m "Merge $UPSTREAM_BRANCH of the original repository into $TARGET_BRANCH (automatic sync)" "$UP" >/tmp/merge.log 2>&1; then
  conflicts="$(git diff --name-only --diff-filter=U)"
  git merge --abort >/dev/null 2>&1 || git reset --hard "$before" >/dev/null 2>&1
  finish conflict "The merge of $UP into $TARGET_BRANCH has conflicts in:"$'\n\n'"$(printf '%s\n' "$conflicts" | sed 's/^/- /')"$'\n\n'"Nothing was pushed. Merge by hand: git fetch upstream && git merge upstream/$UPSTREAM_BRANCH, resolve, push. When a conflict is only in a README navigation block, keep the original text and re-add the Analogizer link."
fi

drop() { git reset --hard "$before" >/dev/null 2>&1; finish "$1" "$2"; }

# Checks on the merged tree.
problems=""
if ! catalogue="$(python3 tools/sort_arcade_catalogue.py --check 2>&1)"; then
  problems+=$'\n'"- illustrated catalogue check failed:"$'\n\n```\n'"$(printf '%s\n' "$catalogue" | tail -8)"$'\n```\n'
fi
ids="$(python3 -I - <<'PY'
import json
d = json.load(open(".github/analogizer/cores.json"))
for c in d["cores"]:
    if c.get("enabled", True):
        print(c["id"], c["base_zip"], "gen" if "integration" in c else "git")
PY
)"
while read -r id zip kind; do
  [ -n "$id" ] || continue
  if [ ! -f "$zip" ]; then problems+=$'\n'"- $id: base ZIP $zip is missing (renamed or removed upstream)"; continue; fi
  if [ "$kind" = gen ]; then
    if ! gen="$(python3 -I tools/analogizer_ci/apply_analogizer.py --core "$id" --dry-run 2>&1)"; then
      problems+=$'\n'"- $id: the Analogizer generator no longer matches the new sources:"$'\n\n```\n'"$(printf '%s\n' "$gen" | tail -6)"$'\n```\n'
    fi
  fi
done <<< "$ids"
if ! git diff --quiet; then
  problems+=$'\n'"- the generator dry run modified files, which it must not do"
  git checkout -q -- .
fi
if [ -n "$problems" ]; then
  drop checks-failed "The merge of $UP is clean but the merged tree does not pass its checks, so it was dropped and nothing was pushed:"$'\n'"$problems"$'\n\n'"Merge by hand and adapt .github/analogizer/cores.json or tools/analogizer_ci/apply_analogizer.py."
fi

# Which cores does the merge touch? Same rules as a push to the branch.
changed="$(mktemp)"; plan_out="$(mktemp)"
git diff --name-only "$before" HEAD > "$changed"
EVENT_NAME=push CHANGED_FILES_FILE="$changed" GITHUB_OUTPUT="$plan_out" python3 -I tools/analogizer_ci/plan_matrix.py >/dev/null 2>&1
cores="$(PLAN_OUT="$plan_out" python3 -I - <<'PY'
import json, os
ids = []
for line in open(os.environ["PLAN_OUT"]):
    if line.startswith("matrix="):
        for e in json.loads(line[len("matrix="):])["include"]:
            if e["id"] not in ids:
                ids.append(e["id"])
print(",".join(ids))
PY
)"
rm -f "$changed" "$plan_out"

# New cores: a base ZIP the merge added that cores.json does not know yet. They need the Analogizer review.
new_cores="$(git diff --name-status "$before" HEAD | python3 -I -c '
import json, re, sys
known = {c["base_zip"] for c in json.load(open(".github/analogizer/cores.json"))["cores"]}
out = []
for line in sys.stdin:
    status, _, path = line.rstrip("\n").partition("\t")
    if status == "A" and re.fullmatch(r"[^/]+/[^/]+_Pocket\.zip", path) and path not in known:
        out.append(path.split("/")[0])
print(",".join(sorted(set(out))))
')"
out new_cores "$new_cores"

# Push (never forced).
if ! git push "$PUSH_REMOTE" "HEAD:refs/heads/$TARGET_BRANCH" >/tmp/push.log 2>&1; then
  drop push-rejected "The merge passed its checks but the push was refused:"$'\n\n```\n'"$(tail -6 /tmp/push.log)"$'\n```\n\n'"If it mentions workflow files, add the repository secret SYNC_TOKEN (see docs/ANALOGIZER_CI.md)."
fi

out sha "$(git rev-parse HEAD)"
out cores "$cores"
if [ -n "$cores" ]; then rebuild="Cores to rebuild: $cores."; else rebuild="No Analogizer core is affected, so no build is started."; fi
review=""
if [ -n "$new_cores" ]; then
  review=$'\n\n'"**New core(s) in this merge that Analogizer has not reviewed: ${new_cores//,/, }.** Follow \"A new core appears upstream\" in docs/ANALOGIZER_CI.md."
fi
finish merged "Merged $UP ($behind new commits) into $TARGET_BRANCH and pushed $(git rev-parse --short HEAD). $rebuild$review"
