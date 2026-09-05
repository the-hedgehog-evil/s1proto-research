#!/usr/bin/env python3
"""Show the exact-ROM provenance and checksum comparison."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from src.prototype_functions import genesis_checksum, read_header  # noqa: E402


def main() -> int:
    rom = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("sonic1prototype.bin")
    data = rom.read_bytes()
    header = read_header(data)
    print("size:", len(data))
    print("system:", header.system)
    print("copyright:", header.copyright)
    print("stored checksum: 0x%04X" % header.stored_checksum)
    print("calculated checksum: 0x%04X" % genesis_checksum(data))
    print("region:", header.region)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
