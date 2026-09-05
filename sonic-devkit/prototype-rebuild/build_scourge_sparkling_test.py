#!/usr/bin/env python3
"""Build a reversible, minimal Scourge sprite-swap test for the S1 prototype.

This deliberately changes only the null/standing player frames, their first
dynamic tile-load records, the player palette, and the first 16 source tiles.
The prototype's movement, collision, animation code, and Sparkling Zone data
remain unchanged.
"""

from __future__ import annotations

import hashlib
import json
import struct
from pathlib import Path


PROTO = Path("REDACTED_LOCAL_PATH")
SFACTOR = Path("REDACTED_LOCAL_PATH")
OUT = Path("REDACTED_LOCAL_PATH")
REPORT = OUT.with_suffix(".json")


def u16(data: bytes | bytearray, offset: int) -> int:
    return struct.unpack_from(">H", data, offset)[0]


def patch(rom: bytearray, source: bytes, target: int, source_offset: int, length: int, label: str, records: list[dict]) -> None:
    before = bytes(rom[target : target + length])
    replacement = source[source_offset : source_offset + length]
    if len(before) != length or len(replacement) != length:
        raise RuntimeError(f"short patch {label}")
    rom[target : target + length] = replacement
    records.append(
        {
            "label": label,
            "target": f"0x{target:06X}",
            "source": f"0x{source_offset:06X}",
            "length": length,
            "before_sha256": hashlib.sha256(before).hexdigest(),
            "after_sha256": hashlib.sha256(replacement).hexdigest(),
        }
    )


def main() -> None:
    original = PROTO.read_bytes()
    sfactor = SFACTOR.read_bytes()
    rom = bytearray(original)
    records: list[dict] = []

    # Prototype and SFACTOR both use version-1 Genesis mappings: a relative
    # offset table followed by 1-byte piece counts and 5-byte sprite pieces.
    # The first two Scourge bodies (null + standing) are exactly the same size
    # as the first two prototype Sonic bodies, so no pointer relocation is
    # needed for this minimal test.
    proto_map = 0x01C000
    sf_map = 0x04B538
    sf_map_body = u16(sfactor, sf_map)
    sf_map_next = u16(sfactor, sf_map + 2)
    sf_map_third = u16(sfactor, sf_map + 4)
    if (sf_map_body, sf_map_next, sf_map_third) != (0x0198, 0x0199, 0x01AE):
        raise RuntimeError("unexpected SFACTOR Scourge mapping table")
    patch(
        rom,
        sfactor,
        proto_map + 0x00AC,
        sf_map + sf_map_body,
        sf_map_third - sf_map_body,
        "Scourge null+standing mappings",
        records,
    )

    proto_dplc = 0x01C5FE
    sf_dplc = 0x04E2BA
    sf_dplc_body = u16(sfactor, sf_dplc)
    sf_dplc_next = u16(sfactor, sf_dplc + 2)
    sf_dplc_third = u16(sfactor, sf_dplc + 4)
    if (sf_dplc_body, sf_dplc_next, sf_dplc_third) != (0x0198, 0x0199, 0x01A2):
        raise RuntimeError("unexpected SFACTOR Scourge DPLC table")
    patch(
        rom,
        sfactor,
        proto_dplc + 0x00AC,
        sf_dplc + sf_dplc_body,
        sf_dplc_third - sf_dplc_body,
        "Scourge null+standing dynamic tile loads",
        records,
    )

    # Scourge's standing DPLC addresses source tiles 0..$F.  Sixteen tiles
    # are enough for the standing frame and keep this first test bounded.
    patch(
        rom,
        sfactor,
        0x01C8EE,
        0x07B85C,
        16 * 32,
        "Scourge standing source art",
        records,
    )

    # Prototype player palette slot (16 colors); Scourge palette is the first
    # 16 Genesis colors in SFACTOR's character palette data.
    patch(
        rom,
        sfactor,
        0x001CBC,
        0x0391FA,
        16 * 2,
        "Scourge player palette",
        records,
    )

    # GM_Title normally clears v_zone to zero.  Make this test ROM enter the
    # prototype's Sparkling Zone slot (zone index 4) when Start is pressed.
    # This does not alter the level table or any level asset.
    target = 0x002600
    before = bytes(rom[target : target + 2])
    replacement = b"\x00\x04"
    rom[target : target + 2] = replacement
    records.append(
        {
            "label": "default level-select zone = Sparkling Zone",
            "target": f"0x{target:06X}",
            "source": "literal 0x0004",
            "length": 2,
            "before_sha256": hashlib.sha256(before).hexdigest(),
            "after_sha256": hashlib.sha256(replacement).hexdigest(),
        }
    )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(rom)
    REPORT.write_text(
        json.dumps(
            {
                "input": str(PROTO),
                "sfactor": str(SFACTOR),
                "output": str(OUT),
                "input_sha1": hashlib.sha1(original).hexdigest(),
                "output_sha1": hashlib.sha1(rom).hexdigest(),
                "output_sha256": hashlib.sha256(rom).hexdigest(),
                "zone_test": "Sparkling Zone (prototype zone index 4)",
                "scope": "standing player sprite only; physics and animation remain prototype Sonic",
                "patches": records,
            },
            indent=2,
        )
        + "\n"
    )
    print(f"wrote {OUT}")
    print(f"sha1 {hashlib.sha1(rom).hexdigest()}")
    for record in records:
        print(f"{record['label']}: {record['target']} +{record['length']} bytes")


if __name__ == "__main__":
    main()
