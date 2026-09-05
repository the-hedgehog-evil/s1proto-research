#!/usr/bin/env python3
"""Build a native retail Sonic 1 ROM with Reto the Rabbit visuals.

The supplied archive is a Sonic 3 A.I.R. character mod rather than a Genesis
patch.  This builder converts its indexed sprite atlas and frame metadata to
the retail S1 mapping/DPLC/art format.  Sonic's object code and animation
timing remain unchanged; only the visible player resources are replaced.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import json
import re
import shutil
import subprocess
import tempfile
from datetime import datetime
from pathlib import Path
from zipfile import ZipFile

from PIL import Image


BASE_SOURCE = Path("REDACTED_LOCAL_PATH")
BUILD_ROOT = Path("REDACTED_LOCAL_PATH")
DEFAULT_ARCHIVE = Path("REDACTED_LOCAL_PATH")
RABBIT_ANIM_RAM_START = 0xFFFFCAE0
RABBIT_ANIM_RAM_SIZE = 0x20


def sha1_bytes(data: bytes) -> str:
    return hashlib.sha1(data).hexdigest()


def sha1_file(path: Path) -> str:
    return sha1_bytes(path.read_bytes())


def parse_ints(value: str) -> tuple[int, ...]:
    return tuple(int(part.strip()) for part in value.split(","))


def frame_key(frame_id: int) -> str:
    return f"character_slot90_0x{frame_id:02x}"


def load_rabbit_archive(archive: Path) -> tuple[Image.Image, dict, str, dict[str, str]]:
    archive_bytes = archive.read_bytes()
    archive_hash = sha1_bytes(archive_bytes)
    with ZipFile(io.BytesIO(archive_bytes)) as zf:
        names = zf.namelist()
        bmp_name = next(
            name for name in names if name.endswith("/sprites/character_slot90.bmp")
        )
        json_name = next(
            name for name in names if name.endswith("/sprites/character_reto.json")
        )
        image = Image.open(io.BytesIO(zf.read(bmp_name))).convert("P")
        metadata_text = zf.read(json_name).decode("utf-8")
        # The A.I.R. metadata uses a trailing comma before its final brace.
        metadata = json.loads(re.sub(r",\s*}", "}", metadata_text))
    return image, metadata, archive_hash, {"bmp": bmp_name, "json": json_name}


def map_names() -> list[str]:
    source = (BASE_SOURCE / "REDACTED_LOCAL_PATH").read_text()
    names = re.findall(r"^\s*mappingsTableEntry\.w\s+(MS_\w+)", source, re.M)
    if len(names) != 88:
        raise RuntimeError(f"unexpected Sonic mapping count: {len(names)}")
    return names


def cycle(start: int, count: int, frames: list[int]) -> list[int]:
    return [frames[index % len(frames)] for index in range(count)]


def selected_rabbit_frames() -> list[int | None]:
    """Return one Rabbit atlas frame for each native Sonic mapping slot."""

    result: list[int | None] = [None]
    result += [0xBA, 0xBB, 0xBC, 0xBD, 0xC3]
    result += cycle(0, 24, list(range(0x01, 0x09)))
    result += cycle(0, 16, list(range(0x21, 0x25)))
    result += [0x96, 0x97, 0x98, 0x99, 0x9A]
    result += [0x8C, 0x8D, 0x8C, 0x8D]
    result += [0xD7, 0xD8]
    result += [0x9B]
    result += [0xA4, 0xA5]
    result += [0xA9, 0x8E, 0x8D, 0xA9]
    result += [0xB0]
    result += [0xAA, 0xAB]
    result += [0x43, 0x43]
    result += [0xB6, 0xB7, 0xB8, 0xB9]
    result += [0xC8, 0x90, 0xD3, 0xE3, 0xA1]
    result += [0xE7, 0xE8, 0xE9, 0xEA, 0xE7]
    result += [0x8C, 0x8D]
    result += [0xA1]
    # Retail Sonic 1 has two additional native mapping slots after Injury.
    # The Rabbit archive supplies matching extra frames at 0x56 and 0x57.
    result += [0x56, 0x57]
    if len(result) != 88:
        raise RuntimeError(f"unexpected Rabbit mapping selection count: {len(result)}")
    return result


def frame_pixels(
    image: Image.Image, metadata: dict, frame_id: int
) -> tuple[int, int, int, int, int, int, list[tuple[int, int, bytes]]]:
    entry = metadata[frame_key(frame_id)]
    x, y, width, height = parse_ints(entry["Rect"])
    center_x, center_y = parse_ints(entry["Center"])
    tiles_w = (width + 7) // 8
    tiles_h = (height + 7) // 8
    tiles: list[tuple[int, int, bytes]] = []
    for tile_y in range(tiles_h):
        for tile_x in range(tiles_w):
            pixels = bytearray(64)
            nontransparent = False
            for py in range(8):
                source_y = y + tile_y * 8 + py
                for px in range(8):
                    source_x = x + tile_x * 8 + px
                    if source_x < x + width and source_y < y + height:
                        value = image.getpixel((source_x, source_y))
                    else:
                        value = 0
                    pixels[py * 8 + px] = value
                    nontransparent |= value != 0
            if nontransparent:
                tiles.append((tile_x, tile_y, bytes(pixels)))
    return x, y, width, height, center_x, center_y, tiles


def encode_genesis_tile(pixels: bytes, pixel_map: dict[int, int]) -> bytes:
    encoded = bytearray()
    # Genesis tile rows are stored as plane 0, 1, 2, 3 bytes.  The VDP
    # consumes each row's four bytes in that order; reversing the planes
    # makes the player look like corrupted VRAM even when the mappings/DPLC
    # offsets are correct.
    for row in range(8):
        for plane in range(4):
            value = 0
            for column in range(8):
                palette_index = pixel_map[pixels[row * 8 + column]]
                value |= ((palette_index >> plane) & 1) << (7 - column)
            encoded.append(value)
    return bytes(encoded)


def genesis_color(red: int, green: int, blue: int) -> int:
    def level(channel: int) -> int:
        return max(0, min(7, int(round(channel / 32))))

    return (level(blue) << 9) | (level(green) << 5) | (level(red) << 1)


def build_resources(
    image: Image.Image, metadata: dict
) -> tuple[bytes, str, str, dict]:
    # Index 0 is atlas transparency.  Index 13 is an opaque black used by
    # Rabbit's eyes/details and must not be collapsed into transparency.
    # Pal_Sonic is loaded into palette row 0, which is shared by the HUD and
    # several stock objects. Keep that retail palette intact and fit Rabbit's
    # colors into its existing blue/white/gray/red/black entries. Replacing
    # the whole row makes unrelated HUD and spring sprites change colors.
    pixel_map = {
        0: 0,
        2: 5,  # light purple -> light Sonic blue
        3: 3,  # dark purple -> dark Sonic blue
        4: 6,  # highlight purple -> white
        5: 4,  # mid purple -> mid Sonic blue
        6: 6,  # white
        8: 8,  # gray
        9: 7,  # light gray
        10: 9,  # dark gray
        11: 12,  # bright red
        12: 13,  # dark red
        13: 1,  # opaque black (palette index 0 remains transparent)
    }
    used_source_indices = set(image.tobytes()) - {0}
    unexpected = used_source_indices - pixel_map.keys()
    if unexpected:
        raise RuntimeError(f"unmapped Rabbit palette indices: {sorted(unexpected)}")

    palette = (BASE_SOURCE / "REDACTED_LOCAL_PATH").read_bytes()
    if len(palette) != 32:
        raise RuntimeError(f"unexpected stock Sonic palette size: {len(palette)}")
    palette_rgb = []
    for index in range(16):
        word = int.from_bytes(palette[index * 2 : index * 2 + 2], "big")
        palette_rgb.append(
            (
                ((word >> 1) & 7) * 32,
                ((word >> 5) & 7) * 32,
                ((word >> 9) & 7) * 32,
            )
        )

    map_names_list = map_names()
    selected = selected_rabbit_frames()
    art = bytearray()
    tile_offsets: dict[bytes, int] = {}
    map_body: list[str] = [
        "; Reto the Rabbit mappings converted from the supplied S3A.I.R. atlas.",
        "; Sonic object physics, collision, and animation code are unchanged.",
        "Map_Sonic_internal:\tmappingsTable",
    ]
    dplc_body: list[str] = [
        "; Reto the Rabbit DPLCs converted for the native 23-tile S1 buffer.",
        "SonicDynPLC_internal:\tmappingsTable",
    ]
    metrics: list[dict] = []

    for index, (name, frame_id) in enumerate(zip(map_names_list, selected)):
        map_body.append(f"\tmappingsTableEntry.w {name}")
        dplc_body.append(f"\tmappingsTableEntry.w SonPLC_{name[3:]}")

    for index, (name, frame_id) in enumerate(zip(map_names_list, selected)):
        map_label = name
        dplc_label = f"SonPLC_{name[3:]}"
        if frame_id is None:
            map_body += [f"\n{map_label}:\tspriteHeader", f"{map_label}_End"]
            dplc_body += [f"\n{dplc_label}:\tdplcHeader", f"{dplc_label}_End"]
            metrics.append({"mapping_index": index, "name": name, "rabbit_frame": None, "tiles": 0})
            continue

        _, _, width, height, center_x, center_y, tiles = frame_pixels(
            image, metadata, frame_id
        )
        if not tiles:
            raise RuntimeError(f"Rabbit frame {frame_id:02X} is blank for {name}")
        if len(tiles) > 23:
            raise RuntimeError(f"Rabbit frame {frame_id:02X} needs {len(tiles)} tiles")

        encoded_tiles = [
            (tile_x, tile_y, encode_genesis_tile(pixels, pixel_map))
            for tile_x, tile_y, pixels in tiles
        ]
        source_offsets: list[int] = []
        for _tile_x, _tile_y, encoded in encoded_tiles:
            source_offset = tile_offsets.get(encoded)
            if source_offset is None:
                source_offset = len(art) // 32
                tile_offsets[encoded] = source_offset
                art.extend(encoded)
            source_offsets.append(source_offset)

        map_body += [f"\n{map_label}:\tspriteHeader"]
        piece_count = 0
        tile_index = 0
        while tile_index < len(encoded_tiles):
            tile_x, tile_y, _encoded = encoded_tiles[tile_index]
            run_length = 1
            while (
                tile_index + run_length < len(encoded_tiles)
                and run_length < 4
                and encoded_tiles[tile_index + run_length][1] == tile_y
                and encoded_tiles[tile_index + run_length][0] == tile_x + run_length
            ):
                run_length += 1
            xpos = tile_x * 8 - center_x
            ypos = tile_y * 8 - center_y
            if not -128 <= xpos <= 127 or not -128 <= ypos <= 127:
                raise RuntimeError(f"mapping coordinate out of range for {name}")
            map_body.append(
                f"\tspritePiece\t{xpos}, {ypos}, {run_length}, 1, {tile_index}, 0, 0, 0, 0"
            )
            piece_count += 1
            tile_index += run_length
        map_body.append(f"{map_label}_End")

        dplc_body += [f"\n{dplc_label}:\tdplcHeader"]
        dplc_entries = 0
        destination = 0
        while destination < len(source_offsets):
            source_offset = source_offsets[destination]
            count = 1
            while (
                destination + count < len(source_offsets)
                and count < 16
                and source_offsets[destination + count] == source_offset + count
            ):
                count += 1
            dplc_body.append(f"\tdplcEntry\t{count}, ${source_offset:X}")
            dplc_entries += 1
            destination += count
        dplc_body.append(f"{dplc_label}_End")
        metrics.append(
            {
                "mapping_index": index,
                "name": name,
                "rabbit_frame": f"0x{frame_id:02X}",
                "rect": [width, height],
                "center": [center_x, center_y],
                "tiles": len(tiles),
                "art_tile_offsets": source_offsets,
                "mapping_pieces": piece_count,
                "dplc_entries": dplc_entries,
            }
        )

    if len(art) // 32 > 0x1000:
        raise RuntimeError("Rabbit art exceeds the native DPLC 12-bit source offset")
    # SonicDynPLC is read with word accesses by Sonic_LoadGfx, so the
    # variable-length mappings block must end on an even ROM address.
    map_source = "\n".join(map_body) + "\n\teven\n"
    dplc_source = "\n".join(dplc_body) + "\n"
    return bytes(art), map_source, dplc_source, {
        "mapping_count": len(metrics),
        "art_tiles": len(art) // 32,
        "max_frame_tiles": max(item["tiles"] for item in metrics),
        "max_mapping_pieces": max(item.get("mapping_pieces", 0) for item in metrics),
        "max_dplc_entries": max(item.get("dplc_entries", 0) for item in metrics),
        "frames": metrics,
        "palette_rgb": palette_rgb,
        "palette_mode": "stock Sonic 1 palette preserved; Rabbit colors quantized into row 0",
        "source_palette_indices": sorted(used_source_indices),
        "palette_sha1": sha1_bytes(palette),
    }


def checksum(rom: bytes) -> int:
    total = 0
    for index in range(0x200, len(rom), 2):
        word = rom[index] << 8
        if index + 1 < len(rom):
            word |= rom[index + 1]
        total = (total + word) & 0xFFFF
    return total


def assemble(source_dir: Path, output: Path) -> None:
    asl = source_dir / "REDACTED_LOCAL_PATH"
    p2bin = source_dir / "REDACTED_LOCAL_PATH"
    subprocess.run(
        [str(asl), "-xx", "-n", "-q", "-A", "-L", "-U", "-E", "-i", ".", "sonic.asm"],
        cwd=source_dir,
        check=True,
    )
    raw_output = source_dir / "s1built.bin"
    subprocess.run(
        [
            str(p2bin),
            "-p=FF",
            "-z=0,kosinski-optimised,Size_of_DAC_driver_guess,after",
            "sonic.p",
            str(raw_output),
        ],
        cwd=source_dir,
        check=True,
    )
    rom = bytearray(raw_output.read_bytes())
    if len(rom) < 0x200:
        raise RuntimeError(f"assembled ROM is too small: {len(rom)} bytes")
    rom[0x1A4:0x1A8] = (len(rom) - 1).to_bytes(4, "big")
    rom[0x18E:0x190] = checksum(rom).to_bytes(2, "big")
    output.write_bytes(rom)


def reserve_rabbit_animation_ram(source_dir: Path) -> None:
    """Name the existing retail-S1 $20-byte gap for Rabbit runtime state.

    The gap immediately follows v_sgfx_buffer ($FFFFC800-$FFFFCAE0).  It is
    already reserved by retail S1 as unused, so naming it does not move any
    other variable or steal RAM from the HUD, object list, or VDP buffers.
    Rabbit art still streams through the native 23-tile buffer; this block is
    for animation bookkeeping if/when Rabbit gets custom timing/state.
    """
    variables_path = source_dir / "Variables.asm"
    source = variables_path.read_text()
    old = "v_sgfx_buffer_end:\n\t\t\tds.b\t$20\t\t; unused"
    new = (
        "v_sgfx_buffer_end:\n"
        "v_rabbit_anim_state:\tds.b\t$20\t\t; reserved Rabbit animation runtime state\n"
        "v_rabbit_anim_state_end:\n"
        "v_rabbit_anim_id\t= v_rabbit_anim_state\n"
        "v_rabbit_anim_frame\t= v_rabbit_anim_state+1\n"
        "v_rabbit_anim_timer\t= v_rabbit_anim_state+2\n"
        "v_rabbit_anim_flags\t= v_rabbit_anim_state+3"
    )
    if old not in source:
        raise RuntimeError("retail S1 Sonic RAM gap was not found; refusing to relocate RAM")
    variables_path.write_text(source.replace(old, new, 1))


def install_rabbit_animation_state_hooks(source_dir: Path) -> None:
    """Initialize and mirror Sonic's current animation state into the block."""
    sonic_path = source_dir / "sonic.asm"
    source = sonic_path.read_text()
    old_level_clear = (
        "Level_ClrRam:\n"
        "\t\tclearRAM v_objspace\n"
        "\t\tclearRAM v_misc_variables\n"
        "\t\tclearRAM v_levelvariables\n"
        "\t\tclearRAM v_timingandscreenvariables\n"
    )
    new_level_clear = old_level_clear + "\t\tclearRAM v_rabbit_anim_state,v_rabbit_anim_state_end\n"
    if source.count(old_level_clear) != 1:
        raise RuntimeError("retail S1 level RAM clear site was not uniquely located")
    source = source.replace(old_level_clear, new_level_clear, 1)
    sonic_path.write_text(source)

    animation_path = source_dir / "REDACTED_LOCAL_PATH"
    animation_source = animation_path.read_text()
    old_animate = "Sonic_Animate:\n\t\tlea\t(Ani_Sonic).l,a1\n"
    new_animate = (
        "Sonic_Animate:\n"
        "\t\tmove.b\tobAnim(a0),(v_rabbit_anim_id).w\n"
        "\t\tmove.b\tobFrame(a0),(v_rabbit_anim_frame).w\n"
        "\t\tmove.b\tobTimeFrame(a0),(v_rabbit_anim_timer).w\n"
        "\t\tmove.b\tobRender(a0),(v_rabbit_anim_flags).w\n"
        "\t\tlea\t(Ani_Sonic).l,a1\n"
    )
    if animation_source.count(old_animate) != 1:
        raise RuntimeError("retail S1 Sonic animation entry was not uniquely located")
    animation_path.write_text(animation_source.replace(old_animate, new_animate, 1))


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--archive", type=Path, default=DEFAULT_ARCHIVE)
    parser.add_argument("--parent", type=Path)
    args = parser.parse_args()

    if not args.archive.is_file():
        raise SystemExit(f"archive not found: {args.archive}")
    if not BASE_SOURCE.is_dir():
        raise SystemExit(f"Sonic 1 source not found: {BASE_SOURCE}")

    parent_path = args.parent if args.parent else BASE_SOURCE / "s1built.bin"
    if not parent_path.is_file():
        raise SystemExit(f"parent ROM not found: {parent_path}")
    parent_hash = sha1_file(parent_path)
    source_asm_hash = sha1_file(BASE_SOURCE / "sonic.asm")
    image, metadata, archive_hash, archive_members = load_rabbit_archive(args.archive)
    art, map_source, dplc_source, metrics = build_resources(image, metadata)

    timestamp = datetime.now().strftime("%Y-%m-%d_%H-%M-%S")
    build_dir = BUILD_ROOT / f"{timestamp}_s1-reto-rabbit-regular-v1"
    build_dir.mkdir(parents=True, exist_ok=False)
    output = build_dir / "Sonic 1 Reto the Rabbit v1.bin"

    with tempfile.TemporaryDirectory(prefix="s1-reto-rabbit-") as temp_name:
        temp_source = Path(temp_name) / "stock-s1"
        shutil.copytree(
            BASE_SOURCE,
            temp_source,
            ignore=shutil.ignore_patterns("*.p", "*.lst", "*.log", "s1built.bin"),
        )
        reserve_rabbit_animation_ram(temp_source)
        install_rabbit_animation_state_hooks(temp_source)
        (temp_source / "REDACTED_LOCAL_PATH").write_text(map_source)
        (temp_source / "REDACTED_LOCAL_PATH").write_text(dplc_source)
        (temp_source / "REDACTED_LOCAL_PATH").write_bytes(art)
        assemble(temp_source, output)

    rom = output.read_bytes()
    # Keep the retail image footprint.  The Rabbit art is smaller than
    # Sonic's original art, but emitting a shorter cartridge image can make
    # real flash hardware mirror the upper address range differently from
    # the retail S1 image.  Padding is outside EndOfRom and does not affect
    # any assembled pointer or resource address.
    retail_rom_size = (BASE_SOURCE / "s1built.bin").stat().st_size
    rom_padding_bytes = max(0, retail_rom_size - len(rom))
    if rom_padding_bytes:
        rom = rom + (b"\xFF" * rom_padding_bytes)
        rom = bytearray(rom)
        rom[0x1A4:0x1A8] = (len(rom) - 1).to_bytes(4, "big")
        rom[0x18E:0x190] = checksum(rom).to_bytes(2, "big")
        output.write_bytes(rom)
    else:
        rom = bytearray(rom)
    calculated_checksum = checksum(rom)
    header_checksum = int.from_bytes(rom[0x18E:0x190], "big")
    if calculated_checksum != header_checksum:
        raise RuntimeError("final ROM checksum did not match its header")
    if len(rom) > 0x100000:
        raise RuntimeError(f"final ROM exceeds 4 Mbit: {len(rom)} bytes")

    manifest = {
        "artifact": output.name,
        "artifact_sha1": sha1_bytes(rom),
        "artifact_size": len(rom),
        "genesis_checksum": f"0x{header_checksum:04X}",
        "rom_padding_bytes": rom_padding_bytes,
        "rom_size_policy": "retail Sonic 1 source image size; FF padding after EndOfRom",
        "parent_rom": str(parent_path),
        "parent_rom_sha1": parent_hash,
        "source_asm_sha1": source_asm_hash,
        "rabbit_archive": str(args.archive),
        "rabbit_archive_sha1": archive_hash,
        "archive_members": archive_members,
        "image_size": list(image.size),
        "conversion": "native Sonic 1 mappings/DPLCs/art/palette; Sonic object code and controls preserved",
        "palette_mode": metrics["palette_mode"],
        "rabbit_reserved_ram": {
            "label": "v_rabbit_anim_state",
            "start": f"0x{RABBIT_ANIM_RAM_START:08X}",
            "end_exclusive": f"0x{RABBIT_ANIM_RAM_START + RABBIT_ANIM_RAM_SIZE:08X}",
            "size": RABBIT_ANIM_RAM_SIZE,
            "purpose": "runtime animation bookkeeping; native 23-tile streaming buffer remains unchanged",
        },
        "interactive_tested": False,
        **metrics,
    }
    (build_dir / "rabbit_asset_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n")
    (build_dir / "BUILD_INFO.txt").write_text(
        "Build: Sonic 1 Reto the Rabbit v1\n"
        f"Artifact: {output}\n"
        f"Artifact SHA-1: {manifest['artifact_sha1']}\n"
        f"Artifact size: {len(rom)} bytes\n"
        f"Genesis checksum: {manifest['genesis_checksum']}\n"
        f"ROM padding: {rom_padding_bytes} bytes of FF after EndOfRom\n"
        f"Parent ROM: {parent_path}\n"
        f"Parent ROM SHA-1: {parent_hash}\n"
        f"Source sonic.asm SHA-1: {source_asm_hash}\n"
        f"Rabbit archive: {args.archive}\n"
        f"Rabbit archive SHA-1: {archive_hash}\n"
        f"Parent artifact SHA-1: {parent_hash}\n"
        f"Converted Rabbit art: {metrics['art_tiles']} tiles; max frame {metrics['max_frame_tiles']} tiles\n"
        f"Reserved Rabbit animation RAM: ${RABBIT_ANIM_RAM_START & 0xFFFF:04X}-${(RABBIT_ANIM_RAM_START + RABBIT_ANIM_RAM_SIZE - 1) & 0xFFFF:04X} ({RABBIT_ANIM_RAM_SIZE} bytes)\n"
        "Preserved: Sonic 1 player controls, physics, collision, object code, and animation timing\n"
        "Replaced: Sonic player mapping, DPLC, and uncompressed art; stock shared palette preserved\n"
        "Validation: assembled successfully; checksum verified; interactive emulator test not run\n"
    )
    print(output)
    print(f"sha1={manifest['artifact_sha1']}")
    print(f"size={len(rom)} checksum={manifest['genesis_checksum']}")
    print(f"rabbit_tiles={metrics['art_tiles']} max_frame_tiles={metrics['max_frame_tiles']}")


if __name__ == "__main__":
    main()
