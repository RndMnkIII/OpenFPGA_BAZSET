"""Synthetic offline tests; no executable, game or hardware assets."""
import hashlib
import io
import stat
import unittest
import warnings
import zipfile

from asset_manifest import Asset, AssetError, safe_member, validate_and_build


def make_zip(entries):
    out = io.BytesIO()
    with warnings.catch_warnings():
        warnings.simplefilter("ignore", UserWarning)
        with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as archive:
            for name, data in entries:
                archive.writestr(name, data)
    return out.getvalue()


def item(name, data):
    return Asset(name, len(data), hashlib.sha256(data).hexdigest())


class AssetTests(unittest.TestCase):
    a = bytes([9, 5, 7, 3])
    b = bytes(range(16))

    def test_ordered_build(self):
        manifest = [item("one.bin", self.a), item("nest/two.bin", self.b)]
        archive = make_zip([("nest/two.bin", self.b), ("one.bin", self.a)])
        self.assertEqual(validate_and_build(archive, manifest), self.a + self.b)

    def test_size_mismatch(self):
        with self.assertRaisesRegex(AssetError, "size"):
            validate_and_build(make_zip([("a", b"x")]), [item("a", b"xyz")])

    def test_hash_mismatch(self):
        with self.assertRaisesRegex(AssetError, "SHA-256"):
            validate_and_build(make_zip([("a", b"xyz")]), [item("a", b"abc")])

    def test_missing_member(self):
        with self.assertRaisesRegex(AssetError, "missing"):
            validate_and_build(make_zip([]), [item("a", self.a)])

    def test_unexpected_member(self):
        with self.assertRaisesRegex(AssetError, "unexpected"):
            validate_and_build(
                make_zip([("a", self.a), ("b", self.b)]), [item("a", self.a)]
            )

    def test_duplicate_members(self):
        for other in ("a", "A"):
            with self.subTest(other=other), self.assertRaisesRegex(AssetError, "duplicate"):
                validate_and_build(
                    make_zip([("a", self.a), (other, self.a)]), [item("a", self.a)]
                )

    def test_duplicate_manifest_members(self):
        with self.assertRaisesRegex(AssetError, "duplicate"):
            validate_and_build(b"", [item("a", self.a), item("A", self.a)])

    def test_unsafe_names(self):
        for name in ("../a", "/a", "C:/a", "a\\b", "a/../b", "a//b", "NUL.txt", "a.", "a\x00x"):
            with self.subTest(name=name):
                self.assertFalse(safe_member(name))
                with self.assertRaisesRegex(AssetError, "unsafe"):
                    validate_and_build(b"", [item(name, self.a)])

    def test_unsafe_zip_member(self):
        with self.assertRaisesRegex(AssetError, "unsafe ZIP"):
            validate_and_build(make_zip([("../a", self.a)]), [item("a", self.a)])

    def test_symlink(self):
        link = zipfile.ZipInfo("a")
        link.create_system = 3
        link.external_attr = (stat.S_IFLNK | 0o777) << 16
        with self.assertRaisesRegex(AssetError, "non-regular"):
            validate_and_build(make_zip([(link, b"x")]), [item("a", b"x")])

    def test_size_bound(self):
        with self.assertRaisesRegex(AssetError, "limit"):
            validate_and_build(
                make_zip([("a", self.a)]), [item("a", self.a)], max_size=3
            )

    def test_bad_zip(self):
        with self.assertRaisesRegex(AssetError, "unreadable"):
            validate_and_build(b"not an archive", [item("a", self.a)])

    def test_bad_digest(self):
        with self.assertRaisesRegex(AssetError, "invalid SHA-256"):
            validate_and_build(b"", [Asset("a", 0, "123")])

    def test_empty_manifest(self):
        with self.assertRaisesRegex(AssetError, "empty manifest"):
            validate_and_build(make_zip([]), [])

    def test_zero_byte_member(self):
        self.assertEqual(validate_and_build(make_zip([("empty", b"")]), [item("empty", b"")]), b"")


if __name__ == "__main__":
    unittest.main()
