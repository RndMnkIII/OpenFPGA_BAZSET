"""Diamond Run Pocket P001 ROM builder; uses only user-supplied diamrun.zip.

B01 MRA index 0 wire format, not the historical B12 MAME-region stream.
Original ROMs are not distributed. This script uses Python 3 standard library.
"""
from __future__ import annotations

import argparse
import hashlib
from pathlib import Path
import sys
import tempfile
import zipfile
import zlib
from dataclasses import dataclass

ASSET_SIZE = 0x64000


@dataclass(frozen=True)
class Chip:
    name: str
    offset: int
    size: int
    crc32: str
    sha1: str


# B01 MRA order; CRC32 plus SHA-1 from ROM_MANIFEST_PINNED.json.
# PROMs intentionally unused, as in the hardware-confirmed index-0 stream.
CHIPS = (
    Chip("d3o", 0x04000, 0x4000, "ba4bf9f1", "460e01f5ba9cd0c76d1a2ea1e66e9ad49ef1e13b"),
    Chip("d3", 0x08000, 0x8000, "f436d6fa", "18287ac51e717ea2ba9b307a738f76735120f21b"),
    Chip("d5o", 0x10000, 0x8000, "ae58bd3a", "674611c7107cae53150fc249ffc616df891698fe"),
    Chip("d5", 0x18000, 0x8000, "453f3f9e", "b4dcf2eb0e6d4eca8ccde6e1a60f5e002e49a57b"),
    Chip("d1", 0x20000, 0x4000, "3a24e504", "56bc38413b8a0dc2829e9c8f7bcfabafe26fd257"),
    Chip("d2", 0x24000, 0x8000, "615f5b6f", "7ef9ec5c2072e21c787a6bbf700033f50c759c1d"),
    Chip("d11", 0x2c000, 0x4000, "754357d7", "eb6e07a5f2d02687306711845001205bf0efa61b"),
    Chip("d10", 0x30000, 0x4000, "7531edcd", "dc3eabf7e7503f0588f65620d26c1bc5eebde211"),
    Chip("d9", 0x34000, 0x4000, "22eeca08", "6454b6c0a7a0991744386b79d4988a2517ad0636"),
    Chip("d8", 0x38000, 0x4000, "6b61be60", "a92ff6e922da523caec1919f53bea48dab4ca564"),
    Chip("d7", 0x3c000, 0x4000, "fd595274", "8d22f89a7251ecc8b56ee3f8cfaab2fd5a716b3f"),
    Chip("d6", 0x40000, 0x4000, "7f51dcd2", "ff4a68a7a6a5caa558898b03ba4a4dc3ab43ce30"),
    Chip("d17", 0x44000, 0x4000, "8164b005", "d03bf62734b03c90a8393a23f8ce0a3769c43bf7"),
    Chip("d14", 0x54000, 0x4000, "6f132163", "cd1ebf9671bcce58896dadbf20f036eaadbe8bd5"),
)
PADDING = ((0, 0x4000, 0), (0x48000, 0x54000, 0xff), (0x58000, 0x64000, 0xff))


def validate_layout(chips):
    spans = [(c.offset, c.offset + c.size) for c in chips]
    spans += [(start, end) for start, end, _ in PADDING]
    pos = 0
    for start, end in sorted(spans):
        if start != pos or end <= start or end > ASSET_SIZE:
            raise ValueError("ROM manifest has an unexpected gap or overlap")
        pos = end
    if pos != ASSET_SIZE:
        raise ValueError("ROM manifest size mismatch")


