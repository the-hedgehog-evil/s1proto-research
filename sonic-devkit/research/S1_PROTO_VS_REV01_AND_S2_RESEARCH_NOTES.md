# S1 Prototype, retail S1, and S2 conversion notes

**Working date:** 2026-09-05  
**Purpose:** Shareable technical notes for researchers comparing the supplied
Sonic 1 prototype, retail Sonic 1, and Sonic 2-derived Scourge content.

## 1. Scope and terminology

The phrase “official S1” in these notes means the released retail Sonic 1
REV01 program and its verified community disassembly. Sega’s original source
code is not available here, so the retail disassembly must not be described as
an original Sega source listing.

The supplied prototype is the primary authority for prototype behavior:

```text
ROM:  PROTOTYPE_ROM
SHA1: 0b38a66d5e2ffa2394fccb41e4871419cd0a077d
Size: 512 KiB
Header: blank title, 1989.JAN, GM 00000000-00, checksum field 0000
```

The public split prototype source was assembled and verified against this
ROM. It produces the same SHA-1. The local hand-disassembly and overlay work
therefore serves as a validation, behavioral-analysis, and integration layer;
it is not a claim that every prototype byte was independently reconstructed
without reference to the verified split source.

Reference trees:

```text
Prototype source:
RESEARCH_TREE

Retail S1 reference:
RESEARCH_TREE

Prototype analysis:
RESEARCH_TREE
```

## 2. How the analysis was performed

1. Hash-lock the exact input ROM before analysis or building.
2. Walk the 68000 vector table, reset path, interrupt handlers, mode
   dispatcher, level loader, object dispatcher, collision code, Sonic object,
   debug mode, sound loader, and Special Stage entry.
3. Separate code from data by following branches, jump tables, pointer tables,
   object streams, and instruction boundaries. Data-adjacent regions are often
   misidentified by automatic disassemblers.
4. Cross-reference prototype routines against the exact split prototype
   source and semantic counterparts in retail REV01.
5. Use byte comparison only to establish exact identity. For relocated code,
   compare control flow, table formats, fields, branches, and side effects.
6. Build prototype overlays at the original addresses and verify the output
   hash against the supplied ROM.
7. Test each result at the correct evidence level: static bytes, assembly and
   checksum, bounded emulator boot, visible route, or complete gameplay. These
   are separate claims.

The retail/prototype images differ at 507,680 byte positions out of 512 KiB.
That is not a useful similarity percentage: relocation, asset reorganization,
and development content dominate the count. Routine structure and data
contracts are the useful comparison units.

## 3. Major prototype-versus-retail findings

### Boot and development state

The prototype reset code is not merely retail code moved to lower addresses.
It uses a different hardware-version test, a direct VDP setup word, a
different Z80 startup copy count, and a different PSG write offset.

The prototype reaches its checksum gate at `$0306`. Two NOPs after the
checksum comparison allow execution to fall through instead of taking the
retail checksum-error branch. This explains how the incomplete header with a
`0000` checksum can continue into the game.

The prototype also contains a developer exception screen, duplicate level-mode
dispatch entries, animation-test/development objects, and incomplete behavior
that was removed or corrected in retail.

### Game modes and zones

The prototype mode table contains Sega screen, title, two aliases to the same
level/demo path, and Special Stage. Its level table contains six early zone
records. The records use the same broad 16-byte `LevelHeaders` format as
retail, including PLC, music, and palette IDs, but the pointers and data layout
are different. The prototype does not have the finished retail ending record.

### Player behavior

The prototype initializes:

```text
maximum speed: $600
acceleration:  $0C
deceleration:  $40
```

Retail uses the same maximum and acceleration but uses `$80` deceleration.
The prototype has the recognizable S1 normal/jump/roll/secondary-jump modes,
but its outer control path lacks several retail control gates, including the
retail player-control, water-slide, and wind-tunnel handling. The prototype
also has an airborne speed cap and roll-jump lock that are important when
porting a faster character.

The prototype death dispatch is incomplete: one calculated death target lands
on data at `$F91A`, while the valid hurt/reset transitions are elsewhere. This
is a real prototype behavior difference, not a disassembly naming issue.

### Objects and debug mode

The six-byte object placement shape is broadly shared, but object IDs are not
interchangeable. Prototype IDs `$02`–`$07` point to executable early/developer
objects where corresponding retail entries are null or different. Prototype
ID `$08` is null where retail has another object. Prototype ID `$09` is the
Special Stage Sonic object, `$10` is an animation-test object, and `$11` is a
bridge/development object.

Prototype DebugMode uses per-zone lists and a simpler placement path. Its C
placement code does not copy all the render/status/subtype state that the retail
code copies. A debug list can therefore be present and selectable in static
data while placement still renders or behaves incorrectly.

The prototype’s original debug state is not simply “on by default.” A Scourge
debug-default child must initialize the native debug state at a safe level-entry
point and test item cycling, placement, rendering, collision, B exit, and
restart. A static flag or expanded table alone is insufficient evidence.

### Sound

The prototype and retail both belong to the S1 sound family, but their loader
paths are not identical. The prototype loader at `$1136` copies a raw roughly
`$1C5C`-byte driver from prototype ROM data to Z80 RAM at `$A00000`. Retail’s
corresponding loader uses its later compressed-driver path.

“Native S1 sound driver” must therefore be qualified as either prototype-native
or retail-native. In either case, the sound driver does not control level
chunk dimensions or sprite scale. Wrong S2 terrain sizing remains a VDP/map
conversion issue.

## 4. S1/S1-prototype versus S2 level format

