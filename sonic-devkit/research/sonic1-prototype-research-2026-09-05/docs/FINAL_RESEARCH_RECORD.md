# Sonic 1 Prototype: Final Research Record — Discoveries and Causes

**Working date:** 2026-09-05  
**Scope:** the supplied Sonic 1 prototype, its comparison with released Sonic 1
REV01, and generic engine-customization tests performed on the prototype
execution model. I consolidated this record as a research handoff. Detailed
build manifests and private test logs remain my evidence record for individual
experiments.

## What this document corrects

I began with a narrow fresh disassembly cross-check. It answered: “Can a
current public split source rebuild the supplied prototype, and do selected
addresses and routines agree with a fresh binary pass?” That check was not the
whole research record.

I then asked why the prototype is difficult to customize. I found that it is
not merely a released Sonic 1 with unfinished levels. It is an earlier engine
branch with different startup code, tables, addresses, object fields, data
contracts, sound loading, player logic, and development paths. A customization
must preserve those contracts or write an adapter for them.

I made the modification work as controlled changes to selected sequences,
tables, resources, and runtime hooks. I do not present those changes as a
feature list of the original prototype, and no separate project identity is
needed to understand the technical results.

## Executive findings: what was discovered and why it happens

This section is the short answer to the research question. The rest of the
record supplies the addresses, comparisons, and experiment boundaries behind
each finding.

The central discovery is that most prototype problems are not isolated missing
features. They are **contract mismatches**. A visible symptom appears when one
part of the engine still expects the prototype's data size, pointer format,
object field layout, timing, or sound ABI while a customization supplies a
retail, S2, or later-engine equivalent.

| Discovery | Evidence | Why it happens | Practical consequence |
|---|---|---|---|
| The prototype can boot with an invalid header checksum. | `$0306` compares the checksum, then two NOPs fall through to initialization; the red checksum screen remains at `$03B2`. | This is a development build path that tolerates an incomplete header while retaining diagnostics. | A zero checksum is not proof that the ROM is corrupt, and checksum repair is not proof that a customization is compatible. |
| The menu contains fewer real routes than its labels suggest. | The mode table at `$039C` sends two entries to the same `$2BCE` level path; the zone table at `$1220A` contains six records. | The prototype has an early route/data table, not the later retail content matrix. | Adding a selector entry without a header, loader target, object stream, collision data, and completion path creates an alias or crash rather than a new act. |
| Barren acts are often an object-stream problem, not a graphics problem. | Prototype IDs `2–7` have early handlers, while IDs `$08`, `$0A–$0C`, and `$16` resolve to a null target; object creation is view-band and stream driven. | Art/code can exist in the cartridge while no populated placement record dispatches it, or the ID can intentionally do nothing. | Importing tiles or mappings alone cannot restore gameplay population. The object stream and handler table must be audited together. |
| S2 terrain cannot be fed directly to the prototype loader. | Prototype/S1 consumers use `$200` bytes per 256×256 chunk; S2 uses `$80` bytes per 128×128 chunk. | The prototype advances through fixed S1 chunk units and interprets the next bytes as part of that unit when given S2 data. | “Blown out” or warped terrain is a data-granularity failure. An adapter must combine, remap, recompress, and realign collision data. |
| The prototype is algorithmically related to retail but ABI-incompatible. | `FindFloor`, `FindWall`, object streaming, and movement have semantic matches, while object IDs, addresses, field offsets, tables, and the death target differ. | This is an earlier engine branch that retained algorithms while changing storage and control contracts. | Retail patches cannot be ported by symbol name or address. Every hook needs a prototype-specific entry point and field audit. |
| Several crashes are dispatch failures, not bad zone values. | A zone value could be set correctly while a generic dispatcher bypassed the intended loader and reached an address error; routine 6 selects `$F91A`, which is data rather than a finished death handler. | Selection, dispatch, and the destination table are separate layers, and at least one prototype table is incomplete. | A trace must prove the selected value, dispatch branch, destination pointer, and destination bytes independently. |
| Sprite corruption is usually resource ownership and timing. | Dynamic art around `$5C0` overlaps existing effect art; stale DPLC state survives frame changes; queued DMA can still be active; `$8134` works in the tested wait path where `$8114` hangs. | Small runtime buffers, VRAM slots, object slots, and VBlank/DMA ordering are shared state, not private allocations. | A complete sprite package requires mapping, DPLC, art, animation, palette, slot ownership, cache invalidation, and transfer timing. |
| Bad custom audio can come from the loader/channel ABI before it comes from the instrument. | The prototype copies a raw `$1C5C`-byte driver at `$1136`; retail decompresses a different driver path; voice pointers and channel roles differ. | A source track can reach a different runtime channel or voice table than expected. | Trace source track → registered song → runtime channel → `smpsSetvoice` → audible role before changing the sound profile. |
| Inverse gravity failed because gravity is coupled to surface physics. | Native movement selects floor, ceiling, or wall probes from angle; partial inversion produced sinking, wrong surface selection, altered jumps, slow motion, and crashes. | Reversing Y velocity does not reverse launch signs, probe orientation, angle presentation, slope resistance, landing, and detachment as one state transition. | A reliable gravity change needs a gravity-vector adapter around the native collision backend, followed by visible tests on every surface orientation. |
| Menu/input failures can be caused by consuming the button edge early. | One test path read the controller twice; the first read consumed the pressed state before the intended menu handler saw it. | Pressed buttons are edge-derived state, not an inexhaustible value. | Sample once per intended frame path and pass the result to all consumers. |

### The symptom-to-cause map

The experiments allow several recurring symptoms to be explained directly:

- **An act looks empty:** the object stream is sparse, the ID resolves to a
  null handler, or the object is outside the active view band; missing art is
  not the first assumption.
- **A level looks warped:** the loader is consuming a chunk with the wrong
  byte size or stride, usually because S2 Map128 was supplied to an S1 Map256
  consumer.
- **A new sprite appears for one frame and then breaks:** DPLC/cache state,
  VRAM ownership, or DMA ordering is wrong even if the mapping and art bytes
  are present.
- **A selector entry reaches an address error or another level:** the menu
  index exists, but its route dispatch or destination data is not valid.
