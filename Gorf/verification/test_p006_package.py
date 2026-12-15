"""Synthetic-only boundary regression suite for check_pocket_zip.validate.

All archives are generated in tempfile; the bitstream marker and any
declared payload names are placeholders, never actual ROM/FPGA artifacts.
Run from verification with python -m unittest -v p006_package_tests.
"""
import json
from pathlib import Path
import tempfile
import unittest
from zipfile import ZipFile, ZIP_DEFLATED

from check_pocket_zip import validate

class PocketZipBoundaryTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = Path(self.tmp.name)/"synthetic.zip"
        self.prefix = "Cores/example.Synthetic/"
        self.files = {}
        self.meta("core", metadata={
            "author": "example", "shortname": "Synthetic",
            "description": "Synthetic fixture", "url": "https://example.org",
            "platform_ids": ["fixture"], "version": "0.0.1",
            "date_release": "2026-12-10"},
            framework={"target_product": "Analogue Pocket",
                       "version_required": "1.1",
                       "hardware": {"cartridge_adapter": -1}},
            cores=[{"id": 0, "filename": "bitstream.rbf_r"}])
        self.meta("data", data_slots=[{
            "name": "User data", "id": 1, "required": True,
            "parameters": "0x08", "filename": "fixture.rom",
            "extensions": ["rom"], "size_exact": 16, "address": 0}])
        self.meta("video", scaler_modes=[{
            "width": 320, "height": 240, "aspect_w": 4,
            "aspect_h": 3, "rotation": 0}])
        for name in ["input", "interact", "audio", "variants"]:
            self.meta(name)
        self.files[self.prefix + "bitstream.rbf_r"] = b"synthetic-marker"
        self.files[self.prefix + "icon.bin"] = bytes(2592)
        self.files["Platforms/fixture.json"] = json.dumps({"platform": {
            "name": "Synthetic", "category": "Test",
            "manufacturer": "Example", "year": 2026}})

    def meta(self, name, **kwargs):
        self.files[self.prefix + name + ".json"] = json.dumps({
            name: {"magic": "APF_VER_1", **kwargs}})

    def edit(self, root, collection, field, value):
        key = self.prefix + root + ".json"
        obj = json.loads(self.files[key])
        obj[root][collection][0][field] = value
        self.files[key] = json.dumps(obj)

    def result(self):
        with ZipFile(self.path, "w", ZIP_DEFLATED) as z:
            for name, value in self.files.items():
                z.writestr(name, value)
        return validate(self.path)

    def assert_error(self, message):
        errors, _ = self.result()
        self.assertTrue(any(message in x for x in errors), errors)

    def test_rotation_all_integers(self):
        for rotation in (0, 90, 180, 270):
            with self.subTest(rotation=rotation):
                self.edit("video", "scaler_modes", "rotation", rotation)
                self.assertEqual(self.result()[0], [])

    def test_rotation_rejects_bool_and_float(self):
        for rotation in (False, 0.0, 90.0, 270.0):
            with self.subTest(rotation=rotation):
                self.edit("video", "scaler_modes", "rotation", rotation)
                self.assert_error("invalid rotation")

    def test_nonstandard_json_constants_rejected(self):
        for token in ("NaN", "Infinity", "-Infinity"):
            with self.subTest(token=token):
                self.files[self.prefix + "audio.json"] = (
                    '{"audio":{"magic":"APF_VER_1","test":' + token + '}}')
                self.assert_error("invalid or missing JSON")

    def test_slot_filename_invalid_characters(self):
        for name in ("fixture:one.rom", "fixture\t.rom", "fixture.rom ",
                     "fixture.rom."):
            with self.subTest(name=name):
                self.edit("data", "data_slots", "filename", name)
                self.assert_error("invalid slot filename")

    def test_valid_slot_filename_and_empty_user_selection(self):
        for name in ("fixture.ROM", ""):
            with self.subTest(name=name):
                self.edit("data", "data_slots", "filename", name)
                self.assertEqual(self.result()[0], [])

    def test_instance_data_slots_reject_invalid_container(self):
        name = "Assets/fixture/common/fixture.json"
        for slots in ({}, "placeholder", False, None, [1], [{}],
                      [{"id": 1, "filename": "fixture.rom"}]*33):
            with self.subTest(slots=slots):
                self.files[name] = json.dumps({"instance": {
                    "magic": "APF_VER_1", "data_slots": slots}})
                self.assert_error("not a recognized instance declaration")

    def test_instance_list_preserves_manual_audit_warning(self):
        self.files["Assets/fixture/common/fixture.json"] = json.dumps({
            "instance": {"magic": "APF_VER_1", "data_slots": [
                {"id": 1, "filename": "subfolder/fixture.rom"}]}})
        errors, warnings = self.result()
        self.assertEqual(errors, [])
        self.assertTrue(any("manual check" in x for x in warnings))

    def test_instance_id_requires_uint16(self):
        for sid in (-1, 65536, False, 1.0):
            with self.subTest(sid=sid):
                self.files["Assets/fixture/common/fixture.json"] = json.dumps({
                    "instance": {"magic": "APF_VER_1", "data_slots": [
                        {"id": sid, "filename": "fixture.rom"}]}})
                self.assert_error("invalid instance slot ID")

    def test_slot_name_length_limit(self):
        self.edit("data", "data_slots", "name", "x"*15)
        self.assertEqual(self.result()[0], [])
        self.edit("data", "data_slots", "name", "x"*16)
        self.assert_error("invalid slot name")

    def test_duplicate_json_keys_rejected(self):
        self.files[self.prefix + "audio.json"] = (
            '{"audio":{"magic":"APF_VER_1","test":1,"test":2}}')
        self.assert_error("duplicate JSON key")

    def test_metadata_size_limit(self):
        self.files[self.prefix + "audio.json"] = " " * (1024*1024+1)
        self.assert_error("metadata exceeds 1 MiB")

    def test_icon_size_limit(self):
        self.files[self.prefix + "icon.bin"] = bytes(2591)
        self.assert_error("icon.bin must be 2592 bytes")

    def test_empty_bitstream_rejected(self):
        self.files[self.prefix + "bitstream.rbf_r"] = b""
        self.assert_error("missing/empty bitstream")

    def test_out_of_range_slot_integer_rejected(self):
        self.edit("data", "data_slots", "size_exact", 2**32)
        self.assert_error("outside uint32")


if __name__ == "__main__":
    unittest.main()
