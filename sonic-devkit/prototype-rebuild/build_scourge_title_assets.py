#!/usr/bin/env python3
"""Build deterministic Genesis title-screen art for the Scourge prototype ROM."""

from __future__ import annotations

import argparse
import struct
from pathlib import Path

from PIL import Image, ImageDraw


WIDTH, HEIGHT = 320, 224
NATIVE_WIDTH, NATIVE_HEIGHT = 304, 220
TILE = 8
PLANE_COLUMNS, PLANE_ROWS = 64, 32
GENESIS_LEVELS = tuple(round(i * 255 / 7) for i in range(8))
BLACK = (0, 0, 0)


RETAIL_FONT_PATH = Path(__file__).resolve().parents[1] / "REDACTED_LOCAL_PATH"
RETAIL_FONT_DATA = RETAIL_FONT_PATH.read_bytes()
PROMPT_SHEET_PATH = Path("REDACTED_LOCAL_PATH")
COPYRIGHT_GLYPH = ("01110", "10001", "10111", "10100", "10111", "10001", "01110")
GOLD = (255, 215, 0)


def snap(rgb: tuple[int, int, int]) -> tuple[int, int, int]:
    return tuple(min(GENESIS_LEVELS, key=lambda level: abs(level - value)) for value in rgb)


def color_distance(a: tuple[int, int, int], b: tuple[int, int, int]) -> int:
    return sum((a[channel] - b[channel]) ** 2 for channel in range(3))


def logo_region(image: Image.Image) -> Image.Image:
    """Extract only the Scourge emblem from the supplied title screenshot.

    The reference is a complete GHZ title frame, so an edge flood-fill is not
    sufficient: water and scenery are enclosed by the wings and ribbon.  The
    mask below follows the emblem silhouette, then keeps the emblem's neutral,
    red, yellow, green, skin, and ring-blue pixels.  This leaves a genuinely
    black Genesis backdrop while retaining the logo's original pixel art.
    """

    pixels = image.load()
    snapped = [[snap(pixels[x, y]) for x in range(image.width)] for y in range(image.height)]
    region = Image.new("L", image.size, 0)
    mask = ImageDraw.Draw(region)
    # Wings, central ring/character, and the two ribbon tails.
    mask.polygon([(5, 40), (95, 58), (116, 92), (99, 123), (30, 106)], fill=255)
    mask.polygon([(10, 90), (95, 120), (105, 151), (26, 140)], fill=255)
    mask.polygon([(208, 59), (299, 39), (274, 97), (208, 120)], fill=255)
    mask.polygon([(208, 108), (291, 88), (263, 145), (205, 151)], fill=255)
    mask.ellipse((65, 20, 238, 173), fill=255)
    mask.polygon([(32, 113), (78, 106), (230, 108), (274, 130), (257, 185), (40, 185)], fill=255)

    result = Image.new("RGB", image.size, BLACK)
    output = result.load()
    for y in range(image.height):
        for x in range(image.width):
            if not region.getpixel((x, y)):
                continue
            red, green, blue = snapped[y][x]
            core = 68 < x < 237 and 20 < y < 175
            banner = 32 < x < 274 and 105 < y < 188
            white_area = (x < 112 or x > 190 or core) and y < 145
            neutral = (
                max(red, green, blue) - min(red, green, blue) < 28
                and min(red, green, blue) > 100
                and white_area
            )
            green_pixel = green > red + 20 and green >= blue - 20 and 90 < x < 220 and y < 150
            # The GHZ cliffs are orange (R=182,G=73,B=0 after snapping),
            # while the emblem's ribbon is the much purer Genesis red.
            red_pixel = red > 120 and green < 50 and red > green + 70 and red > blue + 40 and (core or banner)
            yellow_pixel = red > 170 and green > 130 and blue < 80 and (core or banner)
            skin_pixel = red > 110 and green > 55 and red > green + 10 and blue < 150 and core
            # Blue is restricted to the ring annulus; otherwise the source's
            # blue sky/water would be indistinguishable from logo outlines.
            outer = ((x - 151) / 84) ** 2 + ((y - 98) / 70) ** 2
            inner = ((x - 151) / 68) ** 2 + ((y - 98) / 56) ** 2
            ring_blue = blue > red + 35 and blue > green + 10 and outer <= 1.0 and inner >= 1.0 and y < 136
            # The original emblem's blue SEGA wordmark sits below the ring.
            sega_blue = (
                blue > red + 35
                and blue > green + 10
                and (red >= 73 or green >= 73)
                and 124 < x < 167
                and 144 < y < 156
            )
            if neutral or green_pixel or red_pixel or yellow_pixel or skin_pixel or ring_blue or sega_blue:
                output[x, y] = snapped[y][x]
    return result


