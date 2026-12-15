import unittest
from pad_fixture import BUTTONS, MASK, InputSample, PadOracle, decode_key


def raw(device_type, buttons=0, unused=0):
    return (device_type << 28) | (unused << 16) | buttons


class PadFixtureTests(unittest.TestCase):
    def test_all_independent_digital_inputs(self):
        for device in (1, 2, 3):
            for bit, name in enumerate(BUTTONS):
                with self.subTest(device=device, button=name):
                    self.assertEqual(decode_key(raw(device, 1 << bit), 1), (device, 1 << bit))

    def test_type_filtering_all_players(self):
        for player in range(1, 5):
            for kind in range(16):
                accepted = kind in (2, 3) or (kind == 1 and player == 1)
                self.assertEqual(decode_key(raw(kind, MASK, 0xFFF), player),
                                 (kind, MASK) if accepted else (0, 0))

    def test_unused_bits_are_ignored(self):
        self.assertEqual(decode_key(raw(3, 0x1234, 0xFFF), 1), (3, 0x1234))

    def test_press_hold_release(self):
        o = PadOracle()
        self.assertEqual(o.step([raw(1), 0, 0, 0])[0], InputSample(device_type=1))
        key = raw(1, (1 << 4) | (1 << 14))
        self.assertEqual(o.step([key, 0, 0, 0])[0].pressed, key & MASK)
        self.assertEqual(o.step([key, 0, 0, 0])[0].pressed, 0)
        self.assertEqual(o.step([raw(1), 0, 0, 0])[0].released, key & MASK)

    def test_reset_held_button_no_phantom_press(self):
        o = PadOracle()
        held = raw(1, 1 << 15)
        self.assertEqual(o.step([held, 0, 0, 0], reset=True), (InputSample(),) * 4)
        self.assertEqual(o.step([held, 0, 0, 0])[0].pressed, 0)
        self.assertEqual(o.step([held, 0, 0, 0])[0].levels, 1 << 15)
        o.step([raw(1), 0, 0, 0])
        self.assertEqual(o.step([held, 0, 0, 0])[0].pressed, 1 << 15)

    def test_unplug_and_reconnect_no_phantom_press(self):
        o = PadOracle()
        o.step([raw(2), 0, 0, 0])
        o.step([raw(2, 1), 0, 0, 0])
        self.assertEqual(o.step([raw(0, MASK), 0, 0, 0])[0], InputSample())
        self.assertEqual(o.step([raw(3, MASK), 0, 0, 0])[0].pressed, 0)
        self.assertEqual(o.step([raw(4, MASK), 0, 0, 0])[0], InputSample())

    def test_controller_type_change_no_phantom_press(self):
        o = PadOracle()
        o.step([raw(1), 0, 0, 0])
        result = o.step([raw(2, 0x4000), 0, 0, 0])[0]
        self.assertEqual(result, InputSample(levels=0x4000, device_type=2))

    def test_four_player_independence(self):
        o = PadOracle()
        o.step([raw(1), raw(2), raw(3), raw(2)])
        keys = [raw(1, 1), raw(2, 2), raw(3, 4), raw(2, 8)]
        self.assertEqual([s.pressed for s in o.step(keys)], [1, 2, 4, 8])
        keys[1] = raw(2)
        self.assertEqual([s.released for s in o.step(keys)], [0, 2, 0, 0])

    def test_invalid_arguments(self):
        for bad in (-1, 1 << 32, 1.2):
            with self.assertRaises(ValueError):
                decode_key(bad, 1)
        with self.assertRaises(ValueError):
            decode_key(0, 0)
        with self.assertRaises(ValueError):
            PadOracle().step([0])


if __name__ == '__main__':
    unittest.main()
