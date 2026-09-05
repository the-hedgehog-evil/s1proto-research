# Disassembly Build and Playability Verification

Date: 2026-08-04

## Local results

Each reference source was copied to an isolated temporary workspace and built
with Lua 5.4. Every build returned exit code 0. Each resulting ROM was then
booted in BlastEm batch mode for 120 emulated frames with exit code 0.

| Target | Build script | ROM size | Playtest |
|---|---|---:|---|
| Sonic 1 | `build.lua` | 512 KiB | passed |
| Sonic 2 | `build.lua` | 1 MiB | passed |
| Sonic 3 | `buildS3.lua` | 2 MiB | passed |
| Sonic & Knuckles | `buildSK.lua` | 2 MiB | passed |
| Sonic 3 Complete | `buildS3Complete.lua` | 3,360,160 bytes | passed |

The preserved ROM outputs are in
`[REDACTED_LOCAL_PATH]`.

## Upstream comparison

The migrated Git metadata identifies these upstream repositories:

- https://github.com/sonicretro/s1disasm
- https://github.com/sonicretro/s2disasm
- https://github.com/sonicretro/skdisasm

The upstream Sonic 2 README documents `build.lua` and the `s2built.bin`
output. The upstream Sonic 3/Sonic & Knuckles README documents `buildS3`,
`buildSK`, and `buildS3Complete`; the local scripts have those same targets.

## Scope limitation

This proves successful assembly and emulator boot for the canonical reference
disassemblies. It does not yet prove every level, object, sound track, or
historical ROM hack is fully playable. ROM-hack packages remain archived under
`[REDACTED_LOCAL_PATH]` and require individual intake and testing.
