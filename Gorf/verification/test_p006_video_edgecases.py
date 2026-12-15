"""P006 additional synthetic APF progressive-video edge-case regressions.

No game data or board-specific timings. Run as an explicit unittest module, or
install as test_p006_video_edgecases.py beside apf_video_trace.py for discovery.
"""

import io
import unittest
from dataclasses import replace

from apf_video_trace import Sample, TraceError, read_csv, validate


# 16x16 generated pattern plus synthetic blanking. The frame has 25,600
# clock periods, allowing both 47 Hz and 61 Hz at >= 1 MHz pixel clock.
HTOTAL = 64
FRAME = HTOTAL * 400
HZ = FRAME * 60
HEADER = "cycle,vs,hs,de,skip,rgb\n"


def synthetic_frame_lengths(periods, *, origin=0):
    """Yield one or more frames of varying lengths, plus final VS pulse."""
    cycle = origin
    for period in periods:
        for offset in range(period):
            y, x = divmod(offset, HTOTAL)
            if offset == 0:
                yield Sample(cycle, vs=1)
            elif x == 0:
                yield Sample(cycle, hs=1)
            elif 1 <= y <= 16 and 2 <= x < 18:
                # Include both endpoints of the legal RGB interval.
                yield Sample(cycle, de=1, rgb=0xFFFFFF if x % 2 else 0)
            else:
                yield Sample(cycle)
            cycle += 1
    yield Sample(cycle, vs=1)


def mutated(index, **fields):
    for s in synthetic_frame_lengths([FRAME]):
        yield replace(s, **fields) if s.cycle == index else s


class VideoEdgeCases(unittest.TestCase):
    def check_trace(self, trace, hz=HZ, rotation=0):
        return validate(trace, 16, 16, hz, rotation)

    def assert_mutation_error(self, idx, pattern, **fields):
        with self.assertRaisesRegex(TraceError, pattern):
            self.check_trace(mutated(idx, **fields))

    def test_nonzero_capture_origin_and_reverse_rotation(self):
        result = self.check_trace(
            synthetic_frame_lengths([FRAME], origin=123456), rotation=270
        )
        self.assertEqual(result["frames"], 1)
        self.assertEqual(result["rotation"], 270)
        self.assertEqual((result["width"], result["height"]), (16, 16))
        self.assertEqual(result["min_refresh_hz"], 60)

    def test_variable_frame_periods(self):
        extra_blank_line_period = FRAME + HTOTAL
        result = self.check_trace(
            synthetic_frame_lengths([FRAME, extra_blank_line_period, FRAME])
        )
        self.assertEqual(result["frames"], 3)
        self.assertEqual(result["min_refresh_hz"], HZ / extra_blank_line_period)
        self.assertEqual(result["max_refresh_hz"], 60)

    def test_exact_refresh_endpoints(self):
        for rate in (47, 61):
            with self.subTest(hz=rate):
                result = self.check_trace(
                    synthetic_frame_lengths([FRAME]), hz=FRAME * rate
                )
                self.assertEqual(result["min_refresh_hz"], rate)
                self.assertEqual(result["max_refresh_hz"], rate)

    def test_refresh_outside_each_endpoint(self):
        for rate in (46.999, 61.001):
            with self.subTest(hz=rate), self.assertRaisesRegex(
                TraceError, "refresh"
            ):
                self.check_trace(synthetic_frame_lengths([FRAME]), hz=FRAME * rate)

    def test_empty_or_no_complete_frame(self):
        for trace in ([], [Sample(0, vs=1)]):
            with self.subTest(trace=trace), self.assertRaisesRegex(
                TraceError, "complete frame"
            ):
                self.check_trace(trace)

    def test_missing_initial_vs(self):
        with self.assertRaisesRegex(TraceError, "start at VS"):
            self.check_trace([Sample(0)])

    def test_negative_cycle(self):
        self.assert_mutation_error(0, "nonnegative", cycle=-1)

    def test_control_fields_not_binary(self):
        for name in ("vs", "hs", "de", "skip"):
            with self.subTest(field=name):
                self.assert_mutation_error(4, "control bits", **{name: 2})

    def test_out_of_range_rgb(self):
        for rgb in (-1, 0x1000000):
            with self.subTest(rgb=rgb):
                self.assert_mutation_error(HTOTAL + 2, "24-bit", rgb=rgb)

    def test_sync_active_overlaps(self):
        self.assert_mutation_error(0, "cannot overlap", hs=1)
        self.assert_mutation_error(HTOTAL + 2, "cannot overlap", hs=1)

    def test_active_with_no_hs(self):
        self.assert_mutation_error(10, "missing HS", de=1)

    def test_missing_blank_between_de_and_hs(self):
        self.assert_mutation_error(HTOTAL + 18, "missing idle clock", hs=1)

    def test_missing_blank_between_de_and_vs(self):
        self.assert_mutation_error(
            HTOTAL + 18, "VS follows active pixels", vs=1
        )

    def test_geometry_and_clock_out_of_bounds(self):
        bad_geometries = ((15, 16), (801, 16), (16, 15), (16, 721))
        for width, height in bad_geometries:
            with self.subTest(width=width, height=height), self.assertRaisesRegex(
                TraceError, "resolution"
            ):
                validate([], width, height, HZ)
        for hz in (999999, 50000001, float("nan"), float("inf")):
            with self.subTest(hz=hz), self.assertRaisesRegex(
                TraceError, "pixel clock"
            ):
                self.check_trace([], hz=hz)

    def test_csv_wrong_headers(self):
        for header in (
            "",
            "vs,cycle,hs,de,skip,rgb\n",
            "cycle,vs,hs,de,skip,rgb,extra\n",
            "cycle,vs,hs,de,skip\n",
        ):
            with self.subTest(header=header), self.assertRaisesRegex(
                TraceError, "expected CSV columns"
            ):
                list(read_csv(io.StringIO(header)))

    def test_csv_malformed_rows_report_row_number(self):
        for row in (
            "0,1,0,0,0\n",
            "0,1,0,0,0,0,extra\n",
            "0,1,0,0,0,garbage\n",
            "0,1,0,0,0,\n",
        ):
            with self.subTest(row=row), self.assertRaisesRegex(
                TraceError, "CSV row 2: malformed numeric sample"
            ):
                list(read_csv(io.StringIO(HEADER + row)))


if __name__ == "__main__":
    unittest.main()
