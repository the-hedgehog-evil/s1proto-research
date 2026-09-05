# Sonic Devkit workspace status — 2026-08-03

## Verified

- Native Devkity/SoniCkity libraries build from `devkity/native/build_native.sh`.
- Emulator test suite passes: `162 passed`.
- The internal emulator loads the 512 KiB REV01 ROM copy and reaches display enable, VBlank, and interrupt progression.
- The copied stock disassembly builds with `lua5.4 build.lua` and emits a 512 KiB `s1built.bin`.
- The prototype overlay builds from consolidated relative paths.
- Prototype overlay SHA-1: `0b38a66d5e2ffa2394fccb41e4871419cd0a077d`.
- Prototype ROM SHA-1: `0b38a66d5e2ffa2394fccb41e4871419cd0a077d`.
- `tools/trace_sonic_object33.py` records Sonic movement/animation/status and Object 33 routine/solid/velocity fields.
- The IDE console and session now expose `sonic_object_trace [frames] [object_id] [all]` using the live emulator object table.

The stock output currently has SHA-1 `ee79c55194946a7255564e7d2e2e2b3e0d9bd572`, because the stock disassembly tree contains ongoing user modifications. It is a successful build, not yet a clean untouched REV01 reproduction.

The IDE test suite now passes with 162 tests.

The SoniCkity player now defaults to the hybrid native game-logic backend,
keeps VBlank on the Python VDP/Z80 reference path, and safely falls back on an
unknown native opcode. Movement frames 1-360 and the idle path through frame
470 were compared against Python with identical registers and WRAM. A
2,000-frame native idle soak held the backend without fallback, and the final
untouched Tk run measured approximately 59.6 emulated FPS with `display=on`
and zero bus faults.

Full ROM boot reaches `GM_Level`; the verified blocker was the title-card PLC handoff. `fast_forward_level` now drains the pending PLC, clears four title-card objects, invokes Sonic's real initialization routine, and resumes the ROM object loop with real level objects present.

## One-command verification

From the workspace root:

```bash
verify_workspace.sh (local workspace command; path redacted)
```

## Next dissection queue

1. Preserve clean baseline hashes for untouched REV00 and REV01 ROMs.
2. Generate routine/address maps for prototype, REV00, and REV01.
3. Cross-diff Sonic control, debug mode, platform helpers, Object 33, and enemy collision paths.
4. Add emulator trace hooks for Sonic `obVelY`, `obStatus`, `obAnim`, and Object 33 `obRoutine`/`obSolid` during the Marble falling-block reproduction.
5. Continue labeling unreconstructed prototype regions and connect object/music extraction metadata to the devkit.
6. Add version-aware toggles for historically observed behaviors only after an emulator trace confirms the exact state transition.
