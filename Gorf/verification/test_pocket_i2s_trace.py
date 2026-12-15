"""Unit tests for generic Pocket I2S qualification."""
from dataclasses import replace
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from pocket_i2s_trace import (
    Edge, I2SError, PERIOD_NS, read_csv, synthesize, validate_i2s, write_csv,
)


class PocketI2STests(unittest.TestCase):
    def setUp(self):
        self.samples = [(0, 0), (32767, -32768), (-1, 1), (0x5555, -0x5556)]
        self.edges = synthesize(self.samples)

    def test_signed_stereo(self):
        self.assertEqual(validate_i2s(self.edges, expected=self.samples), self.samples)

    def test_csv_roundtrip(self):
        with TemporaryDirectory() as directory:
            path = Path(directory) / "synthetic.csv"
            write_csv(path, self.edges)
            self.assertEqual(validate_i2s(read_csv(path)), self.samples)

    def test_truncated_capture(self):
        with self.assertRaisesRegex(I2SError, "whole 64-edge"):
            validate_i2s(self.edges[:-1])

    def test_lrck_wrong(self):
        rows = list(self.edges)
        rows[32] = replace(rows[32], lrck=0)
        with self.assertRaisesRegex(I2SError, "LRCK"):
            validate_i2s(rows)

    def test_nonzero_padding(self):
        rows = list(self.edges)
        rows[17] = replace(rows[17], sd=1)
        with self.assertRaisesRegex(I2SError, "padding"):
            validate_i2s(rows)

    def test_msb_delay_error(self):
        rows = list(self.edges)
        # Shift the known negative right sample's MSB into boundary padding.
        rows[96] = replace(rows[96], sd=1)
        rows[97] = replace(rows[97], sd=0)
        with self.assertRaisesRegex(I2SError, "padding"):
            validate_i2s(rows)

    def test_data_mismatch(self):
        rows = list(self.edges)
        rows[16] = replace(rows[16], sd=1)
        with self.assertRaisesRegex(I2SError, "decoded"):
            validate_i2s(rows, expected=self.samples)

    def test_wrong_clock(self):
        rows = [replace(e, time_ns=e.time_ns * 1.01) for e in self.edges]
        with self.assertRaisesRegex(I2SError, "mean sample rate"):
            validate_i2s(rows)

    def test_jitter_outlier(self):
        rows = list(self.edges)
        rows[2] = replace(rows[2], time_ns=rows[2].time_ns + PERIOD_NS * 0.1)
        with self.assertRaisesRegex(I2SError, "period"):
            validate_i2s(rows)

    def test_non_binary(self):
        rows = list(self.edges)
        rows[12] = Edge(rows[12].time_ns, 0, 2)
        with self.assertRaisesRegex(I2SError, "binary"):
            validate_i2s(rows)


if __name__ == "__main__":
    unittest.main()
