#!/usr/bin/env python3
"""Demonstrate the 2x2 Map128-to-Map256 grouping with synthetic bytes."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from src.prototype_functions import map256_from_map128  # noqa: E402


def main() -> int:
    chunks = [bytes([value]) * 0x80 for value in range(4)]
    merged = map256_from_map128(chunks)
    print("input sizes:", [hex(len(chunk)) for chunk in chunks])
    print("output size:", hex(len(merged)))
    print("row markers:", [merged[index] for index in (0, 16, 32, 48)])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
