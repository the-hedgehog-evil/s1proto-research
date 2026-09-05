#!/usr/bin/env python3
"""Decode and re-encode one generic six-byte object placement record."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from src.prototype_functions import parse_object_record  # noqa: E402


def main() -> int:
    fixture = bytes.fromhex("012003400D02")
    record = parse_object_record(fixture, 0)
    print("x=0x%04X y=0x%04X id=0x%02X subtype=0x%02X" % (record.x, record.y, record.object_id, record.subtype))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
