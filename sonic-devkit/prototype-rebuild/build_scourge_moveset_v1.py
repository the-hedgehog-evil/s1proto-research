#!/usr/bin/env python3
"""Build the moveset-only Scourge ROM from the exact supplied prototype."""

from __future__ import annotations

import hashlib
import json
import subprocess
import sys
from datetime import datetime
from pathlib import Path


ROOT = Path(__file__).resolve().parent
BASE_ROM = ROOT / "scourge_title_base_v1.bin"
ASSEMBLY = ROOT / "scourge_moveset_patch.asm"
PROJECT = ROOT / "scourge_moveset_patch"
BUILD_STAMP = datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
OUTPUT = Path(f"REDACTED_LOCAL_PATH")
ASL = ROOT.parent / "REDACTED_LOCAL_PATH"
P2BIN = ROOT.parent / "REDACTED_LOCAL_PATH"
REV01_ROOT = ROOT.parent / "REDACTED_LOCAL_PATH"
ROM_SIZE = 0x200000
SPARK_ZONE_PRESENTATION = False
# Keep visual experiments on the stable prototype level-data path. The
# translated Rev 01 zone package remains available as its own checkpoint, but
# it is not a safe base for effects until its PLC/layout ABI is fixed.
REV01_ZONE_BACKPORT_ENABLED = False
REV01_PALETTE_BACKPORT_ENABLED = False
CHECKPOINT_LABEL = "s1-s2-object-forward"
CHECKPOINT_DIR = ROOT.parent / "builds" / f"{BUILD_STAMP}_{CHECKPOINT_LABEL}"
DESKTOP_OUTPUT = CHECKPOINT_DIR / f"scourge sonic 1 {CHECKPOINT_LABEL}.bin"
DEATH_EGG_ASSET_BUILDER = ROOT / "build_death_egg_assets.py"
OBJECT_IMPORT_BUILDER = ROOT / "build_object_imports.py"
OBJECT_IMPORT_MANIFEST = ROOT / "REDACTED_LOCAL_PATH"
PARENT_ARTIFACT = Path("REDACTED_LOCAL_PATH")
SPARKLING_PALETTE_OFFSET = 0x1EDC
SPARKLING_CYCLE_OFFSET = 0x1918
SPARKLING_MAP16_BASE = 0x4CB38
SPARKLING_GOODLUCK_BLOCK = 95
DEBUG_TABLE_SOURCE = 0x11FEA
DEBUG_TABLE_OFFSET = 0x103000
DEBUG_HOOKS = (0x11E8E, 0x11EBE)
# These are the prototype's stable palette-data slots. The Rev 01 level
# palettes are all 96 bytes, so they can be backported without changing the
# prototype's palette index, loader, or code addresses.
REV01_PALETTE_IMPORTS = {
    0x1CDC: "Green Hill Zone.bin",
    0x1D3C: "Labyrinth Zone.bin",
    0x1E1C: "Marble Zone.bin",
    0x1E7C: "Star Light Zone.bin",
    0x1EDC: "Spring Yard Zone.bin",
    0x1F3C: "SBZ Act 1.bin",
}

