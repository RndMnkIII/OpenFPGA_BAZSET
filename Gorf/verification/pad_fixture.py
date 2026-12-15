"""Synthetic Pocket PAD decoder oracle, independent of any game.

Interface: Analogue openFPGA Bus Communication / PAD documentation:
https://www.analogue.co/developer/docs/openfpga/bus-communication

Digital levels follow the supported controller's low 16 key bits. This
fixture deliberately defines a conservative edge policy: reset, attachment,
and controller type changes must not create synthetic press events. A held
button must release before its next press produces an edge. It is an oracle
for future adapter traces, not a hardware simulator or CDC implementation.
"""
from dataclasses import dataclass

BUTTONS = (
    'up', 'down', 'left', 'right', 'a', 'b', 'x', 'y',
    'l1', 'r1', 'l2', 'r2', 'l3', 'r3', 'select', 'start',
)
MASK = 0xFFFF


def supported_device(device_type: int, player: int) -> bool:
    return device_type in (2, 3) or (device_type == 1 and player == 1)


def decode_key(key: int, player: int) -> tuple[int, int]:
    """Return (accepted device type, active-high digital levels)."""
    if not isinstance(key, int) or not 0 <= key <= 0xFFFFFFFF:
        raise ValueError('PAD key must be an unsigned 32-bit integer')
    if not 1 <= player <= 4:
        raise ValueError('player must be 1..4')
    device_type = (key >> 28) & 0xF
    if not supported_device(device_type, player):
        return 0, 0
    return device_type, key & MASK


@dataclass(frozen=True)
class InputSample:
    levels: int = 0
    pressed: int = 0
    released: int = 0
    device_type: int = 0


class PadOracle:
    def __init__(self) -> None:
        self._previous = [(0, 0)] * 4

    def step(self, raw_keys: list[int], reset: bool = False) -> tuple[InputSample, ...]:
        """Consume four *coherently sampled* keys; masks are active-high."""
        if len(raw_keys) != 4:
            raise ValueError('Provide exactly four controller keys')
        decoded = [decode_key(key, player) for player, key in enumerate(raw_keys, 1)]
        if reset:
            self._previous = [(0, 0)] * 4
            return (InputSample(),) * 4
        out = []
        for old, new in zip(self._previous, decoded):
            old_type, old_levels = old
            new_type, new_levels = new
            # Type changes/no-device suppress phantom transition events.
            stable = bool(new_type and old_type == new_type)
            out.append(InputSample(
                new_levels,
                (new_levels & ~old_levels & MASK) if stable else 0,
                (old_levels & ~new_levels & MASK) if stable else 0,
                new_type,
            ))
        self._previous = decoded
        return tuple(out)