def make_image(archive, *, chips=CHIPS):
    """Read verified ZIP member bytes into an exact 409600-byte B01 stream."""
    validate_layout(chips)
    image = bytearray(ASSET_SIZE)
    for start, end, value in PADDING:
        image[start:end] = bytes([value]) * (end-start)
    with zipfile.ZipFile(archive) as z:
        infos = z.infolist()
        for chip in chips:
            # Accept root ZIP names case-insensitively. Reject duplicate basename
            # entries instead of picking ambiguous input. Never extract to disk.
            matches = [i for i in infos if not i.is_dir() and i.filename.casefold() == chip.name.casefold()]
            if len(matches) != 1:
                raise ValueError(f"{chip.name}: expected precisely one root ZIP member")
            info = matches[0]
            if info.file_size != chip.size or info.CRC != int(chip.crc32, 16):
                raise ValueError(f"{chip.name}: wrong declared size/CRC32")
            with z.open(info) as f:
                data = f.read(chip.size + 1)
            crc = f"{zlib.crc32(data):08x}"
            sha = hashlib.sha1(data).hexdigest()
            if len(data) != chip.size or crc != chip.crc32 or sha != chip.sha1:
                raise ValueError(f"{chip.name}: size, CRC32 or SHA-1 mismatch")
            image[chip.offset:chip.offset + chip.size] = data
    return bytes(image)


def build(archive, output, *, overwrite=False):
    archive, output = Path(archive), Path(output)
    if output.suffix.lower() != ".rom":
        raise ValueError("Output must have a .rom extension")
    if archive.resolve() == output.resolve():
        raise ValueError("Input and output paths cannot be the same")
    if not overwrite and output.exists():
        raise ValueError("Output already exists; use --overwrite to replace it")
    image = make_image(archive)
    if not output.parent.is_dir():
        raise ValueError("Output folder does not exist")
    # No partial file on invalid ROM, I/O failure or unexpected error.
    tmp = None
    try:
        with tempfile.NamedTemporaryFile(dir=output.parent, delete=False) as f:
            tmp = Path(f.name)
            f.write(image)
        if overwrite:
            tmp.replace(output)
        else:
            # FAT32/exFAT Pocket SD cards do not support hard links.
            # Exclusive creation does not clobber an existing file.
            with output.open("xb") as out:
                try:
                    out.write(image)
                    out.flush()
                except OSError:
                    out.close()
                    output.unlink()
                    raise
        return hashlib.sha256(image).hexdigest()
    finally:
        if tmp is not None and tmp.exists():
            tmp.unlink()


def gui():
    import tkinter as tk
    from tkinter import filedialog, messagebox
    root = tk.Tk()
    root.withdraw()
    archive = filedialog.askopenfilename(title="Choose your own diamrun.zip", filetypes=[("ZIP archives", "*.zip")])
    if not archive:
        return
    output = filedialog.asksaveasfilename(title="Save Diamond Run asset", initialfile="diamrun.rom",
                                          defaultextension=".rom", filetypes=[("Pocket asset", "*.rom")])
    if not output:
        return
    overwrite = Path(output).exists()
    if overwrite and not messagebox.askyesno("Replace file?", "Replace the existing ROM asset?"):
        return
    try:
        sha = build(archive, output, overwrite=overwrite)
    except (OSError, ValueError, RuntimeError, zipfile.BadZipFile) as exc:
        messagebox.showerror("ROM build failed", str(exc))
        return
    messagebox.showinfo("ROM build complete", f"{ASSET_SIZE:,} bytes written to:\n{output}\nSHA-256: {sha}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", nargs="?", help="user-owned diamrun.zip")
    parser.add_argument("output", nargs="?", help="destination diamrun.rom")
    parser.add_argument("--overwrite", action="store_true")
    args = parser.parse_args()
    if args.archive is None and args.output is None:
        gui()
        return 0
    if args.archive is None or args.output is None:
        parser.error("Provide both archive and output or neither (GUI mode)")
    try:
        digest = build(args.archive, args.output, overwrite=args.overwrite)
    except (OSError, ValueError, RuntimeError, zipfile.BadZipFile) as exc:
        print("ROM build failed:", exc, file=sys.stderr)
        return 1
    print(f"{ASSET_SIZE:,} bytes written to {args.output}; SHA-256 {digest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
