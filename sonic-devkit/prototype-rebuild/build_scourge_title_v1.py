#!/usr/bin/env python3
"""Build the title-screen-only Scourge ROM from the supplied prototype copy."""

from __future__ import annotations

import hashlib
import subprocess
from pathlib import Path

from build_scourge_title_assets import main as build_assets


ROOT = Path(__file__).resolve().parent
SOURCE_IMAGE = Path("REDACTED_LOCAL_PATH")
BASE_ROM = ROOT / "scourge_title_base_v1.bin"
ASSEMBLY = ROOT / "scourge_title_patch.asm"
PROJECT = ROOT / "scourge_title_patch"
OUTPUT = Path("REDACTED_LOCAL_PATH")
ASL = ROOT.parent / "REDACTED_LOCAL_PATH"
P2BIN = ROOT.parent / "REDACTED_LOCAL_PATH"


def checksum(rom: bytearray) -> int:
    total = 0
    for offset in range(0x200, len(rom), 2):
        total = (total + int.from_bytes(rom[offset:offset + 2], "big")) & 0xFFFF
    return total


def build() -> None:
    if not SOURCE_IMAGE.exists():
        raise SystemExit(f"missing source image: {SOURCE_IMAGE}")
    if not BASE_ROM.exists():
        raise SystemExit(f"missing copied prototype ROM: {BASE_ROM}")

    build_assets_args = [str(SOURCE_IMAGE), "--out", str(ROOT / "title-assets")]
    import sys
    old_argv = sys.argv
    try:
        sys.argv = ["build_scourge_title_assets.py", *build_assets_args]
        build_assets()
    finally:
        sys.argv = old_argv

    subprocess.run([str(ASL), "-q", "-U", "-E", "-i", str(ROOT), str(ASSEMBLY)], cwd=ROOT, check=True)
    subprocess.run([str(P2BIN), str(PROJECT.with_suffix(".p")), str(PROJECT.with_suffix(".bin"))], cwd=ROOT, check=True)

    rom = bytearray(PROJECT.with_suffix(".bin").read_bytes())
    if len(rom) < 0x100000:
        rom.extend(b"\xFF" * (0x100000 - len(rom)))
    rom[0x1A4:0x1A8] = (len(rom) - 1).to_bytes(4, "big")
    rom[0x18E:0x190] = b"\x00\x00"
    rom[0x18E:0x190] = checksum(rom).to_bytes(2, "big")
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_bytes(rom)
    print(f"output={OUTPUT}")
    print(f"size={len(rom)} sha1={hashlib.sha1(rom).hexdigest()}")
    print(f"checksum=0x{checksum(rom):04X}")


if __name__ == "__main__":
    build()
