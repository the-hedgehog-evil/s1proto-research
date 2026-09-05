# Sonic 1 Prototype: Master Research Index and Engine-Difference Record

**Working date:** 2026-09-05  
**Scope:** the supplied Sonic 1 prototype, its comparison with released Sonic 1
REV01, and the engine customizations developed on the prototype execution
model.  This record is an index and synthesis of the local research corpus;
the linked logs remain the detailed evidence for individual experiments.

## What this document corrects

The fresh disassembly cross-check was a narrow audit. It answered: “Can a
current public split source rebuild the supplied prototype, and do selected
addresses and routines agree with a fresh binary pass?” It was not the whole
research record.

The larger question is why the prototype is difficult to customize. The short
answer is that it is not merely a released Sonic 1 with unfinished levels. It
is an earlier engine branch with different startup code, tables, addresses,
object fields, data contracts, sound loading, player logic, and development
paths. A customization must preserve those contracts or write an adapter for
them.

The custom work described here is engine customization performed on that
prototype. It is not presented as a feature list of the original prototype.

## 1. Evidence and provenance rules

Every conclusion in this index is labeled as one or more of:

- **Public:** reported by an accessible prototype reference or technical
  source.
- **Binary:** confirmed by reading the exact ROM, rebuilding it, following
  code/data references, or comparing the prototype with REV01.
- **Experiment:** observed in a named child build, debugger trace, emulator
  run, or controlled asset test.
- **Inference:** a technical explanation supported by the preceding evidence
  but not yet accepted by a complete visible, audible, or hardware test.

Static assembly, hash equality, and headless emulator output establish
integrity. They do not by themselves establish that a menu route, animation,
collision interaction, sound, or physical Genesis test works. The research
therefore keeps source/build evidence separate from interactive acceptance.

### Exact prototype subject

```text
ROM:       PROTOTYPE_ROM
Size:      524288 bytes / 512 KiB
SHA-1:     0b38a66d5e2ffa2394fccb41e4871419cd0a077d
Header:    blank title, 1989.JAN, GM 00000000-00, checksum 0000
Region:    JU
```

