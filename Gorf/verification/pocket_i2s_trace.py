"""Synthetic, game-independent checker for Analogue Pocket I2S samples.

CSV columns: time_ns,lrck,sd. Each row is a sample taken on the *rising*
serial-clock edge. Capture begins on the first rising edge following the LRCK
transition to left and must contain integer full stereo frames.

I2S: LRCK low=left; high=right; 32 serial clocks per channel; 16 signed bits
MSB first, with one-bit delay after the LRCK boundary. This validates the
sampled protocol, not physical duty cycle, setup/hold, PLL lock or analog
output. Synthetic fixtures only, no game data.
"""
from __future__ import annotations

import argparse
import csv
import json
import math
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, Sequence

SAMPLE_RATE = 48_000
SLOT_BITS = 32
SERIAL_RATE = SAMPLE_RATE * SLOT_BITS * 2
PERIOD_NS = 1_000_000_000 / SERIAL_RATE


@dataclass(frozen=True)
class Edge:
    time_ns: float
    lrck: int
    sd: int


class I2SError(ValueError):
    """An I2S timing, framing or data mismatch."""


def _delta_roundoff(a: float, b: float, delta: float) -> float:
    """Bound input timestamp rounding plus floating subtraction (not jitter)."""
    return (math.ulp(a) + math.ulp(b) + math.ulp(delta)) / 2


def validate_i2s(
    edges: Iterable[Edge],
    *,
    expected: Sequence[tuple[int, int]] | None = None,
    period_tolerance: float = 0.02,
    rate_tolerance: float = 0.001,
    zero_padding: bool = True,
) -> list[tuple[int, int]]:
    """Return signed (L,R) PCM pairs or raise I2SError."""
    rows = list(edges)
    if not rows or len(rows) % (2 * SLOT_BITS):
        raise I2SError("capture must contain whole 64-edge stereo frames")
    if not (0 <= period_tolerance < 1 and 0 <= rate_tolerance < 1):
        raise I2SError("timing tolerances must be fractions in [0,1)")
    for i, row in enumerate(rows):
        if not math.isfinite(row.time_ns):
            raise I2SError(f"edge {i}: non-finite timestamp")
        if (type(row.lrck) is not int or type(row.sd) is not int
                or row.lrck not in (0, 1) or row.sd not in (0, 1)):
            raise I2SError(f"edge {i}: LRCK and SD must be binary integers")
        channel = (i // SLOT_BITS) % 2
        if row.lrck != channel:
            raise I2SError(
                f"edge {i}: LRCK {row.lrck}, expected {channel} for 32-edge slot"
            )
        if i:
            prior = rows[i - 1].time_ns
            dt = row.time_ns - prior
            if not math.isfinite(dt) or dt <= 0:
                raise I2SError(f"edge {i}: period must be finite and positive")
            limit = PERIOD_NS * period_tolerance
            roundoff = (_delta_roundoff(prior, row.time_ns, dt)
                        + (math.ulp(PERIOD_NS) + math.ulp(limit)) / 2)
            if abs(dt - PERIOD_NS) > limit + roundoff:
                raise I2SError(
                    f"edge {i}: period {dt:.4f} ns, expected {PERIOD_NS:.4f} ns"
                )

    count = len(rows) - 1
    first, last = rows[0].time_ns, rows[-1].time_ns
    span = last - first
    if not math.isfinite(span) or span <= 0:
        raise I2SError("mean sample rate requires a finite positive capture span")
    measured_period = span / count
    rate_ratio = PERIOD_NS / measured_period
    measured_sample_rate = rate_ratio * SAMPLE_RATE
    # Propagate timestamp/mean-period ULP bounds through nominal/measured.
    # No fixed epsilon or enlarged physical jitter/rate tolerance.
    period_roundoff = (_delta_roundoff(first, last, span) / count
                      + (math.ulp(measured_period) + math.ulp(PERIOD_NS)) / 2)
    relative_roundoff = period_roundoff / measured_period
    if relative_roundoff >= 1:
        raise I2SError("mean sample rate cannot be resolved at timestamp precision")
    rate_roundoff = (abs(rate_ratio) * relative_roundoff /
                     (1 - relative_roundoff) + math.ulp(rate_ratio) / 2)
    if abs(rate_ratio - 1) > rate_tolerance + rate_roundoff:
        raise I2SError(f"mean sample rate {measured_sample_rate:.4f} Hz, expected 48000")

    values: list[int] = []
    for i in range(0, len(rows), SLOT_BITS):
        bits = [row.sd for row in rows[i : i + SLOT_BITS]]
        # Bit zero still belongs to the preceding channel in I2S. Since
        # only 16 of 32 bits carry PCM, it is normally preceding-slot padding.
        if zero_padding and (bits[0] or any(bits[17:])):
            raise I2SError(f"slot {i // SLOT_BITS}: nonzero padding")
        word = 0
        for bit in bits[1:17]:
            word = (word << 1) | bit
        values.append(word if word < 0x8000 else word - 0x10000)

    frames = list(zip(values[::2], values[1::2]))
    if expected is not None:
        if len(expected) != len(frames):
            raise I2SError(f"decoded {len(frames)} frames, expected {len(expected)}")
        for i, (actual, wanted) in enumerate(zip(frames, expected)):
            if actual != tuple(wanted):
                raise I2SError(f"frame {i}: decoded {actual}, expected {tuple(wanted)}")
    return frames


def synthesize(frames: Iterable[tuple[int, int]]) -> list[Edge]:
    """Generate synthetic, ideal rising-edge captures for given PCM pairs."""
    edges: list[Edge] = []
    for pair in frames:
        try:
            left, right = pair
        except (TypeError, ValueError) as exc:
            raise I2SError("synthetic PCM frame must contain exactly two samples") from exc
        for lrck, value in enumerate((left, right)):
            if type(value) is not int or not -32768 <= value <= 32767:
                raise I2SError("synthetic PCM values must be signed 16-bit integers")
            word = value & 0xFFFF
            bits = [0] + [(word >> shift) & 1 for shift in range(15, -1, -1)] + [0] * 15
            for bit in bits:
                edges.append(Edge(len(edges) * PERIOD_NS, lrck, bit))
    return edges


def read_csv(path: Path) -> list[Edge]:
    with path.open(newline="", encoding="utf-8-sig") as stream:
        rows = csv.DictReader(stream)
        return [Edge(float(r["time_ns"]), int(r["lrck"]), int(r["sd"])) for r in rows]


def write_csv(path: Path, edges: Iterable[Edge]) -> None:
    with path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow(("time_ns", "lrck", "sd"))
        writer.writerows((f"{r.time_ns:.9f}", r.lrck, r.sd) for r in edges)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path)
    parser.add_argument("--expected", type=Path, help="JSON array of signed stereo PCM pairs")
    parser.add_argument("--allow-nonzero-padding", action="store_true")
    args = parser.parse_args()
    try:
        expected = json.loads(args.expected.read_text()) if args.expected else None
        frames = validate_i2s(
            read_csv(args.capture), expected=expected,
            zero_padding=not args.allow_nonzero_padding,
        )
    except (OSError, KeyError, ValueError) as exc:
        parser.exit(1, f"FAIL: {exc}\n")
    print(f"PASS: {len(frames)} stereo frame(s), 48 kHz, signed 16-bit I2S")


if __name__ == "__main__":
    main()
