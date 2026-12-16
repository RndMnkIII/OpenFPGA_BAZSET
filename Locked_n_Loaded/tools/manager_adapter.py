"""BAZSET Pocket Manager local-only common adapter: archive-dir, SD root, index."""
import json
from pathlib import Path
import sys
from locked_n_loaded_builder import build, ASSET_SUBDIR
def main():
    if len(sys.argv)!=4:
        raise ValueError("Usage: adapter <local archive directory> <SD staging root> <variant index>")
    if sys.argv[3]!="0":
        raise ValueError("Only variant index 0 is supported.")
    romdir=Path(sys.argv[1]); root=Path(sys.argv[2])
    if not romdir.is_dir() or not root.is_dir():
        raise ValueError("Existing local ROM folder and SD staging root required.")
    out=root/ASSET_SUBDIR
    # Public Manager verifies staging paths; reject link traversal independently.
    for p in [root, root/"Assets", root/"Assets"/"lockloadu", out]:
        if p.is_symlink() or (getattr(p,"is_junction",lambda:False)()):
            raise ValueError("Link/reparse destination rejected.")
    out.mkdir(parents=True,exist_ok=True)
    print(json.dumps(build(romdir,out)))
if __name__=="__main__":
    try:
        main()
    except Exception as exc:
        print(str(exc),file=sys.stderr)
        sys.exit(2)
