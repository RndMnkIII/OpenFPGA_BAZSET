#!/bin/sh
cd "$(dirname "$0")" || exit 1
exec python3 bazset_brapboys_rom_builder.py