The prototype uses the same level chunk scale as retail S1:

| Program | Chunk | Map16 blocks | Raw chunk size |
|---|---:|---:|---:|
| S1 retail | 256×256 pixels | 16×16 | `$200` bytes |
| S1 prototype | 256×256 pixels | 16×16 | `$200` bytes |
| S2 | 128×128 pixels | 8×8 | `$80` bytes |

The individual Genesis tile remains 8×8 pixels, and the usual Map16/block
unit remains 16×16. The incompatible part is the chunk grouping and layout
stride.

Raw S2 `Map128` data must not be passed directly to the S1 loader. The
conversion must:

1. read S2’s 128×128 chunk IDs;
2. combine each 2×2 group into one S1 256×256 chunk;
3. remap the S2 Map16 IDs into the S1 VRAM/art bank;
4. emit S1-compatible compressed `Map256` data;
5. emit an S1-compatible layout with the new chunk dimensions and pointers.

If raw S2 data is interpreted as S1 `Map256`, the S1 renderer reads four S2
chunks as one larger chunk. The result is wrong terrain grouping, apparent
stretching/warping, and mismatched collision. It is not literally a universal
2× enlargement of every pixel, but it commonly looks “blown out.”

The current Death Egg converter performs this 2×2 conversion and generates:

```text
generated/death_egg/map16.bin
generated/death_egg/map256.kos
generated/death_egg/layout.bin
```

The current bridge decompresses the generated `Map256` into the prototype
`v_256x256` buffer. Any older test that used raw S2 `Map128` directly should
not be used as evidence for the current conversion path.

## 5. Scourge build examples

These are historical artifacts and must be identified by hash, not filename
alone.

| Build | SHA-1 | What it demonstrates | Evidence status |
|---|---|---|---|
| First Sparkling sprite test | `c8d8c7bd3f7c796e7561febbddbf1254a5d4c01a` | Initial Scourge mappings, DPLC, art, palette | Implemented test; full gameplay unverified |
| No-abilities/full movement checkpoint | `9dec793f9030e20944c1fd4b657f94690d4833c7` | Walk/sprint/boost staging and `$1FFF` practical ceiling | Startup visible; complete movement unverified |
| Ability-enabled branch | `365df044e1e1b405830464c6f65ea68a37342063` | Spin Dash, Peel Out, jump/drop-dash, Insta-Shield logic | Experimental/partial |
| Spin Dash/Insta-Shield checkpoint | `be14677ba2e35900da7f835a593f676daafd66c4` | Air-only temporary Insta-Shield and high-speed roll path | Checkpointed; collision/VRAM coverage remains partial |
| Latest visual experiment | `038b83f9fab5bb1fc0ba48c83d4ec1d98b204593` | Later Sparkling visual pass | Experimental, not baseline |

For the speed experiment, “uncapped” means removing the prototype’s normal
airborne `$500` cap and roll-jump lock, then allowing momentum toward the
Scourge `$1FFF` ceiling. It does not mean infinite speed.

For a debug-default experiment, produce a new child from a hash-verified
parent. Do not overwrite the checkpoint. Keep the native DebugMode table and
object ABI intact, and record visible entry/placement/exit evidence separately
from static list contents.

## 6. Gameplay discoveries from exercising Scourge

Playing the builds exposed differences that static source comparison alone
would not have made obvious:

- prototype object IDs and retail object IDs can share placement shapes while
  invoking different handlers;
- prototype DPLC source interpretation is not automatically compatible with
  SFACTOR animation data;
- prototype `BuildSprites` rejects some ID-0/render-only objects;
- active VDP/DMA work can overlap player/effect uploads;
- prototype effect/title slots reuse RAM and VRAM that appear free until the
  complete object/VBlank path is traced;
- stale player/effect state must be cleared when introducing custom actions;
- the prototype Special Stage and normal-level loaders are different contracts;
- S2 placement streams require object-ID translation and explicit placeholders,
  not just copied coordinates;
- title, level-select, debug, movement, collision, and audio each require
  independent acceptance tests.

The practical integration rule is:

```text
Prototype code/address/ABI first
Scourge player and moveset overlay second
Retail S1 assets/behavior as isolated references
S2 data only through explicit format and object conversion
```

## 7. Evidence language for shared research

Use these labels consistently:

- **Static confirmed:** bytes, tables, pointers, or source behavior are present
  in the exact ROM.
- **Build confirmed:** source assembled and output/hash/checksum were verified.
- **Boot confirmed:** emulator reached a bounded startup state.
- **Visible route confirmed:** the intended menu/level/debug route was seen.
- **Gameplay confirmed:** movement, collision, animation, resource behavior,
  and the requested action were exercised visibly.
- **Hardware confirmed:** the exact ROM was tested on the target hardware.

Do not call a feature accepted when only the first two or three levels have
been proven.

## 8. Primary local references

- [`sonic1prototype_disasm.md`](REDACTED_LOCAL_REFERENCE) — prototype map and
  retail semantic cross-reference.
- [`CROSS_REFERENCE.md`](REDACTED_LOCAL_REFERENCE) — recovered
  prototype symbols and integration seams.
- [`build_death_egg_assets.py`](REDACTED_LOCAL_REFERENCE)
  — S2 Map128 to S1 Map256 conversion.
- [`scourge_moveset_patch.asm`](REDACTED_LOCAL_REFERENCE)
  — prototype-compatible Scourge hooks and resource handling.
- [`SCOURGE_PROGRESS_TRACKER.md`](REDACTED_LOCAL_REFERENCE)
  — historical build artifacts and verification status.
