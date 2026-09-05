# Scourge in Sonic 1 prototype

This directory is now the active Scourge-on-Sonic-1-prototype build. The
prototype ROM and its address map remain the code base; Scourge gameplay is
added as an overlay so the original prototype behavior and prototype-only
objects remain available. Super Peel Out and the custom Spark Zone
presentation are disabled in the current baseline.

The canonical Sonic 1 REV01 tree at `[REDACTED_LOCAL_PATH]`
is an asset and behavior reference for the next backport phase. Its code is
not substituted wholesale into the prototype, because the two revisions do
not share the same routines and addresses.

The first Rev 01 backport group is the four pointer-safe main-level palettes
(GHZ, LZ, MZ, and SLZ). A separate GHZ layout experiment is retained for
analysis, but is disabled because its runtime object path froze in BlastEm.
The forward object-import package now preserves selected Sonic 1 reference
placement streams and translates all available Sonic 2 placement streams to
prototype S1 handlers. The SS1 Death Egg bridge embeds the translated DEZ_1
stream; unsupported S2 IDs become explicit S1 invisible-barrier placeholders
and are listed in `generated/object_import/manifest.json`.

The native prototype S1 object table and normal-level object path remain
active for ordinary S1 routes. This is an object-ABI/placement import, not a
claim that Sonic 1 and Sonic 2 graphics or every object behavior are
byte-compatible. DEZ_1 contains five imported placements, and its source has
no ring records, so the native S1 ring handler remains unchanged.

Current build command:

```sh
python3 build_scourge_moveset_v1.py
```

Current forward child output is timestamped under:

`[REDACTED_LOCAL_PATH]`

The matching `[REDACTED_LOCAL_PATH]`
file is a convenience mirror. The child `BUILD_INFO.txt` records its exact
parent reference, base hash, source hashes, translated stream hash, and static
runtime status. It must be visually tested in BlastEm before being accepted.

## Prototype reconstruction reference

`sonic1prototype_overlay.asm` is an ordered ROM overlay build. It copies
unreconstructed regions from `[REDACTED_LOCAL_PATH]` and emits
reconstructed assembly at the original ROM address before continuing with the
remaining reference bytes.

The authoritative full build reference is the public split disassembly
`Totally-Not-Filter/s1-proto-disasm`. Its source was built and verified against
the supplied prototype before this overlay was extended. This directory is
for incremental reconstruction, experiments, and SoniCkity-facing changes;
it is not a replacement for that full source tree.

The first reconstructed region is prototype object ID `$09` at `$10CB8`, now
covering the complete Special Stage Sonic object through `$111C1`. The source
include currently points to the verified checkout at
`[REDACTED_LOCAL_PATH]`; it is vendored
into this workspace before redistribution. The assembled output remains
byte-identical to the reference ROM:

`0b38a66d5e2ffa2394fccb41e4871419cd0a077d`

Build from this directory:

```sh
Assembler invocation: local include path and input/output filenames redacted.
Binary-conversion invocation: local input/output filenames redacted.
```

The prototype Special Stage initializer at `$34FC–$365F` is now reconstructed,
including display setup, VRAM fill, RAM clearing, palette/music setup, Sonic
object creation, demo handling, and the Special Stage loop. `SS_BGLoad` at
`$366A–$372D` and `SS_PalCycle` at `$3730–$3809` are now reconstructed too.
The next target is `SS_AnimateBG` at `$39B2`.

Verification target:

```text
prototype SHA-1: 0b38a66d5e2ffa2394fccb41e4871419cd0a077d
```