- **A song has the right notes but the wrong timbre, balance, or clicking:**
  the runtime channel/voice path is wrong; the MIDI or note sequence alone is
  insufficient evidence.
- **A gravity experiment moves Sonic but produces sinking or bad landings:**
  only one component of the surface-relative physics state was changed.

These are discoveries because they predict the failure before another build is
made. They change the debugging order: identify the owning contract first,
then patch the smallest prototype-native seam that satisfies it.

## 1. Evidence and provenance rules

Every conclusion in this index is labeled as one or more of:

- **Public:** reported by an accessible prototype reference or technical
  source.
- **Binary:** confirmed by reading the exact ROM, rebuilding it, following
  code/data references, or comparing the prototype with REV01.
- **Experiment:** observed in a preserved child build, debugger trace, emulator
  run, or controlled asset test.
- **Inference:** a technical explanation supported by the preceding evidence
  but not yet accepted by a complete visible, audible, or hardware test.

I treat static assembly, hash equality, and headless emulator output as
integrity evidence. They do not by themselves establish that a menu route,
animation, collision interaction, sound, or physical Genesis test works. I
therefore keep source/build evidence separate from interactive acceptance.

### Exact prototype subject

```text
ROM:       PROTOTYPE_ROM
Size:      524288 bytes / 512 KiB
SHA-1:     0b38a66d5e2ffa2394fccb41e4871419cd0a077d
Header:    blank title, 1989.JAN, GM 00000000-00, checksum 0000
Region:    JU
```

