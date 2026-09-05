"""Readable definitions for observed Sonic 1 prototype contracts.

These definitions are authored for this research package. They are not a copy
of a complete commercial-game source tree. The public comparison points are
Hidden Palace (2021), Sonic Retro's released-game disassembly, and Clownacy's
S1/S2 format notes; see docs/FINAL_RESEARCH_RECORD.md.
"""

from __future__ import annotations

from dataclasses import dataclass


ROM_SIZE = 0x80000
HEADER_START = 0x100
HEADER_CHECKSUM = 0x18E
HEADER_REGION = 0x1F0
DATA_START = 0x200

VECTOR_RESET = 0x0206
VECTOR_BUS_ERROR = 0x03D0
VECTOR_ADDRESS_ERROR = 0x03D8
VECTOR_ILLEGAL = 0x03E0
VECTOR_VBLANK = 0x0B0A
VECTOR_HBLANK = 0x0F04
ENTRY_VBLANK = VECTOR_VBLANK
ENTRY_HBLANK = VECTOR_HBLANK

ENTRY_CHECKSUM_GATE = 0x0306
ENTRY_INIT = 0x036A
ENTRY_MODE_LOOP = 0x038E
ENTRY_MODE_TABLE = 0x039C
ENTRY_SOUND_LOADER = 0x1136
ENTRY_LEVEL = 0x2BCE
ENTRY_LEVEL_DATA_LOAD = 0x480A
ENTRY_LEVEL_LAYOUT_LOAD = 0x48BA
ENTRY_EXECUTE_OBJECTS = 0x8536
ENTRY_BUILD_SPRITES = 0x87A6

ZONE_TABLE = 0x1220A
ZONE_RECORD_SIZE = 0x10
MAP16_BUFFER = 0xB000
LAYOUT_BUFFER = 0xA400
CHUNK_BUFFER = 0xFF0000
OBJECT_INDEX = 0x70000

S1_CHUNK_WIDTH = 16
S1_CHUNK_HEIGHT = 16
S1_CHUNK_BYTES = 0x200
S2_CHUNK_WIDTH = 8
S2_CHUNK_HEIGHT = 8
S2_CHUNK_BYTES = 0x80


@dataclass(frozen=True)
class ZoneRecord:
    """One observed 16-byte prototype level-header record."""

    plc_primary: int
    level_art_pointer: int
    plc_secondary: int
    map16_pointer: int
    map256_pointer: int
    music_id: int
    palette_id: int
    palette_id_copy: int


@dataclass(frozen=True)
class ObjectRecord:
    """One six-byte object placement record: X, Y, ID, and subtype."""

    x: int
    y: int
    object_id: int
    subtype: int


@dataclass(frozen=True)
class Header:
    """Selected fields from the 68000 console header."""

    system: str
    copyright: str
    domestic_title: str
    international_title: str
    serial: str
    stored_checksum: int
    rom_start: int
    rom_end: int
    ram_start: int
    ram_end: int
    region: str


VECTOR_NAMES = {
    0: "initial stack",
    1: "reset",
    2: "bus error",
    3: "address error",
    4: "illegal instruction",
    5: "divide by zero",
    6: "CHK",
    7: "TRAPV",
    8: "privilege violation",
    9: "trace",
    10: "REDACTED_LOCAL_PATH",
    11: "REDACTED_LOCAL_PATH",
    26: "REDACTED_LOCAL_PATH",
    30: "REDACTED_LOCAL_PATH",
}


def gravity_vector(direction: str, magnitude: int = 0x38) -> tuple[int, int]:
    """Return a cardinal gravity vector for the generic slope example."""

    vectors = {
        "down": (0, magnitude),
        "right": (magnitude, 0),
        "up": (0, -magnitude),
        "left": (-magnitude, 0),
    }
    try:
        return vectors[direction]
    except KeyError as exc:
        raise ValueError("direction must be down, right, up, or left") from exc
