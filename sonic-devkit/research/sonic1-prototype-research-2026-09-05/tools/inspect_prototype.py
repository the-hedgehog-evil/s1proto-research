#!/usr/bin/env python3
"""Emit a structured report for the exact prototype ROM."""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from src.prototype_defs import (  # noqa: E402
    ENTRY_MODE_TABLE,
    ENTRY_MODE_LOOP,
    ENTRY_SOUND_LOADER,
    ENTRY_LEVEL,
    ENTRY_INIT,
    ENTRY_BUILD_SPRITES,
    ENTRY_EXECUTE_OBJECTS,
    ENTRY_LEVEL_DATA_LOAD,
    ENTRY_LEVEL_LAYOUT_LOAD,
    ENTRY_VBLANK,
    ENTRY_HBLANK,
    ROM_SIZE,
    VECTOR_NAMES,
    VECTOR_RESET,
    ZONE_TABLE,
)
from src.prototype_functions import (  # noqa: E402
    as_jsonable,
    genesis_checksum,
    parse_zone_table,
    read_header,
    u32,
)


EXPECTED_SHA1 = "0b38a66d5e2ffa2394fccb41e4871419cd0a077d"


def build_report(rom: Path, data: bytes) -> dict:
    vectors = []
    for index in range(64):
        address = u32(data, index * 4)
        vectors.append(
            {
                "index": index,
                "name": VECTOR_NAMES.get(index, "REDACTED_LOCAL_PATH"),
                "address": "0x%06X" % (address & 0xFFFFFF),
            }
        )
    entries = {
        "reset_vector": VECTOR_RESET,
        "init": ENTRY_INIT,
        "mode_loop": ENTRY_MODE_LOOP,
        "mode_table": ENTRY_MODE_TABLE,
        "sound_loader": ENTRY_SOUND_LOADER,
        "level": ENTRY_LEVEL,
        "level_data_load": ENTRY_LEVEL_DATA_LOAD,
        "level_layout_load": ENTRY_LEVEL_LAYOUT_LOAD,
        "execute_objects": ENTRY_EXECUTE_OBJECTS,
        "build_sprites": ENTRY_BUILD_SPRITES,
        "vblank": ENTRY_VBLANK,
        "hblank": ENTRY_HBLANK,
    }
    return {
        "rom": str(rom),
        "size": len(data),
        "sha1": hashlib.sha1(data).hexdigest(),
        "expected_size": ROM_SIZE,
        "expected_sha1": EXPECTED_SHA1,
        "exact_anchor_match": len(data) == ROM_SIZE and hashlib.sha1(data).hexdigest() == EXPECTED_SHA1,
        "header": as_jsonable(read_header(data)),
        "stored_checksum": "0x%04X" % read_header(data).stored_checksum,
        "calculated_checksum": "0x%04X" % genesis_checksum(data),
        "vectors": vectors,
        "selected_entries": {key: "0x%06X" % value for key, value in entries.items()},
        "zone_table_offset": "0x%06X" % ZONE_TABLE,
        "zone_records": as_jsonable(parse_zone_table(data, ZONE_TABLE)),
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("rom", type=Path)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--allow-other", action="store_true", help="report a non-anchor ROM without failing")
    args = parser.parse_args()
    data = args.rom.read_bytes()
    report = build_report(args.rom, data)
    rendered = json.dumps(report, indent=2) + "\n"
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(rendered, encoding="utf-8")
    print(rendered, end="")
    if not report["exact_anchor_match"] and not args.allow_other:
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
