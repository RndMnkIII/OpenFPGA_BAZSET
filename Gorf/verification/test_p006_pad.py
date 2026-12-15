"""Generic PAD oracle contract regressions; no game code or assets.

These are coherent-sample-level tests, not hardware/controller debouncing or
clock-domain crossing qualification. No physical hot-swap identity exists in
the fixture beyond observed device type and presence.
"""
import unittest

from pad_fixture import InputSample, MASK, PadOracle


def raw(device_type, levels=0, unused=0):
    return (device_type << 28) | (unused << 16) | levels


class P006PadBoundaryTests(unittest.TestCase):
    def test_all_sixteen_bits_complement_and_simultaneous_edges(self):
        oracle = PadOracle()
        old = 0xAAAA
        new = 0x5555
        oracle.step([raw(2, old)] * 4)
        self.assertEqual(
            oracle.step([raw(2, new)] * 4),
            (InputSample(new, new, old, 2),) * 4,
        )
        self.assertEqual(
            oracle.step([raw(2, old)] * 4),
            (InputSample(old, old, new, 2),) * 4,
        )

    def test_every_type_pair_for_each_player(self):
        """Exercise every device transition, not just representative cases."""
        old_levels, new_levels = 0xA5A5, 0x5A5A
        for player in range(4):
            allowed = {1, 2, 3} if player == 0 else {2, 3}
            for old_type in range(16):
                for new_type in range(16):
                    with self.subTest(player=player + 1, old=old_type, new=new_type):
                        oracle = PadOracle()
                        initial = [0] * 4
                        initial[player] = raw(old_type, old_levels, 0xFFF)
                        self.assertEqual(oracle.step(initial)[player].pressed, 0)
                        keys = [0] * 4
                        keys[player] = raw(new_type, new_levels, 0x012)
                        sample = oracle.step(keys)[player]
                        if new_type not in allowed:
                            expected = InputSample()
                        elif old_type == new_type:
                            expected = InputSample(new_levels, new_levels, old_levels, new_type)
                        else:
                            expected = InputSample(levels=new_levels, device_type=new_type)
                        self.assertEqual(sample, expected)

    def test_unused_fields_change_without_digital_edge(self):
        oracle = PadOracle()
        types = [1, 2, 3, 2]
        levels = [0xFFFF, 0xA55A, 0x0001, 0x8000]
        oracle.step([raw(t, l) for t, l in zip(types, levels)])
        for unused in [1, 0x800, 0x555, 0xAAA, 0xFFF, 0]:
            expected = tuple(InputSample(levels=l, device_type=t) for t, l in zip(types, levels))
            self.assertEqual(oracle.step([raw(t, l, unused) for t, l in zip(types, levels)]), expected)

    def test_reset_mid_activity_rearms_only_released_bits(self):
        oracle = PadOracle()
        types = [1, 2, 3, 2]
        held = [0x8001, 0x4002, 0x2004, 0x1008]
        post_reset = [0x0001, 0x0002, 0x0004, 0x0008]
        keys = lambda levels: [raw(t, l) for t, l in zip(types, levels)]
        oracle.step(keys([0] * 4))
        self.assertEqual([s.pressed for s in oracle.step(keys(held))], held)
        for _ in range(3):
            self.assertEqual(oracle.step(keys(held), reset=True), (InputSample(),) * 4)
        self.assertEqual([s.pressed for s in oracle.step(keys(held))], [0] * 4)
        self.assertEqual([s.released for s in oracle.step(keys(post_reset))],
                         [h ^ p for h, p in zip(held, post_reset)])
        self.assertEqual([s.pressed for s in oracle.step(keys(held))],
                         [h ^ p for h, p in zip(held, post_reset)])

    def test_invalid_sample_is_atomic(self):
        oracle = PadOracle()
        previous = [raw(2, 0x0001), raw(3, 0x0002), raw(2, 0x0004), raw(3, 0x0008)]
        oracle.step(previous)
        valid = [raw(2, 0x1000), raw(3, 0x2000), raw(2, 0x4000), raw(3, 0x8000)]
        for player, bad_key in [(3, -1), (1, 1 << 32), (2, 0.5)]:
            malformed = valid.copy()
            malformed[player] = bad_key
            with self.subTest(player=player, bad_key=bad_key):
                with self.assertRaises(ValueError):
                    oracle.step(malformed)
        for wrong_count in ([], valid[:3], valid + [0]):
            with self.assertRaises(ValueError):
                oracle.step(wrong_count)
        samples = oracle.step(valid)
        self.assertEqual([s.pressed for s in samples], [0x1000, 0x2000, 0x4000, 0x8000])
        self.assertEqual([s.released for s in samples], [1, 2, 4, 8])

    def test_hotplug_does_not_mask_other_players(self):
        oracle = PadOracle()
        oracle.step([raw(1, MASK), raw(2, 1), raw(3, 2), raw(2, 4)])
        unplug = oracle.step([0, raw(2, 8), raw(3, 2), raw(2, 4)])
        self.assertEqual(unplug[0], InputSample())
        self.assertEqual(unplug[1], InputSample(8, 8, 1, 2))
        self.assertEqual(unplug[2], InputSample(2, 0, 0, 3))
        self.assertEqual(unplug[3], InputSample(4, 0, 0, 2))
        reconnect = oracle.step([raw(1, MASK), raw(2, 8), raw(3, 0), raw(2, 8)])
        self.assertEqual(reconnect[0], InputSample(MASK, 0, 0, 1))
        self.assertEqual(reconnect[1], InputSample(8, 0, 0, 2))
        self.assertEqual(reconnect[2], InputSample(0, 0, 2, 3))
        self.assertEqual(reconnect[3], InputSample(8, 8, 4, 2))

    def test_each_coherent_transition_is_visible_no_debounce_assumption(self):
        oracle = PadOracle()
        oracle.step([raw(2)] * 4)
        for cycle in range(64):
            expected = InputSample(1, 1, 0, 2) if cycle % 2 == 0 else InputSample(0, 0, 1, 2)
            level = 1 if cycle % 2 == 0 else 0
            self.assertEqual(oracle.step([raw(2, level)] * 4), (expected,) * 4)


if __name__ == "__main__":
    unittest.main()