# The prototype and Rev 01 use different source formats and pointer graphs.
# This is a translated data package, not a raw ROM copy: Enigma map16 files
# are decoded to the prototype's fixed 0x1800-byte block buffer, and all
# relocated 68000 pointers are patched below.
REV01_LAYOUT_INDEX = 0x6CC98
REV01_LAYOUT_DATA = 0x6D000
REV01_LEVEL_HEADERS = 0x1220A
REV01_PLC_MAIN_POINTERS = {
    0: (0x122E6, "8x8 - GHZ1.nem"),
    1: (0x12356, "8x8 - LZ.nem"),
    2: (0x12366, "8x8 - MZ.nem"),
    3: (0x123C4, "8x8 - SLZ.nem"),
    4: (0x12422, "8x8 - SYZ.nem"),
    5: (0x1246E, "8x8 - SBZ.nem"),
}
REV01_GHZ_SECOND_PLC_POINTER = 0x122EC
REV01_OBJECT_DATA = 0x110000
REV01_COLLISION_DATA = 0x150000
REV01_MAP16_SLOT_SIZE = 0x1800
REV01_COLLISION_POINTERS = {
    0x2CE4: "GHZ.bin",
    0x2CF4: "LZ.bin",
    0x2D04: "MZ.bin",
    0x2D14: "SLZ.bin",
    0x2D24: "SYZ.bin",
    0x2D34: "SBZ.bin",
}
REV01_COMMON_COLLISION = (
    (0x68000, "Angle Map.bin"),
    (0x68100, "Collision Array (Normal).bin"),
    (0x69100, "Collision Array (Rotated).bin"),
)
REV01_LEVEL_BOUND_ARRAY = 0x3B1E
REV01_START_LOCATION_ARRAY = 0x3CCC
REV01_LOOP_TILE_NUMS = 0x3D3C
REV01_OBJECT_INDEX_HOOK = 0x8A0C
REV01_LEVEL_LAYOUT_HOOK = 0x48EA
REV01_GHZ_LAYOUT_ENABLED = False
SPARKLING_ZONE_RECOLOR = {
    # Re-theme the structural material ramps toward the navy/purple and
    # magenta industrial look of the new Sparkling reference.
    2: 0x420,
    3: 0x640,
    4: 0x860,
    5: 0xA80,
    6: 0xCA0,
    7: 0xEC0,
    8: 0xA80,
    9: 0x640,
    10: 0x600,
    11: 0x400,
    12: 0x800,
    13: 0x600,
    14: 0x400,
    # Former rusty ramp used by the foreground/industrial strips.
    19: 0x420,
    20: 0x640,
    21: 0x860,
    22: 0xA80,
    23: 0xCA0,
    24: 0x860,
    # The circled fence uses this static ramp rather than the background
    # strip cycle, so recolor these entries directly to magenta.
    25: 0x606,
    26: 0x404,
    27: 0x202,
    28: 0xA0A,
    29: 0x808,
    30: 0x404,
    31: 0xC0C,
    # Lower platform material ramp.
    34: 0x420,
    35: 0x640,
    36: 0x860,
    37: 0xA80,
    # Fence mesh ramp: purple rather than the original green/yellow ramp.
    39: 0x202,
    40: 0x404,
    41: 0x606,
    42: 0x808,
    43: 0xA0A,
    44: 0x606,
    45: 0xE0E,
    46: 0xA0A,
    47: 0x404,
}
SPARKLING_STRIP_CYCLE = (
    0x0E0, 0x0A0, 0x060, 0x020,
    0x0A0, 0x060, 0x020, 0x0E0,
    0x060, 0x020, 0x0E0, 0x0A0,
    0x020, 0x0E0, 0x0A0, 0x060,
)
SPARKLING_STAR_CYCLE = (
    0xE0E, 0x0E0, 0xE00,
    0xA0A, 0x0A0, 0xA00,
    0xE0E, 0x0E0, 0xE00,
    0x0A0, 0xE0E, 0xA00,
)


def checksum(rom: bytearray) -> int:
    total = 0
    for offset in range(0x200, len(rom), 2):
        total = (total + int.from_bytes(rom[offset:offset + 2], "big")) & 0xFFFF
    return total


def file_sha1(path: Path) -> str:
    return hashlib.sha1(path.read_bytes()).hexdigest()


