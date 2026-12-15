"""Synthetic-only tests for the generic offline asset builder."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
import zipfile
from unittest.mock import patch
from offline_asset_builder import build_file, load_manifest, main
from asset_manifest import AssetError

class OfflineBuilderTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.source = self.root / "input.zip"
        self.manifest = self.root / "manifest.json"
        self.output = self.root / "output.bin"
        with zipfile.ZipFile(self.source, "w") as z:
            z.writestr("b.bin", b"beta")
            z.writestr("a.bin", b"alpha")
        self.doc = {"schema": 1, "members": [
            {"name": name, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
            for name,data in [("a.bin",b"alpha"),("b.bin",b"beta")]]}
        self.write_manifest()

    def write_manifest(self):
        self.manifest.write_text(json.dumps(self.doc), encoding="utf-8")

    def build(self):
        return build_file(self.source, self.manifest, self.output)

    def test_order_and_receipt(self):
        result = self.build()
        self.assertEqual(self.output.read_bytes(), b"alphabeta")
        self.assertEqual(result["bytes"], 9)
        self.assertEqual(result["sha256"], hashlib.sha256(b"alphabeta").hexdigest())
        self.assertFalse(list(self.root.glob(".bazset-*")))

    def test_wrong_digest_leaves_no_output(self):
        self.doc["members"][0]["sha256"] = "0"*64
        self.write_manifest()
        with self.assertRaises(AssetError): self.build()
        self.assertFalse(self.output.exists())

    def test_no_replace(self):
        self.output.write_bytes(b"existing")
        with self.assertRaises(AssetError): self.build()
        self.assertEqual(self.output.read_bytes(), b"existing")

    def test_duplicate_key(self):
        self.manifest.write_text('{"schema":1,"schema":1,"members":[]}')
        with self.assertRaises(AssetError): load_manifest(self.manifest)

    def test_boolean_schema(self):
        self.doc["schema"] = True
        self.write_manifest()
        with self.assertRaises(AssetError): self.build()

    def test_missing_manifest_member(self):
        self.doc["members"].pop()
        self.write_manifest()
        with self.assertRaises(AssetError): self.build()
        self.assertFalse(self.output.exists())

    def test_publish_failure_cleans_staging(self):
        import os
        method = "rename" if os.name == "nt" else "link"
        with patch("offline_asset_builder.os."+method,side_effect=OSError("synthetic failure")):
            with self.assertRaises(OSError): self.build()
        self.assertFalse(self.output.exists())
        self.assertFalse(list(self.root.glob(".bazset-*")))

    def test_cli_failure_and_success(self):
        args = ["--source", str(self.source), "--manifest", str(self.manifest),
                "--output", str(self.output)]
        self.assertEqual(main(args), 0)
        self.assertEqual(main(args), 1)

if __name__ == "__main__":
    unittest.main()
