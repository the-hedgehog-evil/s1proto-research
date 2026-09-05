# Scourge in Sonic 1 prototype

The project has deliberately diverged from the earlier Spark Zone visual
overhaul. The source of truth is now:

1. Sonic 1 prototype code and address map.
2. Existing Scourge player/moveset overlay.
3. Canonical Sonic 1 REV01 assets and documented differences, imported in
   isolated data/routine passes.

The current ROM is a staging baseline, not a finished REV01 backport. It
keeps the prototype presentation and disables the custom Spark Zone layer so
asset-import work can be tested without mixing in unfinished zone graphics.

Build:

```sh
python3 build_scourge_moveset_v1.py
```

The build script emits a ROM under `[REDACTED_LOCAL_PATH]` and a
timestamped gameplay checkpoint under `[REDACTED_LOCAL_PATH]`.
