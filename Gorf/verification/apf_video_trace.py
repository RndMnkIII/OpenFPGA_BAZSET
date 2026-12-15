#!/usr/bin/env python3
"""Generic progressive-video APF simulation trace checker.

Input CSV: cycle,vs,hs,de,skip,rgb; one row per rising pixel-clock edge.
Use decimal or 0x-prefixed RGB; control fields must be integer 0/1.
A capture starts at a VS pulse and ends at a later VS pulse inclusive.
This intentionally tests baseline progressive mode only: feature or scaler
sideband words must be zero. No game data is required or processed.
Source: https://www.analogue.co/developer/docs/openfpga/bus-communication
"""
import argparse
import csv
from dataclasses import dataclass
import sys


class TraceError(ValueError):
    pass


@dataclass(frozen=True)
class Sample:
    cycle: int
    vs: int = 0
    hs: int = 0
    de: int = 0
    skip: int = 0
    rgb: int = 0


def parse_csv_int(value):
    """Preserve prefixed integers and accept ordinary zero-padded decimal."""
    try:
        return int(value, 0)
    except ValueError:
        return int(value, 10)


def read_csv(stream):
    expected = ("cycle", "vs", "hs", "de", "skip", "rgb")
    reader = csv.DictReader(stream)
    if tuple(reader.fieldnames or ()) != expected:
        raise TraceError("expected CSV columns " + ",".join(expected))
    for row in reader:
        try:
            if None in row:
                raise ValueError("extra column")
            yield Sample(**{key: parse_csv_int(row[key]) for key in expected})
        except (ValueError, TypeError) as exc:
            raise TraceError(f"CSV row {reader.line_num}: malformed numeric sample") from exc


def validate(samples, width, height, pixel_hz, rotation=0):
    """Validate only the supported progressive, no-sideband subset of APF."""
    if not 16 <= width <= 800 or not 16 <= height <= 720:
        raise TraceError("resolution out of supported range")
    if rotation not in (0, 90, 180, 270):
        raise TraceError("rotation must be 0, 90, 180 or 270 degrees")
    if rotation in (90, 270) and width > 720:
        raise TraceError("rotated source width must not exceed 720")
    if not 1e6 <= pixel_hz <= 50e6:
        raise TraceError("pixel clock out of supported range")
    prev = None
    frame_start = hs_cycle = last_de = None
    line_started = line_finished = False
    line_pixels = active_lines = 0
    rates = []

    def fail(sample, message):
        raise TraceError(f"cycle {sample.cycle}: {message}")

    def finish_line(sample):
        nonlocal active_lines
        if line_started:
            if line_pixels != width:
                fail(sample, f"line width {line_pixels}, expected {width}")
            active_lines += 1

    for sample in samples:
        i = sample.cycle
        if i < 0 or (prev is not None and i != prev.cycle + 1):
            fail(sample, "cycle indices must be nonnegative and contiguous")
        if any(x not in (0, 1) for x in (sample.vs, sample.hs, sample.de, sample.skip)):
            fail(sample, "control bits must be 0 or 1")
        if not 0 <= sample.rgb <= 0xFFFFFF:
            fail(sample, "RGB must be 24-bit")
        if not sample.de and sample.rgb:
            fail(sample, "nonzero RGB while DE low (baseline, zero-sideband mode)")
        if sample.skip and not sample.de:
            fail(sample, "SKIP asserted outside active video")
        if prev is None and not sample.vs:
            fail(sample, "capture must start at VS")
        if (sample.vs + sample.hs + sample.de) > 1:
            fail(sample, "VS, HS, and DE cannot overlap")
        if sample.vs:
            if prev and prev.vs:
                fail(sample, "VS pulse exceeds one clock")
            if prev and prev.de:
                fail(sample, "VS follows active pixels without a blank cycle")
            if frame_start is not None:
                finish_line(sample)
                if active_lines != height:
                    fail(sample, f"frame height {active_lines}, expected {height}")
                rate = pixel_hz / (i - frame_start)
                if not 47 <= rate <= 61:
                    fail(sample, f"refresh {rate:.6f} Hz outside baseline 47-61 Hz")
                rates.append(rate)
            frame_start = i
            hs_cycle = last_de = None
            line_started = line_finished = False
            line_pixels = active_lines = 0
        elif sample.hs:
            if prev and prev.hs:
                fail(sample, "HS pulse exceeds one clock")
            if i - frame_start < 3:
                fail(sample, "HS occurs less than 3 cycles after VS")
            if last_de is not None and i - last_de < 2:
                fail(sample, "missing idle clock between DE and HS")
            finish_line(sample)
            hs_cycle = i
            line_pixels = 0
            line_started = line_finished = False
        elif sample.de:
            if hs_cycle is None or i - hs_cycle < 2:
                fail(sample, "missing HS or idle clock before active pixels")
            if line_finished:
                fail(sample, "DE reasserted before next HS")
            line_started = True
            last_de = i
            line_pixels += not sample.skip
            if line_pixels > width:
                fail(sample, f"line exceeds {width} latched pixels")
        elif line_started:
            line_finished = True
        prev = sample
    if not rates or not prev.vs:
        raise TraceError("capture must contain at least one complete frame and end at VS")
    return {"frames": len(rates), "min_refresh_hz": min(rates),
            "max_refresh_hz": max(rates), "width": width, "height": height,
            "rotation": rotation}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv_file")
    parser.add_argument("--width", type=int, required=True)
    parser.add_argument("--height", type=int, required=True)
    parser.add_argument("--pixel-hz", type=float, required=True)
    parser.add_argument("--rotation", type=int, default=0)
    args = parser.parse_args()
    try:
        with open(args.csv_file, newline="") as stream:
            result = validate(read_csv(stream), args.width, args.height,
                              args.pixel_hz, args.rotation)
    except (OSError, TraceError) as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        return 1
    print(f"PASS: {result}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
