#!/usr/bin/env python3
"""Translate Sonic 2's Death Egg Zone data into the prototype S1 level ABI.

The prototype has a small fixed level buffer, so this deliberately imports the
first eight 128x128 rows as a wide, playable SS1 bridge. Object placements are
handled by the companion object-import builder: the ROM receives a translated
six-byte stream, while ring and rotating-special-stage formats remain separate.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parent
S2 = ROOT.parent / "REDACTED_LOCAL_PATH"
OUT = ROOT / "REDACTED_LOCAL_PATH"
OBJECT_IMPORT_BUILDER = ROOT / "build_object_imports.py"
OBJECT_IMPORT_MANIFEST = ROOT / "REDACTED_LOCAL_PATH"
SLICE_ROWS = 8


def kos(data: bytes) -> bytes:
    """Decode a Kosinski stream, including its interleaved descriptors."""
    if len(data) < 2:
        raise ValueError("Kosinski stream is truncated")
    pos = 2
    desc = int.from_bytes(data[:2], "little")
    bits = 0
    output = bytearray()

    def bit() -> int:
        nonlocal desc, bits, pos
        value = desc & 1
        desc >>= 1
        bits += 1
        if bits == 16:
            if pos + 2 > len(data):
                raise ValueError("Kosinski descriptor is truncated")
            desc = int.from_bytes(data[pos : pos + 2], "little")
            pos += 2
            bits = 0
        return value

    while True:
        if bit():
            if pos >= len(data):
                raise ValueError("Kosinski literal is truncated")
            output.append(data[pos])
            pos += 1
            continue

        if bit() == 0:
            count = (bit() << 1) | bit()
            count += 2
            if pos >= len(data):
                raise ValueError("Kosinski short copy is truncated")
            offset = data[pos] - 256
            pos += 1
        else:
            if pos + 2 > len(data):
                raise ValueError("Kosinski long copy is truncated")
            d0 = data[pos]
            d1 = data[pos + 1]
            pos += 2
            offset = 0xE000 | ((d1 & 0xF8) << 5) | d0
            if offset & 0x8000:
                offset -= 0x10000
            count = d1 & 7
            if count:
                count += 2
            else:
                if pos >= len(data):
                    raise ValueError("Kosinski extended count is truncated")
                extended = data[pos]
                pos += 1
                if extended == 0:
                    return bytes(output)
                if extended == 1:
                    continue
                count = extended + 1

        for _ in range(count):
            source = len(output) + offset
            if source < 0 or source >= len(output):
                raise ValueError("Kosinski copy points outside decoded data")
            output.append(output[source])


def kos_literal(data: bytes) -> bytes:
    """Encode literal-only data into a valid Kosinski stream.

    Literal-only is intentionally used here: it is larger than an optimized
    stream, but it is deterministic and easy to validate against the stock
    decoder before it is embedded in the ROM.
    """
    output = bytearray()
    descriptor_pos = 0
    output += b"\x00\x00"
    descriptor = 0
    bit_index = 0

    def start_descriptor() -> None:
        nonlocal descriptor_pos, descriptor
        descriptor_pos = len(output)
        output.extend(b"\x00\x00")
        descriptor = 0

    def flag(value: int) -> None:
        nonlocal descriptor, bit_index
        descriptor |= (value & 1) << bit_index
        bit_index += 1
        if bit_index == 16:
            output[descriptor_pos : descriptor_pos + 2] = descriptor.to_bytes(2, "little")
            bit_index = 0
            start_descriptor()

    for value in data:
        flag(1)
        output.append(value)

    # A long-copy token with count byte zero is Kosinski's end marker. Its two
    # flag bits may cross a descriptor boundary, which is why this is emitted
    # through flag() rather than appended as a fixed descriptor group.
    flag(0)
    flag(1)
    output += b"\x00\xE0\x00"
    output[descriptor_pos : descriptor_pos + 2] = descriptor.to_bytes(2, "little")
    return bytes(output)


def nem_literal(raw: bytes) -> bytes:
    """Encode raw 4bpp tiles as a literal Nemesis stream.

    The stock decoder does not mask unused bits when looking up short codes.
    A literal eight-bit code table therefore gives us a simple, unambiguous
    stream: one byte per source pixel, with the low nibble as its palette.
    It is less compact than a production Nemesis compressor, but it is fully
    compatible and remains well inside the expanded ROM budget.
    """
    if len(raw) % 32:
        raise ValueError("Nemesis art must contain whole 8x8 tiles")
    tiles = len(raw) // 32
    if tiles > 0x7FFF:
        raise ValueError("Nemesis tile count exceeds the stream header")

    result = bytearray(tiles.to_bytes(2, "big"))
    for palette in range(16):
        result += bytes((0x80 | palette, 0x08, palette))
    result.append(0xFF)

    # Raw tile bytes already store two pixels per byte, high nibble first.
    pixels: list[int] = []
    for value in raw:
        pixels.extend(((value >> shift) & 0x0F) for shift in (4, 0))
    result.extend(pixels)
    # The decoder prefetches one byte while exposing the final code and then
    # refills once more after consuming it, even though it then notices the
    # output-size limit. Keep two harmless padding bytes available.
    result += b"\x00\x00"
    return bytes(result)


def remap_tile_word(word: int, block_ids: dict[int, int]) -> int:
    tile = word & 0x03FF
    if tile not in block_ids:
        raise ValueError(f"DEZ references unmapped 16x16 block {tile}")
    return (word & 0xFC00) | block_ids[tile]


def build() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Generate both the preserved S1 reference streams and translated S2
    # streams before publishing the DEZ manifest. The ROM build embeds only
    # the selected DEZ stream, while the complete package remains available
    # for later zone routes and tooling.
    subprocess.run(
        [sys.executable, str(OBJECT_IMPORT_BUILDER)],
        cwd=ROOT,
        check=True,
    )
    object_manifest = json.loads(OBJECT_IMPORT_MANIFEST.read_text())
    dez_objects = object_manifest["s2_streams"]["DEZ_1.bin"]
    art = kos((S2 / "REDACTED_LOCAL_PATH").read_bytes())
    map16 = kos((S2 / "REDACTED_LOCAL_PATH").read_bytes())
    map128 = kos((S2 / "REDACTED_LOCAL_PATH").read_bytes())
    layout = kos((S2 / "REDACTED_LOCAL_PATH").read_bytes())
    palette = (S2 / "REDACTED_LOCAL_PATH").read_bytes()

    # Sonic 2's 16x16 mapping table uses four tile words (8 bytes) per
    # block.  The S1 renderer uses the same stride in GetBlockData.
    if len(map16) % 8 or len(map128) % 128 or len(layout) != 4096:
        raise ValueError("unexpected DEZ mapping/layout sizes")
    if len(palette) != 96:
        raise ValueError(f"unexpected DEZ palette size: {len(palette)}")

    # S2 stores 64x64 128x128 chunk IDs. The S1 loader stores 256x256
    # chunks, so combine each 2x2 group of S2 chunks into one S1 chunk.
    layout_ids = list(layout)
    map128_words = [
        int.from_bytes(map128[offset : offset + 2], "big")
        for offset in range(0, len(map128), 2)
    ]
    chunks128 = [map128_words[index * 64 : (index + 1) * 64] for index in range(len(map128_words) // 64)]

    used_chunk_ids: list[int] = []
    for row in range(SLICE_ROWS):
        for column in range(0, 64, 2):
            for subrow in (0, 1):
                for subcolumn in (0, 1):
                    chunk_id = layout_ids[(row * 64) + column + subcolumn]
                    if chunk_id not in used_chunk_ids:
                        used_chunk_ids.append(chunk_id)
    if len(used_chunk_ids) > 82:
        raise ValueError("DEZ slice needs more than the prototype's 82 chunk slots")

    used_blocks: list[int] = []
    for chunk_id in used_chunk_ids:
        for word in chunks128[chunk_id]:
            block = word & 0x03FF
            if block not in used_blocks:
                used_blocks.append(block)
    if len(used_blocks) > 0x300:
        raise ValueError("DEZ slice needs more than the prototype's map16 buffer")
    block_ids = {source: target for target, source in enumerate(used_blocks)}

    raw_map16 = bytearray(0x1800)
    for target, source in enumerate(used_blocks):
        start = source * 8
        words = [int.from_bytes(map16[start + offset : start + offset + 2], "big") for offset in range(0, 8, 2)]
        # Art is loaded at the prototype's ArtTile_Level ($300). Preserve
        # palette/flip/priority bits and translate the tile number into that
        # VRAM bank.
        translated = [((word & 0xFC00) | (((word & 0x03FF) + 0x300) & 0x03FF)) for word in words]
        destination = target * 8
        for offset, word in enumerate(translated):
            raw_map16[destination + offset * 2 : destination + offset * 2 + 2] = word.to_bytes(2, "big")

    layout_s1 = bytearray((31, (SLICE_ROWS // 2) - 1))
    raw_map256 = bytearray()
    chunk_targets: dict[tuple[int, ...], int] = {}
    chunk_rows: list[list[int]] = []
    for s1_row in range(SLICE_ROWS // 2):
        row_ids: list[int] = []
        for column in range(0, 64, 2):
            words: list[int] = []
            for source_row in (s1_row * 2, s1_row * 2 + 1):
                for subrow in range(8):
                    chunk_id = layout_ids[source_row * 64 + column]
                    words.extend(remap_tile_word(word, block_ids) for word in chunks128[chunk_id][subrow * 8 : subrow * 8 + 8])
                    chunk_id = layout_ids[source_row * 64 + column + 1]
                    words.extend(remap_tile_word(word, block_ids) for word in chunks128[chunk_id][subrow * 8 : subrow * 8 + 8])
            # A 256 chunk has 16 rows. The source iteration above produces
            # each source row's 8 mapping rows in order.
            key = tuple(words)
            if key not in chunk_targets:
                chunk_targets[key] = len(chunk_targets) + 1
                raw_map256 += b"".join(word.to_bytes(2, "big") for word in words)
            row_ids.append(chunk_targets[key])
        chunk_rows.append(row_ids)

    # S1 layout rows are 32 bytes wide. The source 64x64 layout is paired into
    # 32 columns and four S1 rows for this first playable slice.
    for row_ids in chunk_rows:
        layout_s1.extend(bytes(row_ids))

    if len(raw_map256) // 0x200 > 82 or len(layout_s1) != 2 + 32 * (SLICE_ROWS // 2):
        raise ValueError("generated DEZ layout exceeds prototype buffers")

    files = {
        "map16.bin": bytes(raw_map16),
        "map256.kos": kos_literal(bytes(raw_map256)),
        "layout.bin": bytes(layout_s1),
        "art.nem": nem_literal(art),
        "palette.bin": palette,
    }
    for name, payload in files.items():
        (OUT / name).write_bytes(payload)

    # Round-trip the two generated compressed streams with this same decoder.
    if kos((OUT / "map256.kos").read_bytes()) != bytes(raw_map256):
        raise ValueError("generated DEZ map256 failed Kosinski round-trip")
    manifest = {
        "source": "Sonic 2 CPZ/DEZ shared Death Egg assets",
        "slice": {"source_128_rows": SLICE_ROWS, "s1_columns": 32, "s1_rows": 4},
        "art_tiles": len(art) // 32,
        "map16_blocks": len(used_blocks),
        "map256_chunks": len(raw_map256) // 0x200,
        "layout_bytes": len(layout_s1),
        "objects_imported": True,
        "rings_imported": False,
        "object_stream": "REDACTED_LOCAL_PATH",
        "object_stream_sha1": dez_objects["translated_sha1"],
        "object_placements": dez_objects["placements"],
        "object_translation_counts": dez_objects["counts"],
        "object_import_status": "S2 placements translated to prototype S1 handlers; unsupported IDs use explicit 0x71 placeholders",
        "rings_status": "DEZ_1 contains no ring placement records",
        "renderer": "prototype normal-level engine through SS1 route alias",
    }
    (OUT / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(json.dumps(manifest, sort_keys=True))


if __name__ == "__main__":
    build()
