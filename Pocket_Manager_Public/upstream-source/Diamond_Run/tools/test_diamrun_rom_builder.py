"""Synthetic tests; no original ROM data read or generated."""
from dataclasses import replace
from pathlib import Path
import hashlib
import tempfile
import unittest
from unittest.mock import patch
import warnings
import zipfile
import zlib
import diamrun_rom_builder as b


class BuilderTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.base = Path(self.temp.name)
        self.archive = self.base / "fixture.zip"
        self.blobs = {}
        self.chips = []
        for i, chip in enumerate(b.CHIPS):
            data = bytes(((j*13 + i*29 + (j >> 9)) & 255) for j in range(chip.size))
            self.blobs[chip.name] = data
            self.chips.append(replace(chip, crc32=f"{zlib.crc32(data):08x}",
                                      sha1=hashlib.sha1(data).hexdigest()))

    def tearDown(self):
        self.temp.cleanup()

    def fixture(self, omit=None, wrong=None, duplicate=None):
        with zipfile.ZipFile(self.archive, "w") as z:
            for name, data in self.blobs.items():
                if name != omit:
                    z.writestr(name, data if name != wrong else data[:-1]+bytes([data[-1]^1]))
            if duplicate:
                with warnings.catch_warnings():
                    warnings.simplefilter("ignore")
                    z.writestr(duplicate, self.blobs[duplicate])
            z.writestr("prom1", b"unused synthetic metadata")

    def test_exact_layout_and_padding(self):
        self.fixture()
        image = b.make_image(self.archive, chips=self.chips)
        self.assertEqual(len(image), 409600)
        for chip in self.chips:
            self.assertEqual(image[chip.offset:chip.offset+chip.size], self.blobs[chip.name])
        self.assertEqual(image[:0x4000], bytes(0x4000))
        self.assertEqual(image[0x48000:0x54000], bytes([255])*0xc000)
        self.assertEqual(image[0x58000:0x64000], bytes([255])*0xc000)

    def test_missing_member(self):
        self.fixture(omit="d5")
        with self.assertRaises(ValueError):
            b.make_image(self.archive, chips=self.chips)

    def test_wrong_crc(self):
        self.fixture(wrong="d1")
        with self.assertRaises(ValueError):
            b.make_image(self.archive, chips=self.chips)

    def test_wrong_sha(self):
        self.fixture()
        invalid = list(self.chips)
        invalid[0] = replace(invalid[0], sha1="0"*40)
        with self.assertRaises(ValueError):
            b.make_image(self.archive, chips=invalid)

    def test_duplicate_member(self):
        self.fixture(duplicate="d2")
        with self.assertRaises(ValueError):
            b.make_image(self.archive, chips=self.chips)

    def test_bad_layout(self):
        invalid = list(self.chips)
        invalid[0] = replace(invalid[0], offset=0x4001)
        with self.assertRaises(ValueError):
            b.validate_layout(invalid)

    def test_output_and_overwrite(self):
        image = bytes(409600)
        dest = self.base / "fixture.rom"
        with patch.object(b, "make_image", return_value=image):
            self.assertEqual(b.build(self.archive, dest), hashlib.sha256(image).hexdigest())
            self.assertEqual(dest.read_bytes(), image)
            with self.assertRaises(ValueError):
                b.build(self.archive, dest)
            dest.write_bytes(b"old")
            b.build(self.archive, dest, overwrite=True)
            self.assertEqual(dest.read_bytes(), image)

    def test_refuse_wrong_extension(self):
        with self.assertRaises(ValueError):
            b.build(self.archive, self.base/"wrong.bin")

    def test_no_output_on_bad_input(self):
        self.fixture()
        dest = self.base/"fixture.rom"
        with self.assertRaises(ValueError):
            b.build(self.archive, dest)
        self.assertFalse(dest.exists())


if __name__ == "__main__":
    unittest.main(verbosity=2)