def retail_font_index(char: str) -> int:
    """Return the exact tile index used by Sonic 1's menu-text charset."""

    if char.isdigit():
        return ord(char) - ord("0")
    if char == "Y":
        return 0x0F
    if char == "Z":
        return 0x10
    if "A" <= char <= "X":
        return 0x11 + ord(char) - ord("A")
    raise KeyError(char)


def retail_glyph(char: str) -> tuple[str, ...]:
    if char == "©":
        return COPYRIGHT_GLYPH
    tile = retail_font_index(char)
    rows = []
    for row in range(8):
        bits = []
        for packed in RETAIL_FONT_DATA[tile * 32 + row * 4:tile * 32 + row * 4 + 4]:
            bits.extend((packed >> 4, packed & 0x0F))
        rows.append("".join("1" if bit else "0" for bit in bits))
    return tuple(rows)


def reference_press_start() -> Image.Image:
    """Extract the exact gold prompt sprite from the supplied retail sheet."""

    sheet = Image.open(PROMPT_SHEET_PATH).convert("RGB")
    # The sheet's prompt occupies x=12..154, y=465..471.  Keep a small
    # transparent-equivalent black margin around it for the Genesis shadow.
    crop = sheet.crop((8, 461, 161, 476))
    output = Image.new("RGB", crop.size, BLACK)
    source = crop.load()
    target = output.load()
    for y in range(crop.height):
        for x in range(crop.width):
            red, green, blue = source[x, y]
            # The sheet background is teal; preserve the gold letters and
            # their dark outline, then composite them onto the title's black.
            if not (red < 80 and green > 100 and blue > 100):
                target[x, y] = source[x, y]
    return output


def draw_text(
    image: Image.Image,
    text: str,
    y: int,
    color: tuple[int, int, int],
    align: str = "center",
) -> None:
    """Draw the native 8x8 Genesis menu glyphs with a one-pixel shadow."""

    width = 8 * len(text)
    x = (WIDTH - width) // 2 if align == "center" else WIDTH - width - 8
    draw = ImageDraw.Draw(image)
    for char in text:
        if char != " ":
            glyph = retail_glyph(char)
            for gy, row in enumerate(glyph):
                for gx, bit in enumerate(row):
                    if bit != "1":
                        continue
                    px, py = x + gx, y + gy
                    draw.point((px + 1, py + 1), fill=BLACK)
                    if color == GOLD and gy >= 5:
                        draw.point((px, py), fill=(182, 109, 0))
                    else:
                        draw.point((px, py), fill=color)
        x += 8