def expand_prototype_debug_lists(rom: bytearray) -> None:
    """Preserve the prototype debug lists and add a sideways spring per zone.

    DebugMode uses a six-entry relative pointer table. Each zone list is a
    count word followed by eight-byte dbug records. Relocating the expanded
    copy prevents appended records from overwriting neighboring prototype ROM.
    """

    source = DEBUG_TABLE_SOURCE
    zone_offsets = [
        int.from_bytes(rom[source + i * 2 : source + i * 2 + 2], "big")
        for i in range(6)
    ]
    zones: list[list[bytes]] = []
    spring_template: bytes | None = None
    for relative in zone_offsets:
        zone = source + relative
        count = int.from_bytes(rom[zone : zone + 2], "big")
        entries = [
            bytes(rom[zone + 2 + i * 8 : zone + 2 + (i + 1) * 8])
            for i in range(count)
        ]
        if spring_template is None:
            spring_template = next(
                (entry for entry in entries if entry[0] == 0x41),
                None,
            )
        zones.append(entries)

    if spring_template is None:
        raise ValueError("prototype debug lists have no spring entry")

    for entries in zones:
        sideways = bytearray(spring_template)
        sideways[4] = 0x10  # subtype: face left/right
        sideways[5] = 0x03  # Map_Spring frame for horizontal-facing art
        sideways[6:8] = (0x0533).to_bytes(2, "big")  # ArtTile_Spring_Vertical
        entries.append(bytes(sideways))

    # Prototype-only design elements must survive the Rev 01 backport work.
    if not any(entry[0] == 0x19 for entry in zones[0]):
        raise ValueError("GHZ rolling ball missing from prototype debug list")
    if not any(entry[0] == 0x43 for entry in zones[4]):
        raise ValueError("Spark Zone roller missing from prototype debug list")

    header_size = 6 * 2
    offsets: list[int] = []
    cursor = header_size
    for entries in zones:
        offsets.append(cursor)
        cursor += 2 + len(entries) * 8

    relocated = bytearray()
    for relative in offsets:
        relocated += relative.to_bytes(2, "big")
    for entries in zones:
        relocated += len(entries).to_bytes(2, "big")
        for entry in entries:
            relocated += entry

    end = DEBUG_TABLE_OFFSET + len(relocated)
    if end > len(rom):
        raise ValueError("relocated debug table exceeds ROM size")
    rom[DEBUG_TABLE_OFFSET:end] = relocated

    # lea <absolute long>,a2
    for hook in DEBUG_HOOKS:
        rom[hook : hook + 6] = b"\x45\xF9" + DEBUG_TABLE_OFFSET.to_bytes(4, "big")


def import_rev01_level_palettes(rom: bytearray) -> list[str]:
    """Import the six canonical level palettes into prototype slots."""

    palette_dir = REV01_ROOT / "palette"
    imported: list[str] = []
    for destination, filename in REV01_PALETTE_IMPORTS.items():
        source = palette_dir / filename
        if not source.exists():
            raise FileNotFoundError(f"missing canonical Rev 01 palette: {source}")
        payload = source.read_bytes()
        if len(payload) != 0x60:
            raise ValueError(f"unexpected Rev 01 palette size for {filename}: {len(payload)}")
        end = destination + len(payload)
        if end > len(rom):
            raise ValueError(f"Rev 01 palette exceeds ROM at 0x{destination:X}")
        rom[destination:end] = payload
        imported.append(f"{filename}->0x{destination:06X}")
    return imported


