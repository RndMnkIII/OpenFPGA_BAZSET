import io
import unittest
from dataclasses import replace

from apf_video_trace import Sample, TraceError, read_csv, validate


# Tiny synthetic progressive frame with many blank rows. No game ROM or data.
HTOTAL, VTOTAL = 64, 270
FRAME = HTOTAL * VTOTAL
HZ = FRAME * 60


def generate(*, frames=1, skip=False):
    for i in range(FRAME * frames + 1):
        frame_i = i % FRAME
        y, x = divmod(frame_i, HTOTAL)
        if frame_i == 0:
            yield Sample(i, vs=1)
        elif x == 0:
            yield Sample(i, hs=1)
        elif 1 <= y <= 16 and 2 <= x < (34 if skip else 18):
            yield Sample(i, de=1, skip=int(skip and x % 2 == 1),
                         rgb=0x204080)
        else:
            yield Sample(i)


class TestVideo(unittest.TestCase):
    def verify(self, records, hz=HZ, rotation=0):
        return validate(records, 16, 16, hz, rotation)

    def bad_mutation(self, i, message, **kwargs):
        samples = list(generate())
        samples[i] = replace(samples[i], **kwargs)
        with self.assertRaisesRegex(TraceError, message):
            self.verify(samples)

    def test_clean(self):
        result = self.verify(generate(frames=2), rotation=90)
        self.assertEqual(result["frames"], 2)
        self.assertEqual(result["min_refresh_hz"], 60)

    def test_pixel_skip(self):
        self.assertEqual(self.verify(generate(skip=True))["frames"], 1)

    def test_missing_frame_end(self):
        with self.assertRaisesRegex(TraceError, "complete frame"):
            self.verify(list(generate())[:-1])

    def test_bad_refresh(self):
        with self.assertRaisesRegex(TraceError, "refresh"):
            self.verify(generate(), hz=HZ * 1.1)

    def test_bad_rotation(self):
        with self.assertRaisesRegex(TraceError, "rotation"):
            self.verify(generate(), rotation=45)

    def test_invalid_rotated_width(self):
        with self.assertRaisesRegex(TraceError, "rotated source width"):
            validate([], 800, 16, HZ, 90)

    def test_hs_too_close(self):
        self.bad_mutation(2, "less than 3", hs=1)

    def test_missing_hs_idle(self):
        self.bad_mutation(HTOTAL + 1, "idle clock", de=1)

    def test_split_de(self):
        self.bad_mutation(HTOTAL + 8, "DE reasserted", de=0, rgb=0)

    def test_bad_rgb(self):
        self.bad_mutation(4, "nonzero RGB", rgb=1)

    def test_bad_skip(self):
        self.bad_mutation(4, "SKIP", skip=1)

    def test_wrong_width(self):
        self.bad_mutation(HTOTAL + 2, "line width", skip=1)

    def test_wrong_height(self):
        samples = [replace(s, de=0, skip=0, rgb=0)
                   if 16 * HTOTAL <= s.cycle < 17 * HTOTAL else s
                   for s in generate()]
        with self.assertRaisesRegex(TraceError, "frame height"):
            self.verify(samples)

    def test_bad_cycle(self):
        self.bad_mutation(4, "contiguous", cycle=5)

    def test_wide_vs(self):
        self.bad_mutation(1, "VS pulse", vs=1)

    def test_wide_hs(self):
        self.bad_mutation(HTOTAL + 1, "HS pulse", hs=1)

    def test_csv(self):
        records = list(read_csv(io.StringIO(
            "cycle,vs,hs,de,skip,rgb\n0,1,0,0,0,0\n1,0,0,1,0,0xabcdef\n")))
        self.assertEqual(records[1].rgb, 0xABCDEF)


if __name__ == "__main__":
    unittest.main()