The current public split source used for the fresh rebuild is commit
[`8c76650716d8df315abe15e41e85e4bc454cf554`](https://github.com/Totally-Not-Filter/s1-proto-disasm/tree/8c76650716d8df315abe15e41e85e4bc454cf554).
It assembled to the same 512 KiB size and SHA-1 as the supplied ROM. This
means the local research is not a claim that every source line was recreated
independently from zero. It combines an independently checked binary pass,
public source comparison, exact-ROM validation, semantic cross-references,
and original customization experiments.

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

The analysis proceeded from the exact ROM outward:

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
7. Make one controlled engine customization per child where possible, record
   the parent/output hash, and separate static, emulator, visible, audible,
   and hardware evidence.
8. Use play/debug observations to explain failures that static code analysis
   alone could not expose: stale DPLC state, VRAM overlap, DMA ordering, object
   slot reuse, and incomplete transitions.

The public prototype-disassembly projects describe a bit-perfect/source-split
workflow, including separate level, sound, screen, and miscellaneous areas.
That public organization was useful provenance, but it was not treated as
proof until the local source rebuild and exact-ROM comparison succeeded. The
retail S1 source was used as a semantic comparison because it exposes the
engine’s constants, object fields, collision data, `map16`/`map256` folders,
and sound organization; it is not the source of the prototype’s addresses.
([Mega-Drive-Developers-Collective, n.d.](https://raw.githubusercontent.com/Mega-Drive-Developers-Collective/Sonic-1-Prototype/main/README.md);
[Sonic Retro, n.d.](https://github.com/sonicretro/s1disasm);
[Totally-Not-Filter, n.d.](https://github.com/Totally-Not-Filter/s1-proto-disasm))

The prototype and REV01 differ at 507,680 byte positions. That count is not a
similarity percentage: relocation, asset reorganization, tables, compressed
data, and prototype-only material all contribute to it.

## 4. Fresh disassembly and exact-ROM verification

The fresh pass confirmed these binary facts:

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

The fresh pass is documented in
[`S1_PROTO_FRESH_DISASM_CROSSCHECK_2026-09-05.md`](REDACTED_LOCAL_REFERENCE).
The detailed semantic notes are in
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
inferred from our custom builds.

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
our binary finding that a menu with eight stage choices does not automatically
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

This inventory matters because “prototype difference” has three meanings: a
feature can be visible in this dump, present only as unreferenced code/art, or
shown in an earlier preview build. The dump, source, and preview record must
not be collapsed into one version.

## 6. What we learned by customizing the prototype engine

These are developments made on the prototype execution model, not claims
about the original 1989 build.

### 6.1 Graphics, mappings, DPLC, and animation

The player graphics integration used a coordinated package:

```text
$080000  custom mappings
$082000  custom DPLC table
$083000  animation tables
$084000  raw art
$001CBC  player palette
```

The source package contained 204 frames. The largest source DPLC frame used
25 destination tiles; the reachable normal/alternate path was bounded to 24
tiles (768 bytes) for the prototype dynamic upload path.

The experiments established that:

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

### 6.2 Physics and high-speed movement

The staged movement customization retained the prototype movement core and
changed selected constants/hooks:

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

“Uncapped” means uncapped relative to the prototype’s normal airborne/roll
restrictions. `$1FFF` is still a practical signed-safe ceiling, not infinite
velocity. The airborne hook removed the prototype `$500` cap and roll-jump
early exit while preserving jump height, steering, and the original tail flow.

The lesson was to patch the narrow seam in the prototype routine instead of
replacing the complete player object. High speed still requires separate
ground, jump, roll, slope, boundary, collision, animation, and hardware tests.

### 6.3 Actions and state machines

Custom action development added, in separate stages:

- grounded Spin Dash charge/release, direction lock, and roll handoff;
- Peel Out charge/launch with timers and direction lock;
- drop-dash arming/execution;
- jump dash;
- roll-jump action handling;
- air-only, one-use-per-jump Insta-Shield;
- temporary visual/player invincibility and offensive collision state;
- custom action animation and sound hooks.

These experiments exposed that an action is not complete until its state,
animation, collision, sound, art upload, object slots, and restart behavior all
agree. Insta-Shield testing in particular exposed dynamic-effect allocation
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

### 6.5 Menu, title, level-select, and Special Stage work

The title experiments replaced incompatible animated title art with static
custom data and iterated direct-input, VInt-input, and mainline-input hooks.
Held/pressed buttons, timeout fallback, and level-select entry were all tried;
complete title-to-gameplay acceptance remained separate from build success.

The level-select work added two-column selection, Green Hill as the first
entry, Sparkling as a default test route, and aliases for unavailable Act 3
data. The `F` entry had to alias existing data because the prototype has no
valid Zone 6 header/object/collision set.

The menu scaffold also added eight persistent emerald-stage bits and a
selected Special Stage index. The prototype has only one physical Special
Stage layout in this work, so eight menu choices initially shared one layout;
unique layouts were not implied by eight menu entries. Prototype Special
Stage cells have their own semantics, including `$13` emerald-associated
behavior, and cannot automatically be treated as retail cells.

### 6.6 Imported level data and objects

The Death Egg conversion work generated `map16.bin`, `map256.kos`, and
`layout.bin`. The bridge decompresses the generated Map256 into prototype
buffers. This is an adapter around the prototype loader, not a replacement of
the engine’s chunk format.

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

The source implementation is
[`s3k_antigravity_motion.asm`](REDACTED_LOCAL_REFERENCE),
and the first active child was the `s3k-antigravity-slope-kernel` artifact:
SHA-1 `2cfb9bbe8e033062a827936390273e4e22b26a0f`, checksum `0xC354`. Its
manifest records the reverse ceiling probe, upward launch, slope handling, and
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
collision gate. It therefore adapts the backend instead of pasting S3K
addresses into an S1 prototype.

The monitor request range was extended experimentally:

```text
$0A  gravity down       $0D  gravity left
$0B  gravity right      $0E  zero gravity
$0C  gravity up         $0F  restore down gravity
```

Standard, super, and flyer profiles share the kernel; super/flyer may move
freely in zero-gravity mode. The implementation and design notes are
[`s3k_gravity_rewrite_motion.asm`](REDACTED_LOCAL_REFERENCE),
[`s3k_gravity_rewrite_handler.asm`](REDACTED_LOCAL_REFERENCE),
and [`s3k_gravity_vector_rewrite.md`](REDACTED_LOCAL_REFERENCE).
The vector child’s SHA-1 is
`945ee896a5c608642cea8a5a684729b6919ff18f`, checksum `0x3F55`; visible tests
for all directions, zero gravity, and profiles remain pending.

#### What “custom slopes” means here

There are three layers, and they should not be confused:

1. **Native S1 slope backend.** The prototype samples collision surfaces,
   stores an angle, applies slope resistance and roll repel, and uses collision
   arrays. This existed before our customization.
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

The presentation-only source is
[`s3k_slope_facing_animation.asm`](REDACTED_LOCAL_REFERENCE),
and its artifact manifest records the exact hooks and preserved scope. The
design contract is documented in
[`s3k_collision_and_resource_port.md`](REDACTED_LOCAL_REFERENCE).

#### Current boundary

The user observed real partial anti-gravity, but also sinking, incorrect
floor/ceiling handling, altered jump behavior, slow motion, jerky debug
placement, and crashes in some branches. Therefore anti-gravity, directional
gravity monitors, complete wall transitions, and fully mirrored slope/jump
behavior remain experimental. A proper acceptance pass must test flat floor,
ceiling, right/left wall, shallow/steep slopes, loops, jump/land, roll, camera,
debug exit, and restart on one exact child ROM.

## 7. Development lineage and checkpoints

The prototype-engine customization history is indexed below. These names are
lineage anchors; the full chronological details remain in
[`SCOURGE_PROGRESS_TRACKER.md`](REDACTED_LOCAL_REFERENCE)
and the larger gameplay/patch logs.

| Stage | Development | Artifact/evidence |
|---|---|---|
| SG-00 | Exact overlay foundation and prototype hash reproduction | Source/ROM parity established |
| SG-01 | First custom player sprite, mappings, DPLC, palette, Sparkling route | `sonic1prototype_scourge_sparkling_test.bin`, SHA-1 `c8d8c7bd3f7c796e7561febbddbf1254a5d4c01a` |
| SG-02 | Native 32×40 standing-frame import and relocated art bank | `sonic1prototype_scourge_reference_standing_test.bin`, SHA-1 `eaa2e95dea44ef3e526303dfd6b3dba625cd64dd` |
| SG-03/04 | Full frame package and staged walk/sprint/boost/roll movement | Source/child experiments; reachable-frame coverage remained open |
| SG-05 | No-abilities/full-movement recovery checkpoint | SHA-1 `9dec793f9030e20944c1fd4b657f94690d4833c7`; SHA-256 `69696f7401150851ffe6ff8a40d051af530c63f37486bba41ce192fde04c3cbb` |
| SG-06 | Spin Dash, Peel Out, jump/drop dash, Insta-Shield branches | SHA-1 `365df044e1e1b405830464c6f65ea68a37342063`; experimental/partial |
| SG-07 | Static custom title path | SHA-1 `5f4ee3db1483f25c89c139704643f2f9f19b241e` |
| SG-08 | Relocated roll/charge resources; restart freeze investigation | `scourge_moveset_v1.bin`, SHA-1 `4bedefbc4dc2e7fa8235b19515545a2cb45f74c9`; freeze at `CA0F08` |
| SG-09 | Spin Dash checkpoint and air-only Insta-Shield | SHA-1 `be14677ba2e35900da7f835a593f676daafd66c4`; SHA-256 `b82f250f2c438082371f890408e77d20415ef8348fb0a450f5e24fa7f7c15a20` |
| SG-10/11 | Peel Out iterations, signs, title polish, synchronous tile writes | Experimental; no fully accepted Peel Out checkpoint |
| SG-12/14 | Level select, Act 3 routes, emerald scaffold, title-input fixes | Implemented experimentally; end-to-end route acceptance open |
| SG-15 | Sparkling visual passes and moonlit/cyan-blue presentation | Latest experimental SHA-1 `038b83f9fab5bb1fc0ba48c83d4ec1d98b204593` |

### Gravity and slope child artifacts

| Artifact | Scope | Evidence status |
|---|---|---|
| `s3k-antigravity-slope-kernel` — SHA-1 `2cfb9bbe8e033062a827936390273e4e22b26a0f` | Inverse vertical motion, gravity-relative slope wrappers, ceiling probe/landing, jump sign adaptation | Experimental; visible acceptance pending |
| `s3k-gravity-vector-rewrite` — SHA-1 `945ee896a5c608642cea8a5a684729b6919ff18f` | Four gravity directions, surface/zero/free modes, character profiles, monitor requests | Static validated; visible acceptance pending |
| `m-antisonic-scourge-gravity-vector-character` — SHA-1 `4fcb50de4ffee5d88d8749d2d4be2cd69202f5ef` | Scourge-only slot dispatch and relocated gravity context | Scourge/template visible test pending |
| `s3k-slope-facing-animation` — SHA-1 `8514da01acd849db25a36b6d0cff063b7baed661` | Grounded non-flat facing correction only | Static validated; visible acceptance pending |

Later prototype-engine customization work in the Scourge workspace includes
converted MF1/DEZ level repair, native-object/debug curation, menu/SRAM/VDP
repair, sound-test and music routing, SFX inventory, and exact native
Sparkling/White Acropolis voice-profile investigations. Those later builds
are not evidence about the original prototype and must be read through their
own `PATCH_NOTES.md`, `BUILD_INFO`, exact SHA-1, and acceptance status.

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
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — rebuild-side compatibility cross-reference.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — unresolved reverse-engineering and compatibility tasks.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — project boundaries and prototype-engine direction.

### Build and runtime evidence

- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — chronological customization lineage and artifact hashes.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — focused action/VRAM/collision checkpoint.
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

- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — prototype-engine project context and naming.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — large exact-ROM gameplay log; use the named ROM/hash for every claim.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — large append-only patch/build record.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — later debug/object experiments; not evidence that original debug was
  default-on.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — open compatibility and acceptance work.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — collision, gravity-vector, per-player state, debug-control, slope, and
  shared-resource contract.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — gravity modes, directions, monitor requests, character profiles, and
  remaining acceptance boundary.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — first inverse-gravity wrappers around the measured prototype routines.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — world-space vector motion and cardinal floor/wall/ceiling adaptation.
- [`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE)
  — presentation-only grounded slope/loop facing correction.

The build directories under
`[REDACTED_LOCAL_PATH]` are the immutable
artifact lineage. Their `BUILD_INFO`, `PATCH_NOTES.md`, and ROM SHA-1 values
are authoritative for a particular child; filenames alone are not.

## 9. Public comparison sources

The public record mostly documents visible prototype symptoms. Our binary work
adds the internal addresses, tables, pointers, and loader explanations. A
public source agreeing with a local label is confirmation, not automatically a
new discovery.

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
[Unpublished research notes]. Sonic development workspace.

Project Research Notes. (2026b). *S1 prototype and prototype-engine
customization research record* [Unpublished research and development record].
Sonic development workspace.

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

That is also why our customization work had to be layered carefully. We kept
the prototype’s native execution model where possible and added adapters or
narrow hooks for graphics, DPLC, physics, actions, maps, menus, debug entry,
and sound. The experiments did not “prove” every feature merely because a ROM
assembled or booted; they showed exactly where the prototype ABI makes a
custom engine change succeed, fail, or require a dedicated acceptance test.
