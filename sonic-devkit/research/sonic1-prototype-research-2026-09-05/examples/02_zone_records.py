#!/usr/bin/env python3
"""Decode the six observed prototype level-header records."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from src.prototype_defs import ZONE_TABLE  # noqa: E402
from src.prototype_functions import parse_zone_table  # noqa: E402


def main() -> int:
    rom = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("sonic1prototype.bin")
    records = parse_zone_table(rom.read_bytes(), ZONE_TABLE)
    for index, record in enumerate(records):
        print(
            "%d: PLC %02X/%02X level=%06X map16=%06X map256=%08X music=%02X palette=%02X/%02X"
            % (
                index,
                record.plc_primary,
                record.plc_secondary,
                record.level_art_pointer,
                record.map16_pointer,
                record.map256_pointer,
                record.music_id,
                record.palette_id,
                record.palette_id_copy,
            )
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
