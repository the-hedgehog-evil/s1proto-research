#!/usr/bin/env python3
"""Build a Scourge reference-standing test from the supplied sprite atlas.

The atlas contains native Genesis-scale frames at its top edge.  This test
imports the first 32x40 standing cell, while preserving the complete SFACTOR
animation bank behind it.  The original SFACTOR art is shifted by 20 tiles
and every non-test DPLC source index is adjusted by the same amount, so
walking/rolling frames do not accidentally read the replacement standing
tiles.
"""

from __future__ import annotations

import hashlib
import json
import struct
from pathlib import Path

from PIL import Image


BASE = Path("REDACTED_LOCAL_PATH")
REFERENCE = Path("REDACTED_LOCAL_PATH")
OUT = Path("REDACTED_LOCAL_PATH")
REPORT = OUT.with_suffix(".json")

MAP_OUT = 0x080000
DPLC_OUT = 0x082000
ART_OUT = 0x084000
SF_MAP_LENGTH = 0x04C59E - 0x04B538
SF_DPLC_LENGTH = 0x04EAB6 - 0x04E2BA
SF_ART_LENGTH = 0x090E3C - 0x07B85C
ART_SHIFT_TILES = 20
ART_SHIFT_BYTES = ART_SHIFT_TILES * 32
# SFACTOR's wait animation begins at frame $01.  Frame $08 belongs to walking,
# so replacing it makes the running/walking pose use the standing art.
FRAME = 1

# The atlas's first native frame occupies this 32x40 cell.  Its background is
# the sheet's dark purple; that color becomes transparent sprite index 0.
CELL = (0, 16, 32, 56)
BACKGROUND = (32, 0, 74)

# Target atlas colors, converted to Genesis 0BGR words.  Index 0 is the
# transparent/background entry; index 1 is the black outline.
REFERENCE_PALETTE = (
    0x0000,  # transparent
    0x0000,  # black
    0x0460,  # dark teal
    0x0680,  # teal
    0x06A2,  # green-teal
    0x04C6,  # bright green
    0x0EEE,  # white
    0x0444,  # dark gray
    0x0888,  # gray
    0x0AAA,  # light gray
    0x08AE,  # peach
    0x0008,  # dark red
    0x046A,  # dark peach/red
    0x000E,  # red
    0x0EA6,  # eye blue
    0x00CE,  # yellow
)

COLOR_INDEX = {
    BACKGROUND: 0,
    (0, 0, 0): 1,
    (0, 106, 74): 2,
    (0, 148, 106): 3,
    (32, 189, 106): 4,
    (106, 222, 74): 5,
    (255, 255, 255): 6,
    (74, 74, 74): 7,
    (148, 148, 148): 8,
    (189, 189, 189): 9,
    (255, 189, 148): 10,
    (148, 0, 0): 11,
    (189, 106, 74): 12,
    (255, 0, 0): 13,
    (106, 189, 255): 14,
    (255, 222, 0): 15,
}


def u16(data: bytes | bytearray, offset: int) -> int:
    return struct.unpack_from(">H", data, offset)[0]


def put_u16(data: bytearray, offset: int, value: int) -> None:
    struct.pack_into(">H", data, offset, value & 0xFFFF)


def put_u32(data: bytearray, offset: int, value: int) -> None:
    struct.pack_into(">I", data, offset, value & 0xFFFFFFFF)


def checksum(rom: bytes) -> int:
    total = 0
    for offset in range(0x200, len(rom), 2):
        total = (total + int.from_bytes(rom[offset : offset + 2].ljust(2, b"\0"), "big")) & 0xFFFF
    return total


def genesis_tile(indices: list[list[int]]) -> bytes:
    raw = bytearray()
    for row in indices:
        raw.extend((row[col] << 4) | row[col + 1] for col in range(0, 8, 2))
    return bytes(raw)


def import_reference_art() -> tuple[bytes, dict]:
    image = Image.open(REFERENCE).convert("RGB").crop(CELL)
    if image.size != (32, 40):
        raise RuntimeError(f"unexpected reference cell size: {image.size}")

    indexed: list[list[int]] = []
    unknown: set[tuple[int, int, int]] = set()
    for y in range(40):
        row: list[int] = []
        for x in range(32):
            color = image.getpixel((x, y))
            if color not in COLOR_INDEX:
                unknown.add(color)
                row.append(0)
            else:
                row.append(COLOR_INDEX[color])
        indexed.append(row)
    if unknown:
        raise RuntimeError(f"reference cell has unexpected colors: {sorted(unknown)}")

    tiles = b"".join(
        genesis_tile([indexed[y + row] [x : x + 8] for row in range(8)])
        for y in range(0, 40, 8)
        for x in range(0, 32, 8)
    )
    return tiles, {
        "path": str(REFERENCE),
        "cell": list(CELL),
        "size": [32, 40],
        "tile_count": 20,
        "palette_colors": len(COLOR_INDEX),
    }


