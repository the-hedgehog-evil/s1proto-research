#!/usr/bin/env python3
"""Show the generic gravity-vector part of the slope experiment."""

from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from src.prototype_defs import gravity_vector  # noqa: E402
from src.prototype_functions import apply_gravity  # noqa: E402


def main() -> int:
    position = (0, 0)
    velocity = (0, 0)
    for direction in ("down", "right", "up", "left"):
        next_position, next_velocity = apply_gravity(position, velocity, direction)
        print(direction, "vector=", gravity_vector(direction), "position=", next_position, "velocity=", next_velocity)
    print("Native collision probes, surface angle, landing, and detachment remain separate contracts.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
