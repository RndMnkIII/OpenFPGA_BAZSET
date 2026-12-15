"""Generic offline asset ZIP qualification using a caller-supplied manifest.

No asset definitions or payloads are embedded. The caller chooses the expected
members, sizes and SHA-256 digests from a separately trusted source.
"""
from __future__ import annotations

from dataclasses import dataclass
import hashlib
import io
import re
import stat
import zipfile
from collections.abc import Sequence

# zipfile handles optional compression modules independently; normalize their
# corrupt-stream exceptions without requiring them on minimal Python builds.
_ARCHIVE_READ_ERRORS = (zipfile.BadZipFile, OSError, RuntimeError, EOFError, UnicodeError)
try:
    import zlib
except ImportError:
    pass
else:
    _ARCHIVE_READ_ERRORS += (zlib.error,)
try:
    import lzma
except ImportError:
    pass
else:
    _ARCHIVE_READ_ERRORS += (lzma.LZMAError,)

MAX_TOTAL_SIZE = 64 * 1024 * 1024
_SEGMENT = re.compile(r"[A-Za-z0-9_][A-Za-z0-9_.-]*\Z")
_DIGEST = re.compile(r"[A-Fa-f0-9]{64}\Z")
_RESERVED = {"CON", "PRN", "AUX", "NUL"} | {
    f"{kind}{i}" for kind in ("COM", "LPT") for i in range(1, 10)
}


class AssetError(ValueError):
    """The manifest/archive does not meet the declared contract."""


@dataclass(frozen=True)
class Asset:
    name: str
    size: int
    sha256: str


def safe_member(name: str) -> bool:
    """Conservative portable relative ZIP names, with no extraction involved."""
    if not isinstance(name, str) or not name or len(name) > 240:
        return False
    for part in name.split("/"):
        if not _SEGMENT.fullmatch(part) or part.endswith("."):
            return False
        if part.split(".", 1)[0].upper() in _RESERVED:
            return False
    return True


def validate_and_build(
    source: bytes, manifest: Sequence[Asset], *, max_size: int = MAX_TOTAL_SIZE
) -> bytes:
    """Verify exactly the manifest's members; return bytes in manifest order.

    The manifest must come from a trusted source, not from the input ZIP.
    The archive is read into memory but never extracted to a filesystem.
    """
    if type(max_size) is not int or max_size <= 0:
        raise AssetError("invalid total size limit")
    if not manifest:
        raise AssetError("empty manifest")
    expected: dict[str, Asset] = {}
    seen: set[str] = set()
    total = 0
    for asset in manifest:
        if not safe_member(asset.name):
            raise AssetError(f"unsafe manifest member: {asset.name!r}")
        folded = asset.name.casefold()
        if folded in seen:
            raise AssetError("duplicate manifest member")
        seen.add(folded)
        if type(asset.size) is not int or asset.size < 0:
            raise AssetError("invalid member size")
        if not isinstance(asset.sha256, str) or not _DIGEST.fullmatch(asset.sha256):
            raise AssetError("invalid SHA-256")
        total += asset.size
        if total > max_size:
            raise AssetError("manifest exceeds total size limit")
        expected[asset.name] = asset

    try:
        with zipfile.ZipFile(io.BytesIO(source)) as archive:
            records: dict[str, zipfile.ZipInfo] = {}
            seen.clear()
            for entry in archive.infolist():
                # Python truncates some names at NUL; inspect both forms.
                name = entry.filename
                if entry.orig_filename != name or not safe_member(name):
                    raise AssetError(f"unsafe ZIP member: {entry.orig_filename!r}")
                folded = name.casefold()
                if folded in seen:
                    raise AssetError("duplicate ZIP member")
                seen.add(folded)
                if entry.is_dir() or (
                    entry.create_system == 3
                    and stat.S_IFMT(entry.external_attr >> 16)
                    not in (0, stat.S_IFREG)
                ):
                    raise AssetError("non-regular archive member")
                if entry.flag_bits & 1:
                    raise AssetError("encrypted member")
                if name not in expected:
                    raise AssetError(f"unexpected archive member: {name!r}")
                if entry.file_size != expected[name].size:
                    raise AssetError(f"size mismatch: {name!r}")
                records[name] = entry
            if records.keys() != expected.keys():
                raise AssetError("missing archive member")
            verified = []
            for asset in manifest:
                with archive.open(records[asset.name]) as member:
                    payload = member.read(asset.size + 1)
                if len(payload) != asset.size:
                    raise AssetError(f"actual size mismatch: {asset.name!r}")
                if hashlib.sha256(payload).hexdigest() != asset.sha256.lower():
                    raise AssetError(f"SHA-256 mismatch: {asset.name!r}")
                verified.append(payload)
            return b"".join(verified)
    except _ARCHIVE_READ_ERRORS as exc:
        raise AssetError("unreadable ZIP archive") from exc
