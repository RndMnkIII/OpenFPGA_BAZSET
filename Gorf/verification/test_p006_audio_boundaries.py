"""P006 synthetic-only I2S qualification boundaries, no external game data."""
from dataclasses import replace
import math
import unittest

from pocket_i2s_trace import (
    Edge, I2SError, PERIOD_NS, synthesize, validate_i2s,
)


class P006AudioBoundaries(unittest.TestCase):
    def setUp(self):
        self.samples = [(-32768, 32767), (1, -1), (0x1234, -0x5678)]
        self.rows = synthesize(self.samples)

    def test_hand_coded_single_frame(self):
        # Direct wire fixture, independent of the synthesize() implementation.
        # Left -32767 = 0x8001; right +32766 = 0x7ffe.
        wire = "0" + "1000000000000001" + "0"*15
        wire += "0" + "0111111111111110" + "0"*15
        edges = [Edge(PERIOD_NS * index, int(index >= 32), int(bit))
                 for index, bit in enumerate(wire)]
        self.assertEqual(validate_i2s(edges), [(-32767, 32766)])

    def test_every_pcm_bit_and_channel(self):
        # One set bit walks from LSB to sign bit; each right sample is its
        # signed-16-bit complement. Covers all payload positions on both slots.
        signed = lambda n: n if n < 0x8000 else n - 0x10000
        samples = [(signed(1 << b), signed(0xFFFF ^ (1 << b)))
                   for b in range(16)]
        self.assertEqual(validate_i2s(synthesize(samples)), samples)

    def test_alternating_bounded_jitter(self):
        # Alternating long/short intervals remain under the 2% local tolerance;
        # no cumulative drift. A large origin demonstrates time-offset safety.
        rows = [
            replace(row, time_ns=1_000_000.0 + i * PERIOD_NS +
                    (0.019 * PERIOD_NS if i % 2 else 0))
            for i, row in enumerate(self.rows)
        ]
        self.assertEqual(validate_i2s(rows, expected=self.samples), self.samples)

    def test_rate_near_tolerance_accepted(self):
        # +0.09% sample-rate error stays inside the 0.1% mean-rate contract.
        rows = [replace(row, time_ns=row.time_ns / 1.0009)
                for row in self.rows]
        self.assertEqual(validate_i2s(rows), self.samples)

    def test_rate_beyond_tolerance_rejected(self):
        # +0.11% sample-rate error remains far under the 2% local jitter limit.
        rows = [replace(row, time_ns=row.time_ns / 1.0011)
                for row in self.rows]
        with self.assertRaisesRegex(I2SError, "mean sample rate"):
            validate_i2s(rows)

    def test_invalid_timestamps(self):
        for value in (math.nan, math.inf, -math.inf):
            with self.subTest(value=value):
                rows = self.rows.copy()
                rows[17] = replace(rows[17], time_ns=value)
                with self.assertRaisesRegex(I2SError, "non-finite"):
                    validate_i2s(rows)

    def test_duplicate_and_reversed_edges(self):
        for value in (self.rows[16].time_ns, self.rows[15].time_ns):
            with self.subTest(value=value):
                rows = self.rows.copy()
                rows[17] = replace(rows[17], time_ns=value)
                with self.assertRaisesRegex(I2SError, "period"):
                    validate_i2s(rows)

    def test_padding_opt_out_only_mutes_padding_rule(self):
        rows = self.rows.copy()
        # Both kinds of padding: prior channel tail, and post-data padding.
        for index in (0, 17, 31, 32, 49, 63):
            rows[index] = replace(rows[index], sd=1)
        with self.assertRaisesRegex(I2SError, "padding"):
            validate_i2s(rows)
        self.assertEqual(validate_i2s(rows, zero_padding=False), self.samples)
        # Data checking remains enforced in the relaxed padding mode.
        rows[16] = replace(rows[16], sd=1)
        with self.assertRaisesRegex(I2SError, "decoded"):
            validate_i2s(rows, zero_padding=False, expected=self.samples)

    def test_expected_frame_count_mismatch(self):
        # Full missing stereo frame otherwise looks like a valid capture.
        with self.assertRaisesRegex(I2SError, "decoded 2 frames, expected 3"):
            validate_i2s(self.rows[:-64], expected=self.samples)

    def test_empty_capture(self):
        with self.assertRaisesRegex(I2SError, "whole 64-edge"):
            validate_i2s([])

    def test_invalid_tolerances(self):
        for key in ("period_tolerance", "rate_tolerance"):
            for value in (-0.01, 1.0, math.nan, math.inf):
                with self.subTest(key=key, value=value):
                    with self.assertRaisesRegex(I2SError, "timing tolerances"):
                        validate_i2s(self.rows, **{key: value})

    def test_last_lrck_sample_in_slot(self):
        rows = self.rows.copy()
        rows[31] = replace(rows[31], lrck=1)
        with self.assertRaisesRegex(I2SError, "LRCK"):
            validate_i2s(rows)


if __name__ == "__main__":
    unittest.main()