def make_canvas(source: Path) -> Image.Image:
    source_image = Image.open(source).convert("RGB")
    native = source_image.resize((NATIVE_WIDTH, NATIVE_HEIGHT), Image.Resampling.BOX)
    foreground = logo_region(native)
    canvas = Image.new("RGB", (WIDTH, HEIGHT), BLACK)
    canvas.paste(foreground, ((WIDTH - NATIVE_WIDTH) // 2, 0))
    prompt = reference_press_start()
    canvas.paste(prompt, ((WIDTH - prompt.width) // 2, 178))
    draw_text(canvas, "©SEGA 1991", 198, (255, 255, 255), align="right")
    draw_text(canvas, "EVIL SONIC 2026", 208, (255, 255, 255), align="right")
    return canvas


def average(tile: list[tuple[int, int, int]]) -> tuple[float, float, float]:
    return tuple(sum(pixel[channel] for pixel in tile) / len(tile) for channel in range(3))


def distance(a: tuple[int, int, int], b: tuple[int, int, int]) -> int:
    return sum((a[channel] - b[channel]) ** 2 for channel in range(3))


def nearest(pixel: tuple[int, int, int], palette: list[tuple[int, int, int]]) -> int:
    return min(range(len(palette)), key=lambda index: distance(pixel, palette[index]))


def quantize(pixels: list[tuple[int, int, int]]) -> list[tuple[int, int, int]]:
    colors = [BLACK]
    unique = list(dict.fromkeys(pixels))
    nonblack = [color for color in unique if color != BLACK]
    if nonblack:
        strip = Image.new("RGB", (len(nonblack), 1))
        strip.putdata(nonblack)
        reduced = strip.quantize(colors=15, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        raw = reduced.getpalette()[: 15 * 3]
        colors.extend(snap(tuple(raw[index:index + 3])) for index in range(0, len(raw), 3))
    colors = list(dict.fromkeys(colors))[:16]
    for color in sorted(unique, key=lambda value: pixels.count(value), reverse=True):
        if len(colors) >= 16:
            break
        if color not in colors:
            colors.append(color)
    while len(colors) < 16:
        colors.append(BLACK)
    return colors


def tiles_from(image: Image.Image) -> list[list[tuple[int, int, int]]]:
    pixels = image.load()
    return [
        [pixels[x + dx, y + dy] for dy in range(TILE) for dx in range(TILE)]
        for y in range(0, HEIGHT, TILE)
        for x in range(0, WIDTH, TILE)
    ]


def make_palettes(tiles: list[list[tuple[int, int, int]]]) -> tuple[list[list[tuple[int, int, int]]], list[int]]:
    centers = [average(tiles[index]) for index in (0, len(tiles) // 3, 2 * len(tiles) // 3, len(tiles) - 1)]
    assignments = [0] * len(tiles)
    for _ in range(8):
        for index, tile in enumerate(tiles):
            mean = average(tile)
            assignments[index] = min(range(4), key=lambda group: sum((mean[c] - centers[group][c]) ** 2 for c in range(3)))
        for group in range(4):
            means = [average(tile) for index, tile in enumerate(tiles) if assignments[index] == group]
            if means:
                centers[group] = tuple(sum(point[c] for point in means) / len(means) for c in range(3))

    palettes = [[BLACK] * 16 for _ in range(4)]
    for _ in range(8):
        for group in range(4):
            pixels = [pixel for index, tile in enumerate(tiles) if assignments[index] == group for pixel in tile]
            palettes[group] = quantize(pixels or [BLACK])
        for index, tile in enumerate(tiles):
            assignments[index] = min(
                range(4),
                key=lambda group: sum(min(distance(pixel, color) for color in palettes[group]) for pixel in tile),
            )
    return palettes, assignments


def genesis_word(rgb: tuple[int, int, int]) -> int:
    levels = [min(range(8), key=lambda index: abs(GENESIS_LEVELS[index] - value)) for value in rgb]
    red, green, blue = levels
    return (red << 1) | (green << 5) | (blue << 9)


def encode(tiles: list[list[tuple[int, int, int]]], palettes: list[list[tuple[int, int, int]]], assignments: list[int]) -> tuple[bytes, bytes, bytes]:
    art = bytearray()
    tilemap = bytearray()
    for index, tile in enumerate(tiles):
        palette = palettes[assignments[index]]
        indices = [nearest(pixel, palette) for pixel in tile]
        for row in range(8):
            row_pixels = indices[row * 8:(row + 1) * 8]
            # Genesis 4bpp tiles store two packed pixel indices per byte.
            # The prototype's uncompressed menu art uses this same format.
            for x in range(0, 8, 2):
                art.append((row_pixels[x] << 4) | row_pixels[x + 1])
    visible_columns = WIDTH // TILE
    visible_rows = HEIGHT // TILE
    for row in range(PLANE_ROWS):
        for column in range(PLANE_COLUMNS):
            if row < visible_rows and column < visible_columns:
                index = row * visible_columns + column
                attributes = (assignments[index] << 13) | index
            else:
                attributes = 0
            tilemap.extend(struct.pack(">H", attributes))
    palette_bytes = b"".join(struct.pack(">H", genesis_word(color)) for palette in palettes for color in palette)
    return bytes(art), bytes(tilemap), palette_bytes


def reconstruct(art: bytes, tilemap: bytes, palettes: list[list[tuple[int, int, int]]]) -> Image.Image:
    output = Image.new("RGB", (WIDTH, HEIGHT), BLACK)
    draw = ImageDraw.Draw(output)
    visible_columns = WIDTH // TILE
    visible_rows = HEIGHT // TILE
    for row in range(visible_rows):
        for column in range(visible_columns):
            map_index = row * PLANE_COLUMNS + column
            attributes = struct.unpack_from(">H", tilemap, map_index * 2)[0]
            index = attributes & 0x7FF
            palette = palettes[(attributes >> 13) & 3]
            for y in range(8):
                for x in range(8):
                    packed = art[index * 32 + y * 4 + x // 2]
                    pixel_index = packed >> 4 if x % 2 == 0 else packed & 0x0F
                    draw.point((column * TILE + x, row * TILE + y), fill=palette[pixel_index])
    return output


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("source", type=Path)
    parser.add_argument("--out", type=Path, default=Path("title-assets"))
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)

    canvas = make_canvas(args.source)
    tiles = tiles_from(canvas)
    palettes, assignments = make_palettes(tiles)
    art, tilemap, palette = encode(tiles, palettes, assignments)
    (args.out / "title-art.bin").write_bytes(art)
    (args.out / "title-map.bin").write_bytes(tilemap)
    (args.out / "title-palette.bin").write_bytes(palette)
    preview = reconstruct(art, tilemap, palettes)
    preview.save(args.out / "title-preview.png")
    print(f"canvas={WIDTH}x{HEIGHT} tiles={len(tiles)}")
    print(f"art={len(art)} map={len(tilemap)} palette={len(palette)}")
    print(f"preview={args.out / 'title-preview.png'}")


if __name__ == "__main__":
    main()
