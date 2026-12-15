"""P006 decimal-padded video CSV and existing audio CSV compatibility checks."""
import io
import tempfile
import unittest
from pathlib import Path

from apf_video_trace import Sample, TraceError, read_csv
from pocket_i2s_trace import Edge, read_csv as read_audio_csv

HEADER = "cycle,vs,hs,de,skip,rgb\n"


class PaddedCsvTests(unittest.TestCase):
    def test_padded_video_decimal_values(self):
        records = list(read_csv(io.StringIO(
            HEADER +
            "00001234,01,00,00,00,00000000\n" +
            "00001235,00,00,01,00,00000015\n"
        )))
        self.assertEqual(records, [Sample(1234, vs=1),
                                   Sample(1235, de=1, rgb=15)])

    def test_padded_video_values_stay_decimal(self):
        # Legacy octal interpretation would turn 00000010 into decimal 8.
        records = list(read_csv(io.StringIO(
            HEADER + "00000100,0,0,1,0,00000010\n"
        )))
        self.assertEqual(records, [Sample(100, de=1, rgb=10)])

    def test_prefixed_hex_still_accepted(self):
        records = list(read_csv(io.StringIO(
            HEADER + "00001,0,0,1,0,0X0000AB\n"
        )))
        self.assertEqual(records, [Sample(1, de=1, rgb=0xAB)])

    def test_previous_prefixed_integer_formats_remain_accepted(self):
        records = list(read_csv(io.StringIO(
            HEADER + "0o10,0,0,1,0,0b1010\n"
        )))
        self.assertEqual(records, [Sample(8, de=1, rgb=10)])

    def test_malformed_video_fields_still_rejected(self):
        for field in ("00012x", "0xnothex", "", "00.1"):
            with self.subTest(field=field), self.assertRaisesRegex(
                TraceError, "CSV row 2: malformed numeric sample"
            ):
                list(read_csv(io.StringIO(HEADER + f"1,0,0,1,0,{field}\n")))

    def test_audio_already_accepts_zero_padding(self):
        with tempfile.TemporaryDirectory() as dirname:
            file = Path(dirname) / "audio.csv"
            file.write_text(
                "time_ns,lrck,sd\n00000123.50,00,01\n",
                encoding="utf-8"
            )
            self.assertEqual(read_audio_csv(file), [Edge(123.5, 0, 1)])


if __name__ == "__main__":
    unittest.main()
