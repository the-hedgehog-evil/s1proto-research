#!/usr/bin/env python3
"""Inspect the prototype sound-loader bytes without extracting the driver."""

from pathlib import Path
import hashlib
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from src.prototype_defs import ENTRY_SOUND_LOADER  # noqa: E402


def main() -> int:
    rom = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("sonic1prototype.bin")
    data = rom.read_bytes()
    print("rom sha1:", hashlib.sha1(data).hexdigest())
    print("sound loader entry: 0x%06X" % ENTRY_SOUND_LOADER)
    print("loader bytes:", data[ENTRY_SOUND_LOADER : ENTRY_SOUND_LOADER + 32].hex())
    print("driver payload is intentionally not copied into this repository.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