I used the current public split source for the fresh rebuild at commit
[`8c76650716d8df315abe15e41e85e4bc454cf554`](https://github.com/Totally-Not-Filter/s1-proto-disasm/tree/8c76650716d8df315abe15e41e85e4bc454cf554).
It assembled to the same 512 KiB size and SHA-1 as the supplied ROM. I therefore
do not claim that every source line was recreated independently from zero. I
combine an independently checked binary pass, public source comparison,
exact-ROM validation, semantic cross-references, and original customization
experiments.

## 2. Why the prototype is different to customize

The main difference is **contract density**. Released Sonic 1 documentation
often names a routine or data type that also exists in the prototype, but the
prototype may use a different address, table, field offset, pointer bank,
buffer, loader, or branch condition. Matching a label is therefore not enough.

| Area | Released S1 expectation | Prototype reality | Customization consequence |
|---|---|---|---|
| Startup | Retail initialization and checksum path | Earlier initialization, diagnostic paths, and checksum fall-through | Boot patches must preserve the prototype’s entry/exception behavior. |
| Code layout | REV01 addresses and tables | Relocated/reorganized routines and data | Retail addresses cannot be copied by name. |
| Level data | S1 packed headers and Map256 pipeline | Same broad family, but different records and pointers | Each imported zone needs a prototype-valid header, pointers, and buffers. |
| Objects | Retail object IDs/handlers and field conventions | Early/developer IDs, null handlers, and different object state | IDs and object structures must be translated or adapted. |
| Debug | Retail debug lists and placement behavior | Smaller lists and prototype-specific placement copy | A static list does not prove a working debug route. |
| Player | Later retail gates and constants | Earlier control path, different braking, incomplete death path | Movement edits must hook the prototype mode flow, not retail Sonic. |
| Graphics | Retail mappings/DPLC/art relationships | Prototype sprite admission and resource conventions | Mapping, DPLC, art, animation, palette, and object admission must agree. |
| Sound | Retail compressed-driver path | Raw prototype driver loader and different driver image | “Native S1 audio” must mean prototype-native or retail-native. |
| Timing/resources | Retail queue and ownership assumptions | Prototype DMA, VBlank, object slots, and stale-state hazards | A feature can be logically correct and still fail at runtime. |
| S2 imports | S2 data contracts | S1 prototype consumes S1-sized data | Map128, objects, animation, and audio require explicit adapters. |

This table is the practical definition of what makes the prototype difficult
to customize: the visible game resembles S1, while the internal ABI is not
REV01.

## 3. How the research was done

I proceeded from the exact ROM outward:

1. Hash-lock the supplied artifact and preserve every child artifact.
2. Read the 68000 vector table and follow reset, VBlank, HBlank, and exception
   paths.
3. Perform a fresh point-disassembly and classify code/data boundaries where
   automatic disassembly enters tables, compressed art, or sound data.
4. Recover jump tables, pointer tables, object tables, level headers, buffers,
   and loader contracts.
5. Compare prototype routines with semantic counterparts in the community
   Sonic 1 REV01 disassembly; do not assume byte identity or address identity.
6. Rebuild the public prototype source and require an exact ROM hash before
   using it as a source-level reference.
7. Make one controlled sequence or engine customization per child where possible, record
   the parent/output hash, and separate static, emulator, visible, audible,
   and hardware evidence.
8. Use play/debug observations to explain failures that static code analysis
   alone could not expose: stale DPLC state, VRAM overlap, DMA ordering, object
   slot reuse, and incomplete transitions.

The public prototype-disassembly projects describe a bit-perfect/source-split
workflow, including separate level, sound, screen, and miscellaneous areas.
I used that organization as provenance, but I did not treat it as proof until
the local source rebuild and exact-ROM comparison succeeded. I used the retail
S1 source as a semantic comparison because it exposes the engine’s constants,
object fields, collision data, `map16`/`map256` folders, and sound
organization; it is not the source of the prototype’s addresses.
([Mega-Drive-Developers-Collective, n.d.](https://raw.githubusercontent.com/Mega-Drive-Developers-Collective/Sonic-1-Prototype/main/README.md);
[Sonic Retro, n.d.](https://github.com/sonicretro/s1disasm);
[Totally-Not-Filter, n.d.](https://github.com/Totally-Not-Filter/s1-proto-disasm))

I measured 507,680 differing byte positions between the prototype and REV01.
That count is not a similarity percentage: relocation, asset reorganization,
tables, compressed data, and prototype-only material all contribute to it.

## 4. Fresh disassembly and exact-ROM verification

My fresh pass confirmed these binary facts:

```text
$0206  reset / EntryPoint
$03D0  bus error
$03D8  address error
$03E0  illegal instruction
$03EC  divide by zero
$03F4  CHK
$03FC  TRAPV
$0404  privilege violation
$040C  trace
$0414  line-A/reserved
$0420  line-F/reserved
$042C  shared exception/IRQ path
$0B0A  VBlank
$0F04  HBlank
```

Selected prototype entry points:

```text
$0306  checksum/game-program gate
$036A  RAM clear and initialization
$038E  main game-mode loop
$039C  game-mode dispatch
$03B2  checksum-error path
$0434  common exception recovery
$0482  exception text/palette renderer
$0F80  Z80 initialization
$100A  VDPSetupGame
$1136  prototype sound-driver loader
$1376  AddPLC
$13A8  NewPLC
$13D4  ClearPLC
$13E2  RunPLC
$1514  compressed art/tile expansion
$1692  KosDec
```

I documented the fresh pass in
[`S1_PROTO_FRESH_DISASM_CROSSCHECK_2026-09-05.md`](REDACTED_LOCAL_REFERENCE).
I recorded the detailed semantic notes in
[`sonic1prototype_disasm.md`](REDACTED_LOCAL_REFERENCE).

## 5. Prototype-versus-retail differences

### 5.1 Startup, diagnostics, and checksum

The prototype begins at the same general reset location as REV01, but the
routine is not a simple offset copy.

- The prototype uses a `movem.l` setup pattern in its early initialization.
- It reads/masks the hardware version at `$A10001` as a word, while the retail
  path uses a byte-oriented operation.
- It writes `$40000080` directly for a VDP setup step where retail takes a
  table-oriented path.
- Its Z80 startup copy count is `$27` rather than retail’s `$25`.
- Its early PSG access uses `$10(a3)` where the retail counterpart uses
  `$11(a3)`.
- The checksum gate is at `$0306`; the comparison is around `$0338`.
- Two NOPs after the prototype comparison replace the retail failure branch,
  allowing a zero/incomplete header checksum to fall through into
  initialization.
- The prototype retains a red-CRAM checksum-error display and a separate
  exception text/palette renderer, both useful development artifacts.

**Why it matters:** changing header fields, relocating reset code, or copying a
retail boot patch can affect whether the prototype reaches the game at all.

**Evidence:** Binary; public sources establish the prototype’s unfinished
development status but generally do not document this exact branch mechanism.

### 5.2 Mode dispatch and reachable content

The prototype dispatch table at `$039C` contains:

```text
$2484  Sega screen
$254C  title screen
$2BCE  level/demo path
$2BCE  duplicate level/demo alias
$34FC  Special Stage initializer
```

The duplicate entry is an actual alias, not a missing source label. Public
prototype reports describe title shortcuts, level-select behavior, and a
Special Stage; the binary explains how those visible paths are wired.

**Evidence:** Binary, with public behavior confirmation.

### 5.3 Zone records and level loading

The prototype has six compact 16-byte zone records beginning at `$1220A`.
Each record connects PLC IDs, level data, Map16 data, Map256 layout data,
music, and palette metadata:

| Zone | PLC pair | Level data | Map16 | Layout | Music | Palette |
|---|---:|---:|---:|---:|---:|---:|
| GHZ | `$04/$05` | `$0322E0` | `$030000` | `$033688` | `$81` | `$04` |
| LZ | `$06/$07` | `$035EF8` | `$035908` | `$037194` | `$82` | `$05` |
| MZ | `$08/$09` | `$039A14` | `$038F24` | `$03C258` | `$83` | `$06` |
| SLZ | `$0A/$0B` | `$046D20` | `$046000` | `$04A3A8` | `$84` | `$07` |
| SYZ | `$0C/$0D` | `$04D8F8` | `$04CB38` | `$050DD4` | `$85` | `$08` |
| SBZ | `$0E/$0F` | `$053A04` | `$0530F4` | `$05548C` | `$86` | `$09` |

The runtime path is:

```text
GM_Level $2BCE
  -> LevelSizeLoad $4914
  -> DeformLayers $3DF6
  -> LevelDataLoad $480A
  -> LevelLayoutLoad $48BA
  -> ExecuteObjects $8536
  -> BuildSprites $87A6
  -> level loop / collision / camera / VBlank
```

The important prototype buffers are the expanded layout at `$A400`, Map16 at
`$B000`, Map256/chunk memory at `$FF0000` in the source’s CPU notation, and
the object-position index around `$70000`.

**Why it matters:** a zone port is not complete when its art loads. Its header,
PLC pair, compressed layout, collision source, object stream, palette, music,
and completion transition must all satisfy the prototype loader.

**Evidence:** Binary; public zone names and unfinished-content reports confirm
the visible context.

### 5.4 S1 Map256 versus S2 Map128

The prototype and released S1 use the same broad terrain scale:

| Engine | Chunk size | Map16/block size | Raw chunk bytes |
|---|---:|---:|---:|
| S1 retail | 256×256 pixels | 16×16 pixels | `$200` |
| S1 prototype | 256×256 pixels | 16×16 pixels | `$200` |
| S2 | 128×128 pixels | 8×8 pixels | `$80` |

The basic Genesis tile remains 8×8 pixels. The incompatibility is the grouping
of tiles into blocks/chunks, plus layout stride, art-bank IDs, collision
arrays, and compression. Therefore raw S2 Map128 was not backported directly.
The adapter must combine each 2×2 group of S2 chunks into one S1 chunk, remap
Map16 IDs to the prototype art bank, compress the Map256 data, emit a new S1
layout, and keep collision indices aligned.

Feeding Map128 to the prototype’s fixed `$200` consumer explains “blown out,”
warped, or misaligned terrain: the loader consumes the wrong unit size and
interprets adjacent source data as one larger S1 chunk. This is an inference
strongly supported by the loader and conversion tests, not a global sprite
scale problem.

**Public comparison:** [Clownacy’s S1-to-S2 porting notes](https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/).

### 5.5 Objects and object ABI

The prototype object stream uses six-byte placement records containing X, Y or
flags, ID, and subtype-related data. The object-position index is around
`$70000`; object loading and execution pass through `$89EE`, `$8B22`, `$8536`,
and `$87A6`.

Prototype-specific object behavior includes:

```text
$02-$07  executable early/development objects
$08      null/shared-null behavior
$09      Special Stage Sonic
$0D      signpost family
$0E      title Sonic
$0F      Press Start/TM title object
$10      Sonic animation test
$11      bridge/development object
$16      null
```

Several corresponding retail IDs are null or do another job. This is why
copying a retail object list into the prototype can produce a valid-looking
placement record that dispatches to the wrong handler.

**Evidence:** Binary, strengthened by object-table inspection and runtime
experiments.

### 5.6 Debug mode is an engine path, not just a flag

The prototype contains a `DebugMode` path, `v_debuguse` state, and a table at
`$11E74`. Its early lists cover GHZ, LZ, MZ, SLZ, SZ, and CWZ identities and
are smaller/different from the retail lists. Prototype debug placement copies
the object’s position and ID without copying every render/status/subtype field
that retail copies.

The original prototype’s static debug data does not prove that debug is on by
default. Preview material sometimes showed debug enabled, but that is not the
same as the supplied ROM’s normal boot route. A customization that enables it
by default must enter the native state at a safe level-entry point and verify
cycling, placement, rendering, collision, B exit, and restart.

**Evidence:** Public + Binary. “Enabled by default” for the supplied ROM:
unproven. Any default-on build: Experiment until interactively accepted.

### 5.7 Player physics and control flow

Prototype initialization values recovered from the player object include:

```text
height:       $13
width:        $09
active width: $18
speed max:    $600
acceleration: $0C
deceleration: $40
jump force:   $680
```

The retail counterpart uses `$80` deceleration. The prototype’s outer control
path also lacks some later retail gates, including the full player-control
lock, water-slide, and wind-tunnel paths. The player modes are entered around
`$E96C` (normal), `$E98E` (jump), `$E9A8` (roll), and `$E9C6` (secondary jump),
with the main movement routine at `$E9E0`.

The prototype jump path accepts A/B/C, caps jump height around `$400`, and
uses a roll threshold around `$80`. Air steering doubles acceleration, clamps
to the current speed maximum, and exits early for a roll-jump status bit. The
death path is incomplete: a calculated dispatch can reach data at `$F91A`
instead of a valid finished transition.

**Why it matters:** a “speed uncapped” or action patch must hook the prototype
mode and status flow. It cannot assume retail control gates or retail death
targets.

**Evidence:** Binary; custom high-speed behavior is Experiment.

### 5.8 Collision and scrolling

The prototype preserves S1’s general collision organization but relocates its
arrays and buffers. Important routines include:

```text
$1014C  FindNearestTile
$101BE  FindFloor
$10264  FindFloor2
$103A4  FindWall
$1043E  ConvertCollisionArray
$104CE  Sonic_WalkSpeed
```

The algorithms retain recognizable branch/flip logic, but retail collision
pointers cannot be copied merely because routine names match. Scrolling passes
through `DeformLayers`; camera bounds and level-size data are zone-specific.

**Evidence:** Binary.

### 5.9 Sound driver and audio ABI

The prototype loader at `$1136` stops the Z80, copies an approximately
`$1C5C`-byte raw driver from around `$756D0` directly to Z80 RAM at `$A00000`,
initializes its area, and releases reset. The retail path around `$134A` uses a
different/later compressed-driver arrangement.

Public prototype reports describe audible differences such as the higher-
quality snare, a bad track `$92` pointer/crash, missing drowning/emerald/SEGA
chant material, and different credit/ending audio. The binary adds the
mechanism: the driver image and loader contract differ.

“Native S1 sound driver” therefore needs a qualification:
**prototype-native** and **retail-native** are separate choices. Sound does
not decide whether level chunks are 128×128 or 256×256; audio, graphics, map
data, and VRAM are separate contracts.

**Evidence:** Public + Binary. Custom music, voice-map, channel-profile, and
SFX work is Experiment and requires listening acceptance.

### 5.10 Detailed public behavior inventory

The public catalog contains more than the short description “unfinished Sonic
1.” The following observations distinguish what the prototype itself does from
what later customization work added. They are public observations, not claims
inferred from my custom builds.

**Title, menu, and route behavior.** The prototype uses a standard SEGA title
screen; the SEGA scream and the “Sonic Team Presents” screen are absent. The
title lacks the final trademark symbol but contains a `PRESS START BUTTON`
prompt. `A+START` opens level select directly. The old names “Sparkling Zone”
and “Clock Work Zone” remain in the menu, and cross markers appear beside
unfinished routes. The documented route is GHZ Acts 1–3, MZ Acts 1–3,
Sparkling Act 1, and Star Light Act 1; completing the accessible Star Light
Act 1 returns to the SEGA screen. The catalog also notes a brighter title
palette and missing final player frames.
([Hidden Palace, 2021](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

**Rules that were still being developed.** The HUD says `RING` rather than
`RINGS`; zero rings and a nearly expired timer do not flash red; continues and
checkpoint lampposts are absent; 50 rings award a life, with no second life at
200 rings; `START+A` can return to the title; music continues during pause;
time-over is absent and the timer wraps to 9:00 after 9:59; normal in-level
Special Stage access is not implemented; and end-of-act bonus scoring is
absent. Instead, the prototype uses a distinctive jump at act completion. The
catalog also records missing score multiplication, only the Green Hill boss,
a debug/jump input interaction, and zones where falling can warp Sonic upward
or leave him falling indefinitely.
([Hidden Palace, 2021](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

**Green Hill and Labyrinth.** Green Hill retains a functional rolling-ball
hazard that can follow Sonic, carry momentum downhill, interact with slopes
and half-pipes, push or crush Sonic depending on contact, and expose collision
edge cases. It does not correctly understand path-swap flags and does not
perform all of the destructive behaviors suggested by old previews. Flowers
and Newtrons have different colors, platforms move together, and the boss has
different defeat presentation and music persistence. Labyrinth uses a
different open-cave background, lacks water and bubbles, has no placed objects
or badniks in its acts, has a very small debug list, can warp Sonic to the top
after a pit fall, and has no boss. Jaws and Burrobot code/art exist but are
unreferenced.
([Hidden Palace, 2021](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

**Marble and Star Light.** Marble has animated UFOs in the background, Spikes
where the final Caterkiller is used, functional Splats through debug, and a
crushing-platform gimmick that predates the final switch-controlled platform.
Breaking blocks gives no points; Act 3 has no boss and uses a signpost; and a
camera-lock bug can occur beneath the signpost area. Star Light has different
foreground/background art, slope and half-pipe collision that can slow Sonic
unexpectedly, loop lights, debug seesaws without their spike-ball propulsion,
and sparse or missing badnik coverage. Its accessible act returns to the SEGA
screen. An apparent physics issue in these zones can therefore be an original
layout/object omission rather than a new movement bug.
([Hidden Palace, 2021](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

**Sparkling and Clock Work.** Sparkling begins with a four-way turning spike
chain and uses a neon nighttime background with flashing billboards and stars.
Roller exists in the object list but is unused; Act 2 becomes increasingly
barren, Act 3 has no objects, bumper scoring is absent, and there is no boss.
Clock Work is the prototype name for Scrap Brain; its title card reads
“CLOCK ORK ZONE” because the `W` art is missing. Clock Work backgrounds are
incomplete or reused, acts have little or no object population, prototype
foreground tiles and small rotating circles survive, conveyor belts are
nonfunctional, no act can be completed, and Act 3 is not selectable. Ball Hog
data appears to be planned but unreferenced.
([Hidden Palace, 2021](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

**Special Stage.** The prototype uses one known layout rather than the final
set, lacks the special-stage fade and completion screen, does not allow Debug
Mode, and does not make goal spheres exit normally. Touching the red-sphere
line ends the stage after an unusual acceleration and stop; A/B control
rotation rather than jump; START resets rotation speed. Rings, bumpers, and
rotation-control spheres are present, but emeralds and disappearing squares
are not implemented; a green block appears to be a placeholder. This supports
my binary finding that a menu with eight stage choices does not automatically
mean eight physical prototype layouts.
([Hidden Palace, 2021](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

**Sound and preview-era context.** The public record reports a higher-quality
snare, glitches near the end of the 1-Up cue, an invalid track `$92` pointer
that crashes the game, different credit instrumentation, a slightly different
ending-BGM ending, and absent drowning, emerald, and SEGA-chant material.
Contemporary preview material showed debug mode in some magazine screenshots,
along with features such as the act-end jump, Green Hill rolling ball, Marble
UFOs, and a possible early Special-Stage route. Preview evidence represents
development history; it does not prove that every preview feature is active in
the supplied dump.
([Hidden Palace, 2021](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29);
[Hidden Palace, n.d.](https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype);
[GamesRadar+, 2011](https://www.gamesradar.com/sonic-the-hedgehog-the-incredible-secrets-left-on-the-cutting-room-floor/))

I separate three meanings of “prototype difference”: a feature can be visible
in this dump, present only as unreferenced code/art, or shown in an earlier
preview build. I do not collapse the dump, source, and preview record into one
version.

## 6. What I learned by customizing the prototype engine

I made these developments on the prototype execution model; they are not
claims about the original 1989 build.

### 6.1 Graphics, mappings, DPLC, and animation

The graphics tests used a coordinated package of custom mappings, DPLC data,
animation tables, raw art, and palette data. The package was placed in a
separate expansion area and connected to the prototype's existing dynamic
upload path.

```text
separate expansion area  custom mappings, DPLC, animation, and raw art
native palette area       test palette data
```

The source package contained 204 frames. The largest source DPLC frame used
25 destination tiles; the reachable normal/alternate path was bounded to 24
tiles (768 bytes) for the prototype dynamic upload path.

The tests established that:

- a 32×40 Genesis-scale frame needs mapping, DPLC, art, palette, and
  animation agreement;
- mapping palette bits must be isolated to the intended palette line;
- the prototype’s DPLC source interpretation cannot consume every source
  frame automatically;
- normal and alternate animation paths need explicit wrappers/tables;
- frame-zero refresh/invalidation may be required to clear stale DPLC/cache
  state;
- prototype `BuildSprites` can reject ID-0 render-only objects, so effect
  objects need prototype-compatible admission handling.

This is why “the sprite is in the ROM” is not enough to prove that every pose
will render.

### 6.2 Physics and movement sequences

One staged movement test retained the prototype movement core and changed
selected constants and hooks:

```text
walk cap:          $0500
walk acceleration: $000C
walk braking:      $0028
sprint trigger:    $0500
sprint cap:        $0C00
sprint accel/brake:$0020
boost trigger:     $0C00
boost hold:        24 frames
boost cap:         $1FFF
boost acceleration:$0030
boost braking:     $0018
roll cap:          $1FFF
downhill force:    $0080
```

In the test notes, “uncapped” means uncapped relative to the prototype's normal airborne/roll
restrictions. `$1FFF` is still a practical signed-safe ceiling, not infinite
velocity. The airborne hook removed the prototype `$500` cap and roll-jump
early exit while preserving jump height, steering, and the original tail flow.

The lesson was to patch a narrow seam in the prototype routine instead of
replacing the complete player object. Modified speed behavior still requires separate
ground, jump, roll, slope, boundary, collision, animation, and hardware tests.

### 6.3 Action and state-machine sequences

Several action sequences were modified and tested in separate stages:

- grounded charge/release, direction lock, and roll handoff;
- directional launch with timers and direction lock;
- aerial action arming and execution;
- a secondary airborne movement sequence;
- roll-jump state handling;
- an air-only, one-use-per-jump protection sequence;
- temporary visual/player invincibility and offensive collision state;
- corresponding animation and sound hooks.

These tests exposed that a modified action is not complete until its state,
animation, collision, sound, art upload, object slots, and restart behavior all
agree. Air-protection testing in particular exposed dynamic-effect allocation
and collision coverage issues.

### 6.4 VRAM, DMA, and stale-state ownership

The prototype’s runtime resource ownership became one of the most important
discoveries. Dynamic effect art around `$5C0` can overlap prototype explosion
art. Title-card/effect slots are reused; slot 7 is associated with vanish-
Sonic state. Stale player/effect RAM can survive into a new action, and queued
level DMA can still be active when an effect requests art.

VBlank/mainline ordering also matters: a VInt hook can start a transfer while
mainline work is in progress, and title register value `$8114` was observed to
hang where `$8134` was the correct wait-path value in the relevant experiment.

These are not ordinary “bad pointer” bugs. They are ownership and timing
contracts of a small 68000/VDP runtime.

### 6.5 Menu, title, level-select, and Special Stage sequences

The title tests replaced incompatible animated title art with static test data
and iterated direct-input, VInt-input, and mainline-input hooks.
Held/pressed buttons, timeout fallback, and level-select entry were all tried;
complete title-to-gameplay acceptance remained separate from build success.

The selector tests used two-column selection, a first test entry, a default
test route, and aliases for unavailable Act 3 data. One test entry had to alias
existing data because the prototype has no valid Zone 6 header/object/collision
set.

The menu tests also used persistent per-stage state and a selected Special
Stage index. Because only one physical Special Stage layout was available for
the test, several menu choices initially shared one layout;
unique layouts were not implied by multiple menu entries. Prototype Special
Stage cells have their own semantics, including `$13` emerald-associated
behavior, and cannot automatically be treated as retail cells.

### 6.6 Imported level data and objects

One level-conversion test generated Map16, compressed Map256, and layout data.
An adapter decompressed the generated Map256 into prototype buffers. This is an
adapter around the prototype loader, not a replacement of the engine’s chunk
format.

S2 object streams likewise need ID/handler translation, not merely copied
coordinates. An imported level can look visually close while still spawning
the wrong handler, using the wrong collision array, or lacking the prototype’s
completion trigger.

### 6.7 Sound-driver and music customization

Music work preserved the selected native Z80 ABI while changing song payloads,
track registration, voice maps, channel roles, SFX, and instrument profiles as
separate experiments. The research rule is to trace source track → runtime
channel → `smpsSetvoice` → audible role before changing a timbre. Static
registration or a successful launch is not audio acceptance; the exact child
must be listened to against its stated reference.

This also explains why “use the native S1 sound driver” does not solve map,
graphics, sprite scale, or VRAM problems. It preserves an audio interface only.

### 6.8 Anti-gravity and custom slopes

The anti-gravity work is a customization of the prototype’s measured S1
collision/movement backend. It is not an original prototype feature. The
prototype already has angle-based terrain behavior: `obAngle`, floor/wall
probes, slope resistance, roll repel, and collision arrays. The customization
uses those native pieces as the backend and supplies the missing gravity
context and directional probes. The retail S1 source exposes the same general
object-angle and collision organization, including `obAngle`, player
velocity/inertia fields, and the `$200` Map256 chunk constant.
([Sonic Retro, n.d.](https://raw.githubusercontent.com/sonicretro/s1disasm/AS/_Constants.asm);
[prototype slope source](REDACTED_LOCAL_REFERENCE)

#### First inverse-gravity slice

The first active slice did more than negate Y velocity:

- the early active candidate recorded its state at `$FFFFFE14`, which exposed
  the danger of colliding with the prototype’s underwater-air word; the safer
  follow-up reserves `$FFFFFE13` and leaves `$FFFFFE14–$FFFFFE15` untouched;
- it wrapped `SpeedToPos` and `ObjectFall` so position integration and
  acceleration could use the reverse convention;
- it temporarily rotated the stored surface angle by 180 degrees when the
  native `AnglePos`/slope routines had to treat a ceiling as the active
  surface, then restored the logical angle used by animation and input;
- it used the prototype’s two-point “do not run on walls” probe as an airborne
  ceiling probe;
- it adapted jump-height, jump-direction, and jump-launch sign conventions;
- it guarded slope resistance, roll repel, and slope detachment so the custom
  reverse-gravity behavior did not run during ordinary jumps;
- it kept Debug Mode controls separate: A toggled the experimental gravity
  state, B retained placement, and C retained jump.

The implementation was preserved as a separate child test with a manifest
recording the reverse ceiling probe, upward launch, slope handling, and
resource-safe scope. This is implementation evidence, not complete gameplay
acceptance.

#### Generalized gravity-vector rewrite

The later rewrite changed the model from “normal versus inverted Y” to a
world-space gravity vector. Each player context stores:

```text
$29  gravity direction: down, right, up, left
$2A  mode: surface, zero-gravity, free-flight
$2B  initialized/affected/free/super/flyer flags
$2C  transition timer or reserved transition state
$2E  character physics profile
```

Surface mode adds one of four acceleration vectors:

```text
down   ( 0,  $38)
right  ($38,  0)
up     ( 0, -$38)
left   (-$38, 0)
```

Zero-gravity integrates existing velocity without adding acceleration. Free
flight suppresses surface attachment. The rewrite reuses the prototype’s
cardinal wall/ceiling/floor probes and native slope routines through a
collision gate. It therefore adapts the backend instead of copying addresses
from a different engine into the S1 prototype.

The monitor request range was extended experimentally:

```text
$0A  gravity down       $0D  gravity left
$0B  gravity right      $0E  zero gravity
$0C  gravity up         $0F  restore down gravity
```

Standard, enhanced, and flight-oriented profiles share the kernel; the latter
profiles may move freely in zero-gravity mode. Visible tests for all
directions, zero gravity, and profiles remain pending. The implementation and
design notes are retained in the private research archive.

#### What “custom slopes” means here

There are three layers, and they should not be confused:

1. **Native S1 slope backend.** The prototype samples collision surfaces,
   stores an angle, applies slope resistance and roll repel, and uses collision
   arrays. This existed before my customization.
2. **Gravity-aware slope adaptation.** The new wrappers present a
   gravity-relative angle to the native routines only when the active surface
   is a ceiling or wall, then restore the world/surface angle. Detachment and
   landing clear the correct airborne/inertia bits. This is what makes an
   ordinary S1 slope routine usable under a changed gravity vector.
3. **Presentation and authored-level fixes.** The slope-facing correction
   changes only grounded non-flat animation facing based on nonzero horizontal
   travel; it deliberately leaves collision, inertia, gravity, and art data
   alone. The v13 child changed 60 bytes, output SHA-1
   `8514da01acd849db25a36b6d0cff063b7baed661`, and retained previous movement
   behavior. Later imported levels also require valid angle/collision-index
   data; a visually sloped chunk without matching collision data is not a
   working slope.

The presentation-only test changed only the grounded non-flat facing hook; its
manifest records the exact hook and preserved scope. The general design
contract is retained in the private collision/resource notes.

#### Current boundary

The tester observed real partial anti-gravity, but also sinking, incorrect
floor/ceiling handling, altered jump behavior, slow motion, jerky debug
placement, and crashes in some branches. Therefore anti-gravity, directional
gravity monitors, complete wall transitions, and fully mirrored slope/jump
behavior remain experimental. A proper acceptance pass must test flat floor,
ceiling, right/left wall, shallow/steep slopes, loops, jump/land, roll, camera,
debug exit, and restart on one exact child ROM.

## 7. Observations from controlled modifications

The following observations came from modifying selected sequences and then
checking the exact resulting child ROMs. They are not claims about the
original prototype’s design. They are drawn from the unpublished research logs
and exact build records (Project Research Notes, 2026b).

| Test area | Observed result | Interpretation |
|---|---|---|
| Exact reconstruction | A public source rebuild matched the supplied prototype byte-for-byte. | Source parity was established before using the source for comparison. |
| Graphics sequence | A complete-looking art package could still show missing poses, stale tiles, or rejected effect objects. | Mapping, DPLC, animation, palette, and object admission must be tested together. |
| Movement sequence | Higher speed could work in one state while failing during jumps, rolls, slopes, boundaries, or restart. | A narrow movement hook is safer, but every state still requires visible testing. |
| Action sequence | State changes could work while animation, collision, sound, or resource upload failed. | An action is a coordinated runtime contract. |
| Menu sequence | Menu entries could be visible while routes fell back to another level or failed to return from gameplay. | A selector table does not prove a complete route. |
| Input sequence | An extra controller read consumed pressed-button edges before menu code used them. | Input must be sampled once per intended frame path. |
| Audio sequence | Timing, balance, voice choice, queue dispatch, and DAC conversion each produced different audible failures. | Audio changes require channel tracing and listening acceptance. |
| Resource sequence | Dynamic art overlapped existing VRAM or DMA/object ownership, causing corruption or freezes. | VRAM, VBlank, DMA, object slots, and stale RAM are part of correctness. |
| Gravity sequence | Partial inverse gravity produced sinking, bad surface selection, altered jumps, slow motion, and crashes. | Gravity requires directional collision and state transitions, not only inverted Y velocity. |
| Slope sequence | Native slopes could render while gravity-relative attachment, facing, landing, or detachment remained incomplete. | Visual slope data and collision behavior must be validated independently. |
| Imported-level sequence | Terrain could look close while using the wrong object, collision, or completion data. | Imported levels need translated headers, layouts, objects, collision, and transitions. |

### 7.1 Additional firsthand and exact-run observations

Several practical observations are especially important to preserve because
they are easy to lose when the work is summarized only as source changes:

- Selector rows could be displayed and entered while many routes still loaded
  fallback content. A visible selector therefore proved menu reachability, not
  distinct level data.
- A visible goal object could be reached while the scene became corrupted before
  a readable results screen or title return appeared. The completion handler
  being reached in a trace was not treated as visible acceptance.
- Pausing and resuming could leave a corrupted frame, showing that pause
  handling also has to preserve VDP, DMA, object, and sprite state.
- A route-specific palette test leaked its palette into another route when a
  held input combination left a marker uncleared. Clearing and restoring route
  state was required before palette loading.
- A palette test changed ring colors unintentionally. Restoring only the native
  ring ramp corrected the resource ownership problem without changing the
  route's other palette data.
- A placed object appeared at the wrong height until editor coordinates were
  interpreted as 16-pixel cells rather than individual pixels.
- Audio tests revealed independent failures in timing, balance, instrument
  choice, transition data, queue dispatch, and converted DAC material. Changing
  one musical sequence could not safely be allowed to alter another sequence's
  channel profile or ending.
- One menu/audio input failure was caused by reading the controller twice in the
  same path. The first read consumed the pressed edge before the intended menu
  handler saw it.
- A zone value could be set correctly while a generic dispatcher bypassed the
  intended zone loader, producing an address error. Zone selection, loader
  dispatch, collision data, and object data must be checked separately.
- The background could remain correct while the player or HUD became corrupt,
  and the player could disappear only after an animation frame advanced. This
  isolated dynamic PLC/DMA timing from the background art itself.
- Partial inverse gravity produced real movement changes but also sinking,
  incorrect floor/ceiling selection, altered jumps, slow motion, jerky placement,
  and crashes. These negative results are part of the finding and not merely
  discarded failed builds.

These observations support a general rule: a source-level change is only one
part of a prototype-engine experiment. The route, state transitions, resource
ownership, visible output, audio output, and restart path must be checked on the
same exact child ROM.

### Generic gravity and slope test records

| Test | Scope | Evidence status |
|---|---|---|
| Inverse-gravity test | Reverse motion, gravity-relative slope wrappers, ceiling probing, landing, and jump-sign adaptation. | Experimental; visible acceptance pending. |
| Gravity-vector test | Four cardinal directions, surface/zero/free modes, profiles, and monitor requests. | Static validation passed; visible acceptance pending. |
| Slope-facing test | Grounded non-flat facing correction only. | Static validation passed; visible acceptance pending. |
| Resource-safety test | Dynamic art, DMA ordering, object slots, and palette ownership. | Several causes were isolated; full runtime acceptance pending. |

All subsequent child builds remain append-only and should be identified by their
parent hash, output hash, changed-byte range, checksum, and evidence status.
Filenames or feature labels alone are not sufficient provenance.

## 8. Local research corpus

This is the “all notes” map. The files are complementary rather than
duplicates:

### Prototype disassembly and format research

- [`sonic1prototype_disasm.md`](REDACTED_LOCAL_REFERENCE) — detailed address,
  routine, buffer, object, and format notes.
- [`S1_PROTO_FRESH_DISASM_CROSSCHECK_2026-09-05.md`](REDACTED_LOCAL_REFERENCE)
  — fresh public-source rebuild, fresh binary pass, and public cross-check.
- [`S1_PROTO_VS_REV01_AND_S2_RESEARCH_NOTES.md`](REDACTED_LOCAL_REFERENCE)
  — focused prototype/retail/S2 comparison.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — source-level prototype/retail semantic mapping.
- Private rebuild-side compatibility cross-reference — source and runtime
  mapping notes retained in the research archive.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — unresolved reverse-engineering and compatibility tasks.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — project boundaries and prototype-engine direction.

### Build and runtime evidence

- Private append-only build manifests — parent/output hashes, changed-byte
  scopes, checksums, and acceptance status.
- [`BUILD_PLAYABILITY_VERIFICATION_2026-08-04.md`](REDACTED_LOCAL_REFERENCE)
  — build integrity versus playability boundary.
- [`PLAYABILITY_TEST_2026-08-03.md`](REDACTED_LOCAL_REFERENCE)
  — controlled playability observations.
- [`TRACE_MILESTONE_2026-08-03.md`](REDACTED_LOCAL_REFERENCE)
  — trace milestones and route evidence.
- [`RENDERING_GLITCH_2026-08-03.md`](REDACTED_LOCAL_REFERENCE)
  — rendering failure analysis.
- [`WORKSPACE_STATUS.md`](REDACTED_LOCAL_REFERENCE) — status snapshot and
  verification boundaries.

### Ongoing engine-customization logs

- Private gameplay logs — exact-ROM route, rendering, collision, input, and
  transition observations.
- Private patch notes — causes, corrections, regressions, and test boundaries.
- Private gravity/slope notes — collision context, state fields, probes, and
  remaining acceptance tests.

The private build archive is the authoritative artifact lineage. Its manifests,
patch notes, and ROM SHA-1 values must be consulted for any particular child;
this handoff intentionally omits project-specific names.

## 9. Public comparison sources

The public record mostly documents visible prototype symptoms. I add the
internal addresses, tables, pointers, and loader explanations. A public source
agreeing with a local label is confirmation, not automatically a new discovery.

- [Hidden Palace — Sonic the Hedgehog (Prototype)](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29)
  — prototype identity, visible content, gameplay rules, zones, Special Stage,
  and audio observations.
- [Hidden Palace — Dreams Come True: Sonic 1 (MD) Prototype](https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype)
  — release context and preview/debug history.
- [The Cutting Room Floor — Proto: Sonic the Hedgehog (Genesis)](https://tcrf.net/Proto%3ASonic_the_Hedgehog_%28Genesis%29)
  — public catalog link used for the prototype feature record. Where the page
  is inaccessible, the accessible Hidden Palace record is the textual source
  used for the corresponding claims.
- [Mega-Drive-Developers-Collective — Sonic-1-Prototype](https://github.com/Mega-Drive-Developers-Collective/Sonic-1-Prototype)
  — independent research-disassembly context.
- [Totally-Not-Filter — s1-proto-disasm](https://github.com/Totally-Not-Filter/s1-proto-disasm)
  — split prototype source used for the exact fresh rebuild.
- [Sonic Retro — Sonic 1 disassembly](https://github.com/sonicretro/s1disasm)
  — released REV01 source comparison.
- [Sonic Retro — S1 constants](https://github.com/sonicretro/s1disasm/blob/AS/_Constants.asm)
  — retail constants and buffer definitions.
- [Clownacy — Porting Sonic 1’s levels to Sonic 2](https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/)
  — S1/S2 level-format, chunk-size, VRAM, animation, object, and sound
  compatibility context.

## 10. APA-style references

Clownacy. (2023, September 9). *Porting Sonic 1’s levels to Sonic 2*.
Clownacy’s Corner. https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/

GamesRadar+. (2011). *Sonic the Hedgehog: The incredible secrets left on the
cutting room floor*. https://www.gamesradar.com/sonic-the-hedgehog-the-incredible-secrets-left-on-the-cutting-room-floor/

Hidden Palace. (2021, January 1). *Sonic the Hedgehog (Prototype)*. Hidden
Palace. https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29

Hidden Palace. (n.d.). *Dreams come true: Sonic 1 (MD) prototype*. Retrieved
September 5, 2026, from
https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype

Mega-Drive-Developers-Collective. (n.d.). *Sonic-1-Prototype: Research
disassembly of the Sonic 1 prototype*. GitHub.
https://github.com/Mega-Drive-Developers-Collective/Sonic-1-Prototype

Project Research Notes. (2026a). *Sonic 1 prototype disassembly notes*
[Unpublished research notes]. Private research archive.

Project Research Notes. (2026b). *S1 prototype and prototype-engine
customization research record* [Unpublished research and development record].
Private research archive.

Sonic Retro. (n.d.). *Sonic 1 disassembly*. GitHub.
https://github.com/sonicretro/s1disasm

Sonic Retro. (n.d.). *_Constants.asm* [Source code]. GitHub.
https://raw.githubusercontent.com/sonicretro/s1disasm/AS/_Constants.asm

The Cutting Room Floor. (n.d.). *Proto: Sonic the Hedgehog (Genesis)*. The
Cutting Room Floor. Retrieved September 5, 2026, from
https://tcrf.net/Proto%3ASonic_the_Hedgehog_%28Genesis%29

Totally-Not-Filter. (n.d.). *s1-proto-disasm: A split multi-assembler
disassembly of the Sonic 1 prototype*. GitHub. Commit
`8c76650716d8df315abe15e41e85e4bc454cf554`.
https://github.com/Totally-Not-Filter/s1-proto-disasm

## 11. Research conclusion

The prototype is different because it is an earlier, partially instrumented
engine branch, not simply retail S1 with unfinished maps. Its visible quirks
come from concrete internal differences: a permissive checksum path, early
mode table, six-zone records, Map256 loader, prototype object IDs and field
rules, smaller debug tables, earlier player control/death logic, raw Z80
driver loading, and prototype-specific DMA/VRAM/object ownership.

That is also why I had to layer my customization work carefully. I kept the
prototype’s native execution model where possible and added adapters or narrow
hooks for graphics, DPLC, physics, actions, maps, menus, debug entry, and
sound. The experiments did not “prove” every feature merely because a ROM
assembled or booted; they showed exactly where the prototype ABI makes a
custom engine change succeed, fail, or require a dedicated acceptance test.
