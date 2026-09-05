# Object 33 tracing milestone

The first version of `tools/trace_sonic_object33.py` is implemented and validated against the copied REV01 ROM.

It records:

- Sonic position, velocity, inertia, angle, routine, animation, status, and solid/secondary-routine byte.
- Object 33 slot, position, velocity, inertia, routine, solid state, angle, status, and subtype.
- Frame, PC, zone, and game mode.

The tracer correctly reports `object_seen: false` when the emulator has not reached a level and Object 33 has not been created. A five-frame REV01 smoke run reached the title/reset path with game mode `$00`, no active objects, and no Marble event. The full emulator suite still passes with 156 tests.

This is an instrumentation success, not yet a behavioral capture. The remaining prerequisite is a real level-start checkpoint or a more complete internal boot path that reaches Marble Zone. Once Object 33 appears, compare Sonic `vy`, status bit 1, animation, and Object 33 routine/solid transitions frame by frame.
