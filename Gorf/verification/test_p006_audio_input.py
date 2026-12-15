"""P006 checker API input contracts and floating-point precision boundaries."""
from dataclasses import replace
import math
import unittest

from pocket_i2s_trace import (
    I2SError, PERIOD_NS, synthesize, validate_i2s,
)


class P006AudioInputTests(unittest.TestCase):
    def test_edge_logic_rejects_noninteger_values(self):
        original = synthesize([(0, 0)])
        for key in ("lrck", "sd"):
            for value in (0.0, 1.0, False, True, "0"):
                with self.subTest(key=key, value=repr(value)):
                    rows = list(original)
                    rows[1] = replace(rows[1], **{key: value})
                    with self.assertRaisesRegex(I2SError, "binary integers"):
                        validate_i2s(rows)

    def test_pcm_rejects_nonsigned_integer_values(self):
        for value in (-32769, 32768, 0.0, 1.5, True, "1"):
            for channel in (0, 1):
                with self.subTest(value=repr(value), channel=channel):
                    pair = [0, 0]
                    pair[channel] = value
                    with self.assertRaisesRegex(I2SError, "16-bit integers"):
                        synthesize([pair])

    def test_pcm_rejects_malformed_frame_arity(self):
        for pair in ((), (1,), (1, 2, 3), None, 1):
            with self.subTest(pair=pair):
                with self.assertRaisesRegex(I2SError, "exactly two samples"):
                    synthesize([pair])

    def test_exact_zero_tolerances_accept_ideal_float_captures(self):
        for n in (1, 2, 16, 257):
            with self.subTest(frames=n):
                samples = [(0, -1)] * n
                rows = synthesize(samples)
                self.assertEqual(validate_i2s(rows, period_tolerance=0,
                                              rate_tolerance=0), samples)

    def test_zero_period_tolerance_rejects_resolvable_error(self):
        rows = synthesize([(0, 0)])
        # A deviation ~1000 timestamp ULPs is far beyond rounding slack.
        edge = rows[8]
        rows[8] = replace(edge, time_ns=edge.time_ns + 1000*math.ulp(edge.time_ns))
        with self.assertRaisesRegex(I2SError, "period"):
            validate_i2s(rows, period_tolerance=0)

    def test_zero_rate_tolerance_rejects_resolvable_drift(self):
        rows = synthesize([(0, 0)] * 8)
        rows = [replace(e, time_ns=e.time_ns / 1.000000001) for e in rows]
        with self.assertRaisesRegex(I2SError, "mean sample rate"):
            validate_i2s(rows, rate_tolerance=0)

    def test_zero_tolerances_accept_shifted_ideal_capture(self):
        rows = synthesize([(1234, -9876)])
        # Positive capture origin, with offset far above the serial period.
        rows = [replace(e, time_ns=1_000_000 + i*PERIOD_NS)
                for i, e in enumerate(rows)]
        self.assertEqual(validate_i2s(rows, period_tolerance=0, rate_tolerance=0),
                         [(1234, -9876)])

    def test_nonpositive_period_never_accepted_with_roundoff(self):
        rows = synthesize([(0, 0)])
        rows[1] = replace(rows[1], time_ns=rows[0].time_ns)
        with self.assertRaisesRegex(I2SError, "period must be finite and positive"):
            validate_i2s(rows, period_tolerance=0.999999999)


if __name__ == "__main__":
    unittest.main()