def enigma_decompress(data: bytes, start_tile: int = 0) -> bytes:
    """Decode a Rev 01 Enigma map16 stream into big-endian map words.

    The prototype's level loader expects an already-decoded 0x1800-byte
    map16 buffer, while Rev 01 stores this asset as ``.eni``. This mirrors
    the Rev 01 EniDec routine, including its six/seven-bit format entries
    and inline PCCVH flags.
    """

    if len(data) < 8:
        raise ValueError("Enigma stream is shorter than its header")
    inline_bits = data[0]
    flags = data[1]
    incremental = (int.from_bytes(data[2:4], "big") + start_tile) & 0xFFFF
    literal = (int.from_bytes(data[4:6], "big") + start_tile) & 0xFFFF
    format_word = int.from_bytes(data[6:8], "big")
    pos = 8
    shift = 16
    output: list[int] = []

    def fetch_byte(length: int) -> None:
        nonlocal format_word, shift, pos
        shift -= length
        if shift < 9:
            shift += 8
            if pos >= len(data):
                raise ValueError("truncated Enigma format stream")
            format_word = ((format_word << 8) & 0xFFFF) | data[pos]
            pos += 1

    def inline_value() -> int:
        nonlocal format_word, shift, pos
        value_flags = start_tile & 0xFFFF
        # EniDec tests source bits 4..0 of its PCCVH mask in this order.
        for flag_bit, tile_bit in zip(range(4, -1, -1), (0x8000, 0x4000, 0x2000, 0x1000, 0x0800)):
            if flags & (1 << flag_bit):
                shift -= 1
                if shift < 0:
                    raise ValueError("invalid Enigma inline flag stream")
                if format_word & (1 << shift):
                    value_flags |= tile_bit

        remaining = shift - inline_bits
        mask = (1 << inline_bits) - 1
        if remaining < 0:
            shift = remaining + 16
            deficit = -remaining
            value = (format_word << deficit) & 0xFFFF
            if pos >= len(data):
                raise ValueError("truncated Enigma inline stream")
            low = data[pos]
            rotated = ((low << deficit) | (low >> (8 - deficit))) & 0xFF
            value |= rotated & ((1 << (deficit * 2)) - 1)
        elif remaining == 0:
            value = format_word & mask
            shift = 16
            if pos + 1 >= len(data):
                raise ValueError("truncated Enigma inline stream")
            format_word = (data[pos] << 8) | data[pos + 1]
            pos += 2
        else:
            value = (format_word >> remaining) & mask
            fetch_byte(inline_bits)
        return (value_flags | value) & 0xFFFF

    while True:
        entry_width = 7
        entry_shift = shift - entry_width
        entry = (format_word >> entry_shift) & 0x7F
        repeat = entry
        if entry < 0x40:
            entry_width = 6
            repeat >>= 1
        fetch_byte(entry_width)
        repeat &= 0x0F
        command = entry >> 4

        if command == 7 and repeat == 0x0F:
            break
        if command in (0, 1):
            for _ in range(repeat + 1):
                output.append(incremental)
                incremental = (incremental + 1) & 0xFFFF
        elif command in (2, 3):
            output.extend([literal] * (repeat + 1))
        elif command == 4:
            value = inline_value()
            output.extend([value] * (repeat + 1))
        elif command == 5:
            value = inline_value()
            for _ in range(repeat + 1):
                output.append(value)
                value = (value + 1) & 0xFFFF
        elif command == 6:
            value = inline_value()
            for _ in range(repeat + 1):
                output.append(value)
                value = (value - 1) & 0xFFFF
        elif command == 7:
            for _ in range(repeat + 1):
                output.append(inline_value())
        else:
            raise ValueError(f"invalid Enigma command {command}")

        if len(output) > 0x1000:
            raise ValueError("Enigma map16 output exceeds prototype buffer")

    decoded = b"".join(word.to_bytes(2, "big") for word in output)
    if len(decoded) > REV01_MAP16_SLOT_SIZE:
        raise ValueError(f"decoded map16 exceeds prototype slot: {len(decoded):#x}")
    return decoded + bytes(REV01_MAP16_SLOT_SIZE - len(decoded))