def patch_dplc_sources(rom: bytearray) -> int:
    """Shift original SFACTOR source tiles behind the 20 target tiles."""

    changed = 0
    for frame in range(204):
        body = DPLC_OUT + u16(rom, DPLC_OUT + frame * 2)
        entries = rom[body]
        cursor = body + 1
        for _ in range(entries):
            word = u16(rom, cursor)
            source = word & 0x0FFF
            if source + ART_SHIFT_TILES > 0x0FFF:
                raise RuntimeError(f"DPLC source overflow at frame {frame}: 0x{word:04X}")
            put_u16(rom, cursor, (word & 0xF000) | (source + ART_SHIFT_TILES))
            cursor += 2
            changed += 1
    return changed


def append_mapping(rom: bytearray) -> int:
    body_offset = SF_MAP_LENGTH
    body = bytes(
        [5,
         0xEC, 0x0C, 0x00, 0x00, 0xF0,
         0xF4, 0x0C, 0x00, 0x04, 0xF0,
         0xFC, 0x0C, 0x00, 0x08, 0xF0,
         0x04, 0x0C, 0x00, 0x0C, 0xF0,
         0x0C, 0x0C, 0x00, 0x10, 0xF0]
    )
    target = MAP_OUT + body_offset
    rom[target : target + len(body)] = body
    put_u16(rom, MAP_OUT + FRAME * 2, body_offset)
    return target


def append_dplc(rom: bytearray) -> int:
    body_offset = SF_DPLC_LENGTH
    body = bytes([2]) + struct.pack(">HH", 0xF000, 0x3010)
    target = DPLC_OUT + body_offset
    rom[target : target + len(body)] = body
    put_u16(rom, DPLC_OUT + FRAME * 2, body_offset)
    return target


def main() -> None:
    base = bytearray(BASE.read_bytes())
    if len(base) != 0x100000:
        raise RuntimeError(f"unexpected base size: {len(base):#x}")
    original_art = bytes(base[ART_OUT : ART_OUT + SF_ART_LENGTH])
    target_art, reference = import_reference_art()
    already_patched = (
        u16(base, MAP_OUT + FRAME * 2) == SF_MAP_LENGTH
        and u16(base, DPLC_OUT + FRAME * 2) == SF_DPLC_LENGTH
        and bytes(base[ART_OUT : ART_OUT + len(target_art)]) == target_art
    )

    if already_patched:
        # The full builder now owns this atlas idle override. Keep this
        # reference fixture idempotent instead of shifting its art twice.
        shifted_target = ART_OUT + ART_SHIFT_BYTES
        dplc_words = 0
        map_body = MAP_OUT + SF_MAP_LENGTH
        dplc_body = DPLC_OUT + SF_DPLC_LENGTH
    else:
        # Preserve the SFACTOR art source after the replacement 20 tiles.
        shifted_target = ART_OUT + ART_SHIFT_BYTES
        base[shifted_target : shifted_target + len(original_art)] = original_art
        base[ART_OUT : ART_OUT + len(target_art)] = target_art

        dplc_words = patch_dplc_sources(base)
        map_body = append_mapping(base)
        dplc_body = append_dplc(base)

    # Put the atlas's 16-color palette in the same proven player slot used by
    # the full SFACTOR graphics build.
    for index, value in enumerate(REFERENCE_PALETTE):
        put_u16(base, 0x001CBC + index * 2, value)

    put_u32(base, 0x01A4, len(base) - 1)
    put_u16(base, 0x018E, 0)
    final_checksum = checksum(base)
    put_u16(base, 0x018E, final_checksum)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(base)

    report = {
        "input": str(BASE),
        "output": str(OUT),
        "output_sha1": hashlib.sha1(base).hexdigest(),
        "output_sha256": hashlib.sha256(base).hexdigest(),
        "output_size": len(base),
        "zone_test": "Sparkling Zone (prototype zone index 4)",
        "reference": reference,
        "standing_frame": FRAME,
        "map_body": f"0x{map_body:06X}",
        "dplc_body": f"0x{dplc_body:06X}",
        "art_target": f"0x{ART_OUT:06X}",
        "art_original_shifted": f"0x{shifted_target:06X}",
        "shifted_dplc_words": dplc_words,
        "palette": [f"0x{value:04X}" for value in REFERENCE_PALETTE],
        "checksum": f"0x{final_checksum:04X}",
    }
    REPORT.write_text(json.dumps(report, indent=2) + "\n")
    print(f"wrote {OUT}")
    print(f"sha1 {report['output_sha1']}")
    print(f"sha256 {report['output_sha256']}")
    print(f"checksum {report['checksum']}")


if __name__ == "__main__":
    main()
