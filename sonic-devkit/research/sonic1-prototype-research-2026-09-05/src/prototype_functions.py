"""Original analysis functions for prototype binary and format examples."""

from __future__ import annotations

from dataclasses import asdict
from typing import Iterable, Sequence

from .prototype_defs import DATA_START, HEADER_CHECKSUM, HEADER_REGION


def u8(data: bytes, offset: int) -> int:
    return data[offset]


def u16(data: bytes, offset: int) -> int:
    return (data[offset] << 8) | data[offset + 1]


def u24(data: bytes, offset: int) -> int:
    return (data[offset] << 16) | (data[offset + 1] << 8) | data[offset + 2]


def u32(data: bytes, offset: int) -> int:
    return (
        (data[offset] << 24)
        | (data[offset + 1] << 16)
        | (data[offset + 2] << 8)
        | data[offset + 3]
    )


def text(data: bytes, offset: int, length: int) -> str:
    return data[offset : offset + length].decode("ascii", errors="replace").rstrip(" ")


def read_header(data: bytes):
    """Read the fields used by the prototype provenance report."""

    from .prototype_defs import Header

    return Header(
        system=text(data, 0x100, 16),
        copyright=text(data, 0x110, 16),
        domestic_title=text(data, 0x120, 48),
        international_title=text(data, 0x150, 48),
        serial=text(data, 0x180, 14),
        stored_checksum=u16(data, HEADER_CHECKSUM),
        rom_start=u32(data, 0x1A0),
        rom_end=u32(data, 0x1A4),
        ram_start=u32(data, 0x1A8),
        ram_end=u32(data, 0x1AC),
        region=text(data, HEADER_REGION, 16),
    )


def genesis_checksum(data: bytes) -> int:
    """Calculate the ordinary big-endian Genesis checksum over ROM data."""

    total = 0
    for offset in range(DATA_START, len(data) - 1, 2):
        total = (total + u16(data, offset)) & 0xFFFF
    return total


def parse_zone_record(data: bytes, offset: int):
    """Decode the prototype's 16-byte packed level-header shape."""

    from .prototype_defs import ZoneRecord

    return ZoneRecord(
        plc_primary=u8(data, offset),
        level_art_pointer=u24(data, offset + 1),
        plc_secondary=u8(data, offset + 4),
        map16_pointer=u24(data, offset + 5),
        map256_pointer=u32(data, offset + 8),
        music_id=u8(data, offset + 13),
        palette_id=u8(data, offset + 14),
        palette_id_copy=u8(data, offset + 15),
    )


def parse_zone_table(data: bytes, table_offset: int, count: int = 6):
    return [parse_zone_record(data, table_offset + index * 0x10) for index in range(count)]


def parse_object_record(data: bytes, offset: int):
    """Decode a six-byte X/Y/object-ID/subtype placement record."""

    from .prototype_defs import ObjectRecord

    return ObjectRecord(
        x=u16(data, offset),
        y=u16(data, offset + 2),
        object_id=u8(data, offset + 4),
        subtype=u8(data, offset + 5),
    )


def map256_from_map128(chunks: Sequence[bytes]) -> bytes:
    """Combine four 8x8 Map128 chunks into one 16x16 Map256 chunk.

    The function operates on the raw `$80` and `$200` byte contracts discussed
    in the public S1/S2 format comparison. It assumes each block ID occupies
    two bytes, so a row is 16 bytes in Map128 and 32 bytes in Map256.
    """

    if len(chunks) != 4 or any(len(chunk) != 0x80 for chunk in chunks):
        raise ValueError("expected four 0x80-byte Map128 chunks")
    output = bytearray()
    for top in (0, 2):
        for row in range(8):
            output.extend(chunks[top][row * 16 : row * 16 + 16])
            output.extend(chunks[top + 1][row * 16 : row * 16 + 16])
    return bytes(output)


def apply_gravity(position: tuple[int, int], velocity: tuple[int, int], direction: str, magnitude: int = 0x38):
    """Advance a point using the generic gravity-vector test model."""

    from .prototype_defs import gravity_vector

    gx, gy = gravity_vector(direction, magnitude)
    vx, vy = velocity
    px, py = position
    return (px + vx + gx, py + vy + gy), (vx + gx, vy + gy)


def as_jsonable(value):
    """Convert the small dataclasses used by report tools to dictionaries."""

    if hasattr(value, "__dataclass_fields__"):
        return asdict(value)
    if isinstance(value, Iterable) and not isinstance(value, (bytes, str)):
        return [as_jsonable(item) for item in value]
    return value