def import_rev01_zone_data(rom: bytearray) -> list[str]:
    """Backport the six canonical Rev 01 playable zones into the prototype."""

    levels = REV01_ROOT / "levels"
    map16 = REV01_ROOT / "map16"
    map256 = REV01_ROOT / "map256"
    artnem = REV01_ROOT / "artnem"
    objpos = REV01_ROOT / "objpos"
    collide = REV01_ROOT / "collide"
    startpos = REV01_ROOT / "startpos"

    packed = bytearray()
    asset_base = 0
    addresses: dict[str, int] = {}

    def add_blob(key: str, payload: bytes) -> int:
        if len(packed) & 1:
            packed.append(0)
        address = asset_base + len(packed)
        addresses[key] = address
        packed.extend(payload)
        return address

    def add_file(key: str, directory: Path, filename: str) -> int:
        source = directory / filename
        if not source.exists():
            raise FileNotFoundError(f"missing canonical Rev 01 asset: {source}")
        return add_blob(key, source.read_bytes())

    # Object locations are relocated as one table because the prototype's
    # original 16-bit-relative object area cannot hold all Rev 01 records.
    object_files = [
        "ghz1.bin", "ghz2.bin", "ghz3 (REV01).bin", "__null__",
        "lz1 (REV01).bin", "lz2.bin", "lz3 (REV01).bin", "sbz3.bin",
        "mz1 (REV01).bin", "mz2.bin", "mz3.bin", "__null__",
        "slz1.bin", "slz2.bin", "slz3.bin", "__null__",
        "syz1.bin", "syz2.bin", "syz3 (REV01).bin", "__null__",
        "sbz1 (REV01).bin", "sbz2.bin", "fz.bin", "__null__",
    ]
    object_addresses: list[int] = []
    object_payloads: list[bytes] = []
    null_record = b"\xFF\xFF\x00\x00\x00\x00"
    for index, filename in enumerate(object_files):
        payload = null_record if filename == "__null__" else (objpos / filename).read_bytes()
        object_payloads.append(payload)

    object_index = REV01_OBJECT_DATA
    object_data_cursor = object_index + 24 * 4
    for payload in object_payloads:
        if object_data_cursor & 1:
            object_data_cursor += 1
        object_addresses.append(object_data_cursor)
        object_data_cursor += len(payload)
    object_null = object_data_cursor
    object_data_cursor += len(null_record)
    if object_data_cursor > REV01_OBJECT_DATA + 0x10000:
        raise ValueError("relocated object records exceed 16-bit relative range")

    for index, address in enumerate(object_addresses):
        offset = object_index + index * 4
        rom[offset : offset + 2] = (address - object_index).to_bytes(2, "big")
        rom[offset + 2 : offset + 4] = (object_null - object_index).to_bytes(2, "big")
    for address, payload in zip(object_addresses, object_payloads):
        rom[address : address + len(payload)] = payload
    rom[object_null : object_null + len(null_record)] = null_record
    rom[REV01_OBJECT_INDEX_HOOK : REV01_OBJECT_INDEX_HOOK + 6] = (
        b"\x41\xF9" + object_index.to_bytes(4, "big")
    )
    asset_base = (object_data_cursor + 1) & ~1

    # Translate the variable-length Enigma map16 data to the prototype's
    # fixed-size decoded block buffer, then retain canonical Kosinski/Nemesis
    # streams for the prototype's existing decompression routines.
    map16_addresses: dict[str, int] = {}
    for zone, filename in enumerate(("GHZ.eni", "LZ.eni", "MZ.eni", "SLZ.eni", "SYZ.eni", "SBZ.eni")):
        map16_addresses[filename] = add_blob(
            filename, enigma_decompress((map16 / filename).read_bytes())
        )
    map256_names = ("GHZ.kos", "LZ.kos", "MZ (REV01).kos", "SLZ.kos", "SYZ.kos", "SBZ (REV01).kos")
    map256_addresses = {name: add_file(name, map256, name) for name in map256_names}
    map16_names = ("GHZ.eni", "LZ.eni", "MZ.eni", "SLZ.eni", "SYZ.eni", "SBZ.eni")
    for zone, (map16_name, map256_name) in enumerate(zip(map16_names, map256_names)):
        header = REV01_LEVEL_HEADERS + zone * 0x10
        rom[header + 5 : header + 8] = map16_addresses[map16_name].to_bytes(4, "big")[-3:]
        rom[header + 8 : header + 12] = map256_addresses[map256_name].to_bytes(4, "big")

    # Main level art is loaded through the prototype's six existing level PLC
    # lists. Patch only their primary level-art entries; object art and the
    # prototype-only object/debug roster remain on the prototype pipeline.
    nem_names = [name for _, (_, name) in REV01_PLC_MAIN_POINTERS.items()]
    nem_addresses = {name: add_file(name, artnem, name) for name in nem_names}
    ghz_second = add_file("8x8 - GHZ2.nem", artnem, "8x8 - GHZ2.nem")
    for zone, (pointer, filename) in REV01_PLC_MAIN_POINTERS.items():
        rom[pointer : pointer + 4] = nem_addresses[filename].to_bytes(4, "big")
        header = REV01_LEVEL_HEADERS + zone * 0x10
        # Preserve the prototype's PLC id in the high byte while pointing the
        # otherwise-unused level-gfx field at the imported primary stream.
        rom[header + 1 : header + 4] = nem_addresses[filename].to_bytes(4, "big")[-3:]
    rom[REV01_GHZ_SECOND_PLC_POINTER : REV01_GHZ_SECOND_PLC_POINTER + 4] = ghz_second.to_bytes(4, "big")

    # Pack canonical layout records below the prototype object index, keeping
    # the original Level_Index base so the 68000 loader needs no code change.
    layout_addresses: dict[str, int] = {}
    layout_cursor = REV01_LAYOUT_DATA

    def add_layout(filename: str) -> int:
        nonlocal layout_cursor
        if filename in layout_addresses:
            return layout_addresses[filename]
        payload = (levels / filename).read_bytes()
        layout_cursor = (layout_cursor + 1) & ~1
        address = layout_cursor
        layout_addresses[filename] = address
        rom[address : address + len(payload)] = payload
        layout_cursor += len(payload)
        return address

    zero_layout = (layout_cursor + 1) & ~1
    rom[zero_layout : zero_layout + 4] = b"\x00\x00\x00\x00"
    layout_cursor = zero_layout + 4
    layout_addresses["__zero__"] = zero_layout
    canonical_layouts = [
        ("ghz1.bin", "ghzbg.bin"), ("ghz2.bin", "ghzbg.bin"), ("ghz3.bin", "ghzbg.bin"), ("__zero__", "__zero__"),
        ("lz1.bin", "lzbg.bin"), ("lz2.bin", "lzbg.bin"), ("lz3.bin", "lzbg.bin"), ("sbz3.bin", "lzbg.bin"),
        ("mz1.bin", "mz1bg.bin"), ("mz2.bin", "mz2bg.bin"), ("mz3.bin", "mz3bg.bin"), ("__zero__", "__zero__"),
        ("slz1.bin", "slzbg.bin"), ("slz2.bin", "slzbg.bin"), ("slz3.bin", "slzbg.bin"), ("__zero__", "__zero__"),
        ("syz1.bin", "syzbg (REV01).bin"), ("syz2.bin", "syzbg (REV01).bin"), ("syz3.bin", "syzbg (REV01).bin"), ("__zero__", "__zero__"),
        ("sbz1.bin", "sbz1bg.bin"), ("sbz2.bin", "sbz2bg.bin"), ("sbz2.bin", "sbz2bg.bin"), ("__zero__", "__zero__"),
    ]
    for entry, (foreground, background) in enumerate(canonical_layouts):
        fore_address = layout_addresses[foreground] if foreground == "__zero__" else add_layout(foreground)
        back_address = layout_addresses[background] if background == "__zero__" else add_layout(background)
        for column, address in enumerate((fore_address, back_address, zero_layout)):
            relative = address - REV01_LAYOUT_INDEX
            if not 0 <= relative <= 0xFFFF:
                raise ValueError(f"layout pointer out of range: 0x{address:X}")
            offset = REV01_LAYOUT_INDEX + (entry * 3 + column) * 2
            rom[offset : offset + 2] = relative.to_bytes(2, "big")
    if layout_cursor >= 0x70000:
        raise ValueError("canonical layouts overlap the prototype object index")

    # Rev 01 uses the same loader ABI for boundaries, starts, and loop tiles;
    # these fixed prototype tables can therefore be replaced byte-for-byte.
    bounds = (
        (0, 0x24BF, 0, 0x300), (0, 0x1EBF, 0, 0x300), (0, 0x2960, 0, 0x300), (0, 0x2ABF, 0, 0x300),
        (0, 0x19BF, 0, 0x530), (0, 0x10AF, 0, 0x720), (0, 0x202F, -0x100, 0x800), (0, 0x20BF, 0, 0x720),
        (0, 0x17BF, 0, 0x1D0), (0, 0x17BF, 0, 0x520), (0, 0x1800, 0, 0x720), (0, 0x16BF, 0, 0x720),
        (0, 0x1FBF, 0, 0x640), (0, 0x1FBF, 0, 0x640), (0, 0x2000, 0, 0x6C0), (0, 0x3EC0, 0, 0x720),
        (0, 0x22C0, 0, 0x420), (0, 0x28C0, 0, 0x520), (0, 0x2C00, 0, 0x620), (0, 0x2EC0, 0, 0x620),
        (0, 0x21C0, 0, 0x720), (0, 0x1E40, -0x100, 0x800), (0x2080, 0x2460, 0x510, 0x510), (0, 0x3EC0, 0, 0x720),
    )
    bound_bytes = bytearray()
    for left, right, top, bottom in bounds:
        bound_bytes += b"\x00\x04"
        for value in (left, right, top, bottom):
            bound_bytes += (value & 0xFFFF).to_bytes(2, "big")
        bound_bytes += b"\x00\x60"
    rom[REV01_LEVEL_BOUND_ARRAY : REV01_LEVEL_BOUND_ARRAY + len(bound_bytes)] = bound_bytes

    starts = [
        "ghz1.bin", "ghz2.bin", "ghz3.bin", None,
        "lz1.bin", "lz2.bin", "lz3.bin", "sbz3.bin",
        "mz1.bin", "mz2.bin", "mz3.bin", None,
        "slz1.bin", "slz2.bin", "slz3.bin", None,
        "syz1.bin", "syz2.bin", "syz3.bin", None,
        "sbz1.bin", "sbz2.bin", "fz.bin", None,
    ]
    start_bytes = bytearray()
    for filename in starts:
        start_bytes += b"\x00\x80\x00\xA8" if filename is None else (startpos / filename).read_bytes()
    rom[REV01_START_LOCATION_ARRAY : REV01_START_LOCATION_ARRAY + len(start_bytes)] = start_bytes
    rom[REV01_LOOP_TILE_NUMS : REV01_LOOP_TILE_NUMS + 24] = bytes((
        0xB5, 0x7F, 0x1F, 0x20, 0x7F, 0x7F, 0x7F, 0x7F,
        0x7F, 0x7F, 0x7F, 0x7F, 0xAA, 0xB4, 0x7F, 0x7F,
        0x7F, 0x7F, 0x7F, 0x7F, 0x7F, 0x7F, 0x7F, 0x7F,
    ))

    # Collision shape tables share the prototype's fixed common-array ABI;
    # the per-zone index tables are relocated and selected by GM_Level.
    for destination, filename in REV01_COMMON_COLLISION:
        payload = (collide / filename).read_bytes()
        rom[destination : destination + len(payload)] = payload
    collision_addresses: dict[str, int] = {}
    for filename in REV01_COLLISION_POINTERS.values():
        collision_addresses[filename] = add_file(f"REDACTED_LOCAL_PATH", collide, filename)
    for hook, filename in REV01_COLLISION_POINTERS.items():
        rom[hook : hook + 4] = collision_addresses[filename].to_bytes(4, "big")

    end = asset_base + len(packed)
    if end > REV01_COLLISION_DATA:
        raise ValueError("Rev 01 data package overlaps collision workspace")
    rom[asset_base:end] = packed
    return [
        f"objects=0x{REV01_OBJECT_DATA:06X}-0x{object_data_cursor:06X}",
        f"layouts=0x{REV01_LAYOUT_DATA:06X}-0x{layout_cursor:06X}",
        f"map16={len(map16_addresses)} decoded slots",
        f"map256={len(map256_addresses)} canonical streams",
        f"level_art={len(nem_addresses) + 1} Nemesis streams",
        f"collision=0x{REV01_COLLISION_DATA:06X}",
    ]


