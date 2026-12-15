"""P006 generic offline asset-builder boundary regressions (synthetic only)."""
from contextlib import redirect_stderr, redirect_stdout
import hashlib
import io
import json
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

from asset_manifest import Asset, AssetError, validate_and_build
from offline_asset_builder import build_file, load_manifest, main

class P006AssetBoundaryTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.source = self.root / "source.zip"
        self.manifest = self.root / "manifest.json"
        self.output = self.root / "built.bin"
        self.data = b"synthetic fixture\x12" * 16
        self.manifest.write_text(json.dumps({"schema":1, "members":[
            {"name":"a.bin","size":len(self.data),
             "sha256":hashlib.sha256(self.data).hexdigest()}]}),
            encoding="utf-8")
        with zipfile.ZipFile(self.source,"w",zipfile.ZIP_DEFLATED) as z:
            z.writestr("a.bin",self.data)

    def check_clean_rejection(self):
        args = ["--source", str(self.source), "--manifest", str(self.manifest),
                "--output", str(self.output)]
        with redirect_stdout(io.StringIO()), redirect_stderr(io.StringIO()) as err:
            result=main(args)
        self.assertEqual(result,1)
        self.assertIn("Asset build failed:",err.getvalue())
        self.assertNotIn("Traceback",err.getvalue())
        self.assertFalse(self.output.exists())
        self.assertFalse(list(self.root.glob(".bazset-*")))

    def test_json_depth_limit_clean_rejection(self):
        # Ordinary invalid manifest; bounded bytes alone does not bound nesting.
        depth=sys.getrecursionlimit()+100
        self.manifest.write_text("["*depth+"0"+"]"*depth,encoding="utf-8")
        self.check_clean_rejection()

    def test_json_integer_limit_clean_rejection(self):
        limit=getattr(sys,"get_int_max_str_digits",lambda:0)()
        if not limit or limit>=250000:
            self.skipTest("Python's integer-text limit unavailable/disabled")
        self.manifest.write_text("1"*(limit+1),encoding="utf-8")
        self.check_clean_rejection()

    def test_corrupt_deflate_clean_rejection(self):
        data=bytearray(self.source.read_bytes())
        name_len,extra_len=struct.unpack_from("<HH",data,26)
        # Corrupt the first compressed byte of our own synthetic archive.
        data[30+name_len+extra_len]=7
        self.source.write_bytes(data)
        self.check_clean_rejection()

    def test_invalid_zip_name_encoding_clean_rejection(self):
        # Corrupt a Unicode member-name encoding in a temporary synthetic ZIP.
        with zipfile.ZipFile(self.source,"w") as z:
            z.writestr("é.bin",self.data)
        data=self.source.read_bytes().replace("é".encode("utf-8"),b"\xff\xfe")
        self.source.write_bytes(data)
        self.check_clean_rejection()

    def test_manifest_size_bound_before_decode(self):
        with patch("offline_asset_builder.MAX_MANIFEST",4):
            self.check_clean_rejection()

    def test_archive_size_bound_before_decode(self):
        with patch("offline_asset_builder.MAX_ARCHIVE",4):
            self.check_clean_rejection()

    def test_truncated_archive_clean_rejection(self):
        self.source.write_bytes(self.source.read_bytes()[:10])
        self.check_clean_rejection()

    def test_publication_race_keeps_winner_and_cleans_temp(self):
        import os
        method="rename" if os.name=="nt" else "link"
        def competing_publish(src,dst):
            Path(dst).write_bytes(b"other writer")
            raise FileExistsError("output created concurrently")
        with patch("offline_asset_builder.os."+method,side_effect=competing_publish):
            with self.assertRaises(FileExistsError):
                build_file(self.source,self.manifest,self.output)
        self.assertEqual(self.output.read_bytes(),b"other writer")
        self.assertFalse(list(self.root.glob(".bazset-*")))

if __name__=="__main__":
    unittest.main()
