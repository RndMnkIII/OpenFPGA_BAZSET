import json
from pathlib import Path
import tempfile
import unittest
from zipfile import ZipFile, ZIP_DEFLATED
from check_pocket_zip import validate


class PocketZipTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.path = Path(self.tmp.name)/"synthetic.zip"
        self.prefix = "Cores/example.Synthetic/"
        self.files = {}
        def meta(name, **kw):
            self.files[self.prefix+name+".json"] = json.dumps({name:{"magic":"APF_VER_1",**kw}})
        meta("core", metadata={"author":"example","shortname":"Synthetic","description":"Synthetic fixture","url":"https://example.org","platform_ids":["fixture"],"version":"0.0.1","date_release":"2026-12-10"}, framework={"target_product":"Analogue Pocket","version_required":"1.1","hardware":{"cartridge_adapter":-1}}, cores=[{"id":0,"filename":"bitstream.rbf_r"}])
        meta("data",data_slots=[{"name":"User data","id":1,"required":True,"parameters":"0x08","filename":"fixture.rom","extensions":["rom"],"size_exact":16,"address":0}])
        meta("video",scaler_modes=[{"width":320,"height":240,"aspect_w":4,"aspect_h":3,"rotation":0}])
        for name in ["input","interact","audio","variants"]:
            meta(name)
        self.files[self.prefix+"bitstream.rbf_r"] = b"not-an-actual-bitstream"
        self.files[self.prefix+"icon.bin"] = bytes(2592)
        self.files["Platforms/fixture.json"] = json.dumps({"platform":{"name":"Synthetic","category":"Test","manufacturer":"Example","year":2026}})
    def make(self):
        with ZipFile(self.path,"w",ZIP_DEFLATED) as z:
            for name,value in self.files.items():
                z.writestr(name,value)
        return validate(self.path)[0]
    def test_clean_synthetic_metadata(self):
        self.assertEqual(self.make(),[])
    def test_payload_rejected(self):
        self.files["Assets/fixture/common/fixture.rom"]=b"synthetic"
        self.assertTrue(any("payload" in x for x in self.make()))
    def test_missing_bitstream_rejected(self):
        del self.files[self.prefix+"bitstream.rbf_r"]
        self.assertTrue(any("missing/empty bitstream" in x for x in self.make()))
    def test_inconsistent_extension_rejected(self):
        key=self.prefix+"data.json"
        obj=json.loads(self.files[key])
        obj["data"]["data_slots"][0]["extensions"]=["bin"]
        self.files[key]=json.dumps(obj)
        self.assertTrue(any("filename/extension mismatch" in x for x in self.make()))
    def test_duplicate_slot_rejected(self):
        key=self.prefix+"data.json"
        obj=json.loads(self.files[key])
        obj["data"]["data_slots"].append(obj["data"]["data_slots"][0])
        self.files[key]=json.dumps(obj)
        self.assertTrue(any("duplicate data slot ID" in x for x in self.make()))
    def test_unsafe_path_rejected(self):
        self.files["Assets/../payload.bin"]=b""
        self.assertTrue(any("unsafe archive member" in x for x in self.make()))
    def test_wrapper_zip_rejected(self):
        self.files["rom_builder.py"]=b""
        self.assertTrue(any("unexpected install archive root" in x for x in self.make()))
    def test_magic_rejected(self):
        key=self.prefix+"audio.json"
        self.files[key]='{"audio":{"magic":"bad"}}'
        self.assertTrue(any("expected APF_VER_1" in x for x in self.make()))

if __name__=="__main__":
    unittest.main()
