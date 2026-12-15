"""Offline generic BAZSET asset-builder backend. No bundled assets or downloads."""
from __future__ import annotations
import argparse
import hashlib
import json
import os
from pathlib import Path
import tempfile
import sys
from asset_manifest import Asset, AssetError, validate_and_build, MAX_TOTAL_SIZE

MAX_MANIFEST = 256 * 1024
MAX_ARCHIVE = 2 * MAX_TOTAL_SIZE

def _unique_pairs(pairs):
    result = {}
    for key, val in pairs:
        if key in result:
            raise AssetError("duplicate manifest key: " + key)
        result[key] = val
    return result

def _read_bounded(path, limit):
    with Path(path).open("rb") as handle:
        data = handle.read(limit + 1)
    if len(data) > limit:
        raise AssetError("input exceeds size limit: " + str(path))
    return data

def load_manifest(path):
    try:
        obj = json.loads(_read_bounded(path, MAX_MANIFEST),
                         object_pairs_hook=_unique_pairs)
    except AssetError:
        raise
    except (ValueError, RecursionError) as exc:
        raise AssetError("invalid JSON manifest") from exc
    if (not isinstance(obj, dict) or set(obj) != {"schema", "members"} or
            type(obj["schema"]) is not int or obj["schema"] != 1 or
            not isinstance(obj["members"], list)):
        raise AssetError("expected schema 1 and members list")
    members = []
    for item in obj["members"]:
        if not isinstance(item, dict) or set(item) != {"name","size","sha256"}:
            raise AssetError("invalid manifest member schema")
        members.append(Asset(**item))
    return members

def build_file(source, manifest, output):
    source, manifest, output = map(Path, (source, manifest, output))
    if output.exists() or output.is_symlink():
        raise AssetError("output already exists; choose a new path")
    if not output.parent.is_dir():
        raise AssetError("output directory does not exist")
    payload = validate_and_build(_read_bounded(source, MAX_ARCHIVE),
                                 load_manifest(manifest))
    # Stage on the destination filesystem. Never replace prior outputs.
    fd, tmp = tempfile.mkstemp(prefix=".bazset-", suffix=".tmp", dir=output.parent)
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(payload)
            f.flush()
            os.fsync(f.fileno())
        if os.name == "nt":
            os.rename(tmp, output)  # Windows rename fails if destination exists.
        else:
            os.link(tmp, output)  # atomic no-replace publication on POSIX.
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)
    return {"bytes": len(payload), "sha256": hashlib.sha256(payload).hexdigest(),
            "output": str(output)}

def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--source", required=True, type=Path, help="user-supplied ZIP")
    p.add_argument("--manifest", required=True, type=Path, help="trusted local manifest")
    p.add_argument("--output", required=True, type=Path)
    args = p.parse_args(argv)
    try:
        receipt = build_file(args.source, args.manifest, args.output)
    except (AssetError, OSError) as exc:
        print("Asset build failed: " + str(exc), file=sys.stderr)
        return 1
    print(json.dumps(receipt, sort_keys=True))
    return 0

if __name__ == "__main__":
    sys.exit(main())