def build() -> None:
    if not BASE_ROM.exists():
        raise SystemExit(f"missing exact prototype copy: {BASE_ROM}")

    # Keep the generated package reproducible from the checked-in local S2
    # reference assets rather than relying on stale intermediate binaries.
    subprocess.run(
        [sys.executable, str(DEATH_EGG_ASSET_BUILDER)],
        cwd=ROOT,
        check=True,
    )

    subprocess.run(
        [str(ASL), "-q", "-U", "-E", "-i", str(ROOT), str(ASSEMBLY)],
        cwd=ROOT,
        check=True,
    )
    subprocess.run(
        [str(P2BIN), str(PROJECT.with_suffix(".p")), str(PROJECT.with_suffix(".bin"))],
        cwd=ROOT,
        check=True,
    )

    rom = bytearray(PROJECT.with_suffix(".bin").read_bytes())
    if len(rom) < ROM_SIZE:
        rom.extend(b"\xFF" * (ROM_SIZE - len(rom)))

    imported_palettes = (
        import_rev01_level_palettes(rom)
        if REV01_PALETTE_BACKPORT_ENABLED
        else []
    )
    imported_layout = (
        import_rev01_zone_data(rom)
        if REV01_ZONE_BACKPORT_ENABLED
        else []
    )

    if SPARK_ZONE_PRESENTATION:
        # Optional Spark Zone presentation work is intentionally disabled in
        # the canonical-asset import baseline.  Keep these transforms here so
        # the accepted Spark Zone beta remains reproducible in its own ROM.
        for index, color in SPARKLING_ZONE_RECOLOR.items():
            offset = SPARKLING_PALETTE_OFFSET + index * 2
            rom[offset : offset + 2] = color.to_bytes(2, "big")

        cycle_words = SPARKLING_STRIP_CYCLE + SPARKLING_STAR_CYCLE
        cycle_bytes = b"".join(color.to_bytes(2, "big") for color in cycle_words)
        rom[SPARKLING_CYCLE_OFFSET : SPARKLING_CYCLE_OFFSET + len(cycle_bytes)] = cycle_bytes

        sign_offset = SPARKLING_MAP16_BASE + SPARKLING_GOODLUCK_BLOCK * 32 + 8
        sign_words = (0x6335, 0x6337, 0x6338, 0x633B,
                      0x6336, 0x6339, 0x633A, 0x633C,
                      0x633D, 0x633D, 0x633D, 0x633D)
        rom[sign_offset : sign_offset + len(sign_words) * 2] = b"".join(
            word.to_bytes(2, "big") for word in sign_words
        )

    expand_prototype_debug_lists(rom)

    rom[0x1A4:0x1A8] = (len(rom) - 1).to_bytes(4, "big")
    rom[0x18E:0x190] = b"\x00\x00"
    rom[0x18E:0x190] = checksum(rom).to_bytes(2, "big")

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    CHECKPOINT_DIR.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_bytes(rom)
    DESKTOP_OUTPUT.write_bytes(rom)
    asset_manifest = (ROOT / "REDACTED_LOCAL_PATH").read_text()
    object_manifest = json.loads(OBJECT_IMPORT_MANIFEST.read_text())
    dez_objects = object_manifest["s2_streams"]["DEZ_1.bin"]
    (CHECKPOINT_DIR / "BUILD_INFO.txt").write_text(
        "Scourge Sonic 1 prototype checkpoint\n"
        f"label={CHECKPOINT_LABEL}\n"
        f"timestamp={BUILD_STAMP}\n"
        f"rom={DESKTOP_OUTPUT}\n"
        f"size={len(rom)}\n"
        f"sha1={hashlib.sha1(rom).hexdigest()}\n"
        f"checksum=0x{checksum(rom):04X}\n"
        f"parent_artifact={PARENT_ARTIFACT}\n"
        f"parent_artifact_sha1={file_sha1(PARENT_ARTIFACT)}\n"
        f"base_rom={BASE_ROM}\n"
        f"base_rom_sha1={file_sha1(BASE_ROM)}\n"
        f"assembly_sha1={file_sha1(ASSEMBLY)}\n"
        f"object_import_builder={OBJECT_IMPORT_BUILDER}\n"
        f"object_import_builder_sha1={file_sha1(OBJECT_IMPORT_BUILDER)}\n"
        "SS1 menu slot: imported Sonic 2 Death Egg Zone visual slice\n"
        "SS1 renderer: prototype normal-level engine bridge\n"
        "SS1 source: Sonic 2 CPZ/DEZ shared Death Egg assets\n"
        "S1 objects: native prototype object table and preserved S1 reference streams remain available\n"
        "S2 objects: translated DEZ_1 placement stream embedded at 0x132000\n"
        f"S2 DEZ_1 source_sha1={dez_objects['source_sha1']}\n"
        f"S2 DEZ_1 translated_sha1={dez_objects['translated_sha1']}\n"
        f"S2 DEZ_1 placements={dez_objects['placements']}\n"
        f"S2 DEZ_1 translation_counts={json.dumps(dez_objects['counts'], sort_keys=True)}\n"
        "SS1 rings: no DEZ_1 ring placement records; native S1 ring handler remains active\n"
        "Gameplay status: build and boot must be visually tested in BlastEm\n"
        "asset_manifest:\n"
        f"{asset_manifest}\n"
        f"object_manifest={OBJECT_IMPORT_MANIFEST}\n"
    )
    print(f"output={OUTPUT}")
    print(f"desktop_output={DESKTOP_OUTPUT}")
    print(f"size={len(rom)} sha1={hashlib.sha1(rom).hexdigest()}")
    print(f"checksum=0x{checksum(rom):04X}")
    print("rev01_imports=" + ",".join(imported_palettes))
    print("rev01_zone_imports=" + ",".join(imported_layout))


if __name__ == "__main__":
    build()
