# Sonic 1 Prototype and Prototype-Engine Customization Research Record

**Working date:** 2026-09-05  
**Purpose:** Consolidated handoff for researchers studying everything recovered
from the supplied S1 prototype disassembly and from the engine customizations,
audio work, graphics work, physics work, and runtime experiments developed on
that prototype for Scourge.

This is the broad historical record. The shorter
[`S1_PROTO_VS_REV01_AND_S2_RESEARCH_NOTES.md`](REDACTED_LOCAL_REFERENCE)
is a focused comparison of prototype/retail/S2 formats.

The corpus-level map is [`S1_PROTO_MASTER_RESEARCH_INDEX_2026-09-05.md`](REDACTED_LOCAL_REFERENCE).
It explains what makes the prototype difficult to customize, indexes the
disassembly, build, playability, patch, and debug records, and separates
prototype facts from later engine customizations.

## 1. Source identity and provenance

The direct prototype subject is:

```text
ROM:       PROTOTYPE_ROM
SHA-1:     0b38a66d5e2ffa2394fccb41e4871419cd0a077d
Size:      512 KiB
Header:    blank title, 1989.JAN, GM 00000000-00, checksum field 0000
Region:    JU
```

The `1989.JAN` field is a prototype header value, not proof of the actual
internal build date. The prototype is a development branch with unfinished
and diagnostic behavior.

The exact split prototype source at
`[REDACTED_LOCAL_PATH]` assembles to the same 512 KiB
image and SHA-1. A second monolithic IDA-derived research disassembly was also
used as a cross-check. The local work consequently has three roles:

1. direct binary verification of the supplied artifact;
2. prototype-versus-retail behavioral and data-structure analysis;
3. an overlay/integration layer for Scourge experiments.

The retail reference is the community disassembly of Sonic 1 REV01 at
`[REDACTED_LOCAL_PATH]`. It is a
released-game reference, not an original Sega source listing. Sonic 2 source
and assets are treated as imported material requiring conversion, not as a
compatible replacement engine. The Scourge work in this record is therefore
described as prototype-engine customization and integration work, with each
development listed by subsystem and evidence status.

### Engine customizations developed on the prototype

The developments below are custom changes made while preserving as much of the
prototype’s execution model as possible. They are not claims that these
features existed in the original 1989 prototype.

- **Sound:** retained and traced the prototype-native S1-family Z80 driver;
  added song, voice, SFX, queue, and playback experiments while keeping the
  sound ABI separate from graphics and level-format work.
- **Graphics:** integrated the supplied SFACTOR/Scourge player mappings, DPLC
  records, animation tables, raw art, palette data, title art, signs, effects,
  and later Sparkling visual passes.
- **Physics:** customized the prototype Sonic movement seam with staged walk,
  sprint, boost, roll, slope, jump, and airborne-speed behavior. The practical
  high-speed ceiling was `$1FFF`; “uncapped” means uncapped relative to the
  prototype’s normal movement restrictions, not infinite velocity.
- **Actions:** developed Spin Dash, Peel Out, Drop Dash, Jump Dash,
  Insta-Shield, roll-jump, offensive collision, and action-specific animation
  and sound hooks in isolated experimental branches.
- **Level/data integration:** built adapters for S2-derived material,
  including Map128-to-Map256 conversion, Map16/art-bank remapping, compressed
  output, layout emission, collision alignment, and object-stream translation.
- **Menus and development tools:** developed static title presentation,
  level-select routing, emerald/Special Stage state scaffolding, and debug-mode
  entry/default-state experiments while preserving native table and object
  contracts where possible.
- **Runtime safety:** investigated object-slot reuse, stale RAM, VBlank/DMA
  ordering, dynamic VRAM ownership, title-input hooks, and resource overlap.

Each customization remains classified as implemented, partial, experimental, or
unverified according to the evidence actually obtained. A booting child is not
automatically a playable or hardware-accepted child.

## 2. Analysis method

The work proceeded from the exact ROM outward:

- hash-lock the input before every reconstruction or experiment;
- read the 68000 vector table and follow the reset/interrupt paths;
- identify reachable code through branches, jump tables, calls, object tables,
  and pointer tables;
- classify code/data boundaries manually where automatic disassembly crossed
  into tables or compressed data;
- label routines by behavior, then compare them with prototype source and
  retail REV01 counterparts;
- compare instruction flow and side effects for relocated routines rather than
  expecting byte identity;
- assemble prototype overlays at original addresses and verify the result
  against the original hash;
- use bounded emulator and debugger tests only for the behavior they actually
  exercised.

The prototype and retail images differ at 507,680 byte positions. This is not
a meaningful similarity percentage: the count includes relocated code,
reorganized assets, different tables, and prototype-only development material.

Evidence was kept in layers:

```text
static bytes/source  -> build/hash/checksum -> emulator boot
                    -> visible route -> visible gameplay -> hardware
```

Passing one layer does not imply that the later layers pass.

## 3. Recovered prototype ROM map

### Vectors and startup

Important recovered vectors and entry points:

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

The initial code map includes:

```text
$0306  checksum/game-program gate
$03B2  checksum-error path
$036A  RAM clear and game initialization
$038E  main game-mode loop
$039C  game-mode dispatch
$0434  common exception recovery
$0482  exception text/palette renderer
$0F80  Z80 initialization
$100A  VDPSetupGame
$1136  prototype sound-driver/Z80 loader
$1376  AddPLC
$13A8  NewPLC
$13D4  ClearPLC
$13E2  RunPLC
$1514  compressed art/tile expansion
```

### Prototype-specific boot behavior

The reset routine begins at the same address as REV01 but is not the same
routine with a simple offset. Recovered differences include:

- prototype setup pointer loading with `movem.l`;
- a word read/mask of the hardware version at `$A10001`, versus retail’s byte
  read/mask;
- direct writing of `$40000080` for VDP setup where retail uses a table path;
- Z80 startup copy count `$27` instead of retail `$25`;
- prototype PSG access through `$10(a3)` instead of retail `$11(a3)`;
- prototype checksum gate at `$0306`, rather than retail’s corresponding
  branch address.

The two NOPs following the prototype checksum comparison allow the code to
fall through instead of taking the retail checksum-error branch. This is why
the incomplete header can continue into initialization.

The prototype has a red-CRAM checksum-error path and a separate exception text
screen. These are useful developer artifacts and are absent or different in
retail.

## 4. Game modes, level loading, and zone data

The prototype dispatch table at `$039C` contains:

```text
$2484  Sega screen
$254C  title screen
$2BCE  level/demo path
$2BCE  duplicate level/demo alias
$34FC  Special Stage initializer
```

The prototype level path supports six zone indices. Its compact table begins at
`$1220A`, with 16-byte records containing PLC IDs and pointers to level data,
Map16 data, 256×256 chunk data, music, and palette values.

Recovered records include:

| Zone | PLCs | Level data | Map16 data | Layout | Music | Palette |
|---|---|---:|---:|---:|---:|---:|
| GHZ | `$04/$05` | `$0322E0` | `$030000` | `$033688` | `$81` | `$04` |
| LZ | `$06/$07` | `$035EF8` | `$035908` | `$037194` | `$82` | `$05` |
| MZ | `$08/$09` | `$039A14` | `$038F24` | `$03C258` | `$83` | `$06` |
| SLZ | `$0A/$0B` | `$046D20` | `$046000` | `$04A3A8` | `$84` | `$07` |
| SYZ | `$0C/$0D` | `$04D8F8` | `$04CB38` | `$050DD4` | `$85` | `$08` |
| SBZ | `$0E/$0F` | `$053A04` | `$0530F4` | `$05548C` | `$86` | `$09` |

The prototype uses the same broad packed header format as retail, but its
pointers and record set are different. The duplicate mode entry and missing
finished ending record are prototype evidence, not source errors.

The main level pipeline is:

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

The expanded level layout is held at `$A400`; the Map16 buffer is at `$B000`;
the 256×256 chunk buffer is at `$FF0000` in the CPU address notation used by
the source. The prototype’s object-position index is around `$70000`.

## 5. S1 level format and S2 incompatibility

Both retail S1 and the S1 prototype use 256×256 level chunks. S2 uses
128×128 chunks.

| Engine | Chunk size | Map16 blocks | Raw chunk bytes |
|---|---:|---:|---:|
| S1 retail | 256×256 | 16×16 | `$200` |
| S1 prototype | 256×256 | 16×16 | `$200` |
| S2 | 128×128 | 8×8 | `$80` |

The 8×8 Genesis tile and 16×16 Map16/block units are not the problem. The
problem is the chunk grouping, layout stride, and pointer interpretation.

Raw S2 Map128 cannot be passed to the prototype Map256 loader. The conversion
must group every 2×2 set of S2 chunks into one S1 chunk, remap Map16 IDs into
the S1 art/VRAM bank, compress the resulting Map256 data, and emit a new S1
layout. If this is skipped, four S2 chunks can be consumed as one apparent S1
chunk, producing blown-out, warped, or misaligned terrain and collision.

The current Death Egg converter generates `map16.bin`, `map256.kos`, and
`layout.bin` and the bridge decompresses the generated Map256 into the
prototype buffer. Any older direct-Map128 test is not evidence of a correct
S2-to-S1 conversion.

## 6. Collision, scrolling, and object execution

The prototype preserves the recognizable S1 runtime organization:

- `DeformLayers` updates background and foreground scroll state;
- horizontal and vertical scrolling feed the VDP H-scroll path;
- level bounds are loaded per zone;
- object positions are streamed from multiple cursors;
- objects use six-byte placement records: X, Y/flags, ID, and subtype;
- `ExecuteObjects` dispatches through a prototype object table;
- `BuildSprites` turns active objects into the VDP sprite list;
- collision reads the expanded layout, Map16 blocks, flip flags, angle data,
  and height/width arrays.

Recovered collision helpers include:

```text
$1014C  FindNearestTile
$101BE  FindFloor
$10264  FindFloor2
$103A4  FindWall
$1043E  ConvertCollisionArray
$104CE  Sonic_WalkSpeed
```

The collision algorithms share branch/flip structure with retail, but their
arrays and buffers are relocated. A retail collision pointer cannot be copied
into the prototype merely because the routine name matches.

## 7. Prototype Sonic behavior

The prototype Sonic object is entered through its own object dispatcher and
uses four principal modes:

```text
$E96C  normal
$E98E  jump
$E9A8  roll
$E9C6  secondary jump
```

Important routines include `Sonic_Move` at `$E9E0`, left/right movement around
`$EB90/$EBFC`, and jump-direction logic around `$ED3E`.

Prototype initialization uses:

```text
height:       $13
width:        $09
active width: $18
speed max:    $600
acceleration: $0C
deceleration: $40
jump force:   $680
```

The retail routine uses `$80` deceleration. The prototype’s outer control path
also differs from retail: it does not use all of retail’s player-control,
water-slide, and wind-tunnel gates. It still has movement lock timing and the
same general slope/idle/balance architecture.

The prototype jump routine accepts A/B/C, has a `$400` jump-height cap, and
uses a roll threshold around `$80`. Its airborne direction routine doubles the
acceleration value, clamps to the current speed maximum, and exits early when
the roll-jump status bit is set. That original behavior became the exact seam
for Scourge’s high-speed airborne movement patch.

The death path is incomplete: a calculated death dispatch reaches data at
`$F91A`, while the valid hurt/death transition targets are elsewhere. This is
one of the clearest cases where prototype behavior differs from retail and
should not be “fixed” by assuming retail addresses.

## 8. Prototype objects and debug mode

The prototype object pipeline is structurally close to retail, but its object
table is not interchangeable with retail’s.

Notable prototype entries and behaviors include:

```text
IDs $02-$07  executable early/developer objects in the prototype
ID  $08      null/shared null behavior
ID  $09      Special Stage Sonic
ID  $0A-$0C  null/shared null behavior
ID  $0D      signpost family
ID  $0E      title Sonic
ID  $0F      Press Start/TM title object
ID  $10      Sonic animation test
ID  $11      bridge/development object
ID  $16      null
```

Several corresponding retail IDs are null or perform different jobs. The
prototype’s title path writes an object ID into `$D0DA`; its Special Stage
Sonic map and field offsets also differ from retail, including a possible
object-structure offset warning around priority/render fields.

Prototype DebugMode uses a two-state table at `$11E74`, the `v_debuguse` state,
and per-zone debug lists. The prototype lists cover early zone identities
GHZ, LZ, MZ, SLZ, SZ, and CWZ. They are smaller than the retail lists and have
different contents.

Prototype debug C-placement copies the object’s position and ID but does not
copy all render/status/subtype state copied by retail. This explains why a
static debug list can be correct while a placed object renders incorrectly or
has the wrong behavior.

The original prototype debug flag is not simply enabled by default. A Scourge
debug-default build needs to enter the native state at a safe level-entry
point, preserve the native table/ABI, and verify item cycling, placement,
rendering, collision, B exit, and restart.

## 9. Prototype sound system

The prototype uses an S1-family Z80 sound system, but the prototype and retail
loaders are not identical.

The prototype loader at `$1136` stops the Z80 and copies a raw approximately
`$1C5C`-byte driver from around `$756D0` to Z80 RAM at `$A00000`, initializes
the driver area, and releases reset. Retail’s corresponding path uses a later
compressed-driver arrangement.

Therefore “native S1 sound driver” should be qualified as prototype-native or
retail-native. Song IDs, voice tables, command queues, and loader assumptions
must match the selected driver. Sound-driver choice does not change Map128,
Map256, sprite mappings, or sprite scale.

## 10. Scourge graphics and art integration

The Scourge experiments use the supplied SFACTOR art as source material while
retaining the prototype’s player object layout and runtime conventions.

The full player graphics test expanded the ROM to 1 MiB and placed:

```text
$080000  Scourge mappings
$082000  Scourge DPLC table
$083000  animation tables
$084000  raw Scourge art
$001CBC  player palette
```

The source contained 204 Scourge frames. The maximum source DPLC frame used 25
destination tiles; the reachable normal/alternate path was bounded to 24
tiles, or 768 bytes, for the prototype’s dynamic upload path.

The standing-frame experiment imported a 32×40 Genesis-scale frame, shifted
the original SFACTOR bank by 20 tiles, and adjusted DPLC source indices so
other frames would not read the replacement region.

Important discoveries:

- mapping palette bits had to be isolated to the intended palette line;
- the prototype’s DPLC source interpretation cannot automatically consume
  every SFACTOR frame;
- the normal prototype animation path and the SFACTOR alternate path need
  explicit wrappers/tables;
- frame zero sometimes had to be forced to invalidate stale DPLC/cache state;
- every reachable frame still needs visible runtime verification.

## 11. Scourge movement experiments

The staged Scourge movement design retained the prototype movement core while
replacing selected speed loads and adding a phase hook:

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

“Uncapped speed” in the experiment notes means uncapped relative to the
prototype’s normal airborne/roll restrictions. `$1FFF` remains a practical
signed-safe high-speed ceiling; it is not infinite velocity.

The airborne Scourge hook removes the prototype’s `$500` cap and roll-jump
early exit while preserving jump height, steering, and the prototype’s tail
flow. This was safer than replacing the entire player routine.

### Anti-gravity and custom-slope development

This is a later engine customization, not a feature of the original prototype.
The prototype already has a real angle-based slope backend: floor/wall probes,
`obAngle`, slope resistance, roll repel, detachment, and collision arrays.
The custom work kept those measured routines and added a gravity context and
directional adapters. That distinction matters because the retail S1 source
also exposes the same general object-angle, velocity/inertia, collision, and
Map256 organization; the prototype’s addresses and tables are still separate.
([Sonic Retro’s S1 constants](https://raw.githubusercontent.com/sonicretro/s1disasm/AS/_Constants.asm);
[prototype Sonic slope source](REDACTED_LOCAL_REFERENCE)

The first active inverse-gravity slice did the following:

- the early active candidate recorded its state at `$FFFFFE14`, exposing the
  danger of colliding with the prototype’s underwater-air word; the safer
  follow-up reserves `$FFFFFE13` and leaves `$FFFFFE14–$FFFFFE15` untouched;
- wrapped `SpeedToPos` and `ObjectFall` to change vertical integration and
  acceleration;
- temporarily rotated the stored surface angle by 180 degrees while native
  `AnglePos` and slope routines treated a ceiling as the active surface, then
  restored the logical angle used by animation and input;
- used the prototype’s two-point “do not run on walls” probe as an airborne
  ceiling probe;
- adapted jump-height, jump-direction, and jump-launch sign conventions;
- guarded slope resistance, roll repel, and detachment so reverse-gravity
  inertia handling did not run during ordinary jumps;
- preserved the Debug Mode control contract: A toggles the experimental
  gravity state, B remains placement, and C remains jump.

The implementation is preserved in
[`s3k_antigravity_motion.asm`](REDACTED_LOCAL_REFERENCE).
The first active child was the `s3k-antigravity-slope-kernel` build, SHA-1
`2cfb9bbe8e033062a827936390273e4e22b26a0f`, checksum `0xC354`. Its manifest
records inverse vertical motion, gravity-relative slope resistance/repel,
ceiling landing, upward launch, and a scoped resource policy. It is
implementation evidence, not complete gameplay acceptance.

The generalized rewrite changed the model from “normal versus inverted Y” to
a world-space vector. Per-player context fields hold direction (down, right,
up, left), mode (surface, zero-gravity, free-flight), affected/free/profile
flags, a transition-timer field, and a character physics profile. Surface
acceleration is `(0,$38)`, `($38,0)`, `(0,-$38)`, or `(-$38,0)` depending on
direction. Zero-gravity preserves existing velocity without adding
acceleration; free-flight suppresses surface attachment. Monitor contents
`$0A–$0F` request the four directions, zero gravity, and restoration of down
gravity.

The vector rewrite is documented in
[`s3k_gravity_vector_rewrite.md`](REDACTED_LOCAL_REFERENCE)
and implemented by
[`s3k_gravity_rewrite_motion.asm`](REDACTED_LOCAL_REFERENCE)
and [`s3k_gravity_rewrite_handler.asm`](REDACTED_LOCAL_REFERENCE).
Its child SHA-1 is `945ee896a5c608642cea8a5a684729b6919ff18f`, checksum
`0x3F55`. All monitor directions, zero gravity, profiles, wall transitions,
and complete landing behavior still require visible acceptance.

Our “custom slopes” therefore have three meanings:

1. **Native prototype slope physics:** the pre-existing angle/collision
   backend, including slope resistance and roll repel.
2. **Gravity-aware slope physics:** wrappers that present a gravity-relative
   angle to native routines on walls or ceilings, restore the world angle, and
   clear the correct landing/detachment state.
3. **Slope/loop presentation:** a narrow animation correction that makes
   grounded non-flat facing follow nonzero horizontal travel while leaving
   collision, inertia, gravity, and art unchanged.

The presentation-only child changed 60 bytes, output SHA-1
`8514da01acd849db25a36b6d0cff063b7baed661`, and is implemented in
[`s3k_slope_facing_animation.asm`](REDACTED_LOCAL_REFERENCE).
Imported S2 terrain adds another requirement: visible sloped art must be paired
with converted S1 Map256 data and matching angle/collision-index data. A slope
that only looks correct in the chunk is not a working slope.
([Clownacy, 2023](https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/))

The user observed partial anti-gravity, but also sinking, incorrect
floor/ceiling handling, altered jump behavior, slow motion, jerky debug
placement, and crashes in some branches. These features remain experimental;
they are not being presented as accepted original-prototype behavior.

## 12. Scourge action experiments

The ability branch implemented, at various stages:

- grounded Spin Dash charging and release;
- charge direction lock and roll transition;
- Peel Out charge/launch with dedicated timers;
- drop-dash arming and execution;
- jump dash;
- air-only Insta-Shield;
- roll-jump action handling;
- offensive collision state;
- custom action animation and sound hooks.

The Insta-Shield uses the prototype’s invincibility/collision state, adds a
one-use-per-jump latch, and uses temporary visual/player invincibility. It did
not yet prove every badnik, monitor, boss, or projectile interaction.

Known resource risks were discovered during this work:

- dynamic effect art around VRAM `$5C0` overlaps prototype explosion art;
- title-card and effect object slots are reused by the prototype;
- slot 7 is associated with vanish-Sonic state;
- stale player/effect RAM can carry state into a new action;
- queued level DMA can still be active when a custom effect requests art;
- render-only objects with ID 0 can be rejected by prototype `BuildSprites`.

These are runtime ownership problems, not merely art-format problems.

## 13. Title, menu, zone, and Special Stage experiments

### Static title

The original animated Sonic/logo title path was incompatible with the Scourge
art bank, so the experiments replaced it with static custom title data. The
title path was iterated through direct-input, VInt-input, and mainline-input
versions. Held and pressed button bytes, timeout fallback, and level-select
entry were all tried, but complete title-to-gameplay acceptance remained open.

### Level select

The level-select experiments added two-column selection, Green Hill as the
first entry, Sparkling as a default test route, and prototype-disabled
SBZ/CWZ3 Act 3 entries. The `F` entry had to alias existing data because the
prototype has no valid Zone 6 header/object/collision set.

### Special Stage and emerald state

The menu scaffold added an emerald count, eight persistent per-stage bits, and
a selected Special Stage index. The prototype has only one physical Special
Stage layout in this work, so all eight menu choices initially shared the same
layout. Prototype Special Stage cells also have semantics that cannot simply
be treated as retail cells; `$13` cells are associated with emerald behavior.

### Spark Zone/S-Park completion behavior

The Scourge project context identifies the base as S-Park/Spark Zone Beta, a
prototype variant with different object/debug structures and known incomplete
level data. In particular, a visible goal sign does not necessarily provide a
retail-style results transition because the layout may not contain the required
completion trigger. This is a layout/content issue distinct from the player
or sound code.

## 14. Experiment timeline and exact artifacts

The full historical timeline is in
[`[REDACTED_LOCAL_PATH]`](REDACTED_LOCAL_REFERENCE).

### SG-00: prototype overlay foundation

Established the ordered overlay build, exact source/ROM verification, address
map, and incremental reconstruction workflow. The clean overlay reproduced
the prototype SHA-1.

### SG-01: first Sparkling sprite test

Artifact: `sonic1prototype_scourge_sparkling_test.bin`  
SHA-1: `c8d8c7bd3f7c796e7561febbddbf1254a5d4c01a`

Replaced initial player mappings, DPLC records, 16 source art tiles, palette,
and default test zone while retaining prototype physics, collision, animation,
and level assets.

### SG-02: standing-frame import

Artifact: `sonic1prototype_scourge_reference_standing_test.bin`  
SHA-1: `eaa2e95dea44ef3e526303dfd6b3dba625cd64dd`

Imported the native 32×40 standing frame and shifted the SFACTOR bank to avoid
overlap with the original test data.

### SG-03/04: full graphics and staged movement

Integrated the complete SFACTOR mappings/DPLC/animation/art package and added
walk, sprint, boost, roll, downhill, and overdrive experiments. These retained
the prototype movement core and added targeted hooks rather than replacing the
whole player object.

### SG-05: no-abilities/full-movement checkpoint

Artifact: `sonic1prototype_scourge_no_abilities_full_movement_checkpoint_20260817.bin`  
SHA-1: `9dec793f9030e20944c1fd4b657f94690d4833c7`  
SHA-256: `69696f7401150851ffe6ff8a40d051af530c63f37486bba41ce192fde04c3cbb`

Corrected palette placement, retained the full art/movement integration, and
disabled custom action hooks for a safer recovery build. Sparkling startup was
seen in BlastEm; full gameplay was not established.

### SG-06: abilities branch

Artifact: `sonic1prototype_scourge_with_abilities_20260818.bin`  
SHA-1: `365df044e1e1b405830464c6f65ea68a37342063`

Added grounded/air action logic, Spin Dash, Peel Out, jump/drop-dash, and
Insta-Shield behavior. The corrupted intermediate from this period is retained
for lineage only and is not a baseline.

### SG-07: static title

Artifact: `scourge_title_v1_black.bin`  
SHA-1: `5f4ee3db1483f25c89c139704643f2f9f19b241e`

Replaced incompatible animated title art with a static Scourge title path.

### SG-08/09: roll, Spin Dash, and Insta-Shield

The roll/charge loader moved to the relocated SFACTOR bank. A later live
restart froze on a read at `CA0F08`, so the successful build was not treated as
complete gameplay proof.

Recorded checkpoint: `scourge_moveset_instashield_checkpoint_20260818.bin`  
SHA-1: `be14677ba2e35900da7f835a593f676daafd66c4`  
SHA-256: `b82f250f2c438082371f890408e77d20415ef8348fb0a450f5e24fa7f7c15a20`

Spin Dash charging, direction lock, release/roll, animation, SFX, and mostly
working dust were retained. Insta-Shield was air-only and temporary. Dust
polish, wider collision coverage, and VRAM allocation remained open.

### SG-10: Peel Out series

Artifacts `peelout_v1` through `peelout_v4` implemented charge/launch states,
timers, direction lock, and the SFACTOR figure-eight/special animation path.
They were experimental and no promoted fully tested checkpoint was retained.

### SG-11: sign and title-art iterations

The `peelout_v5` through `v13` sequence changed Sparkling colors, sign tiles,
and the SEGA wordmark. The current source writes eight contiguous sign tiles
after level-art loading. Synchronous writes were used to avoid racing the
prototype’s active level DMA state.

### SG-12 through SG-14: level select, emerald menu, and input

The `v14` through `v25` series added all-zone selection, SBZ/CWZ3 Act 3 test
routes, an eight-stage emerald scaffold, and repeated title-input fixes. These
routes were source/build results but remained incompletely verified end to end.

### SG-15: Sparkling visual passes

The `v26` through `v31` series recolored materials, fences, animated strips,
stars, and the industrial/moonlit presentation.

Latest historical experiment: `scourge_moveset_peelout_v31_sparkling-moonlit-cyan-blue.bin`  
SHA-1: `038b83f9fab5bb1fc0ba48c83d4ec1d98b204593`  
SHA-256: `22a67483d00ecaad199183a63a3020aef7983e1656b12e25255bcc5c602378be`

This is experimental, not the approved checkpoint.

## 15. What the experiments taught us

The main findings from playing the builds were:

- source-level similarity does not imply address compatibility;
- object IDs, field offsets, and table conventions must be checked per branch;
- a valid player sprite requires coordinated mapping, DPLC, art, palette, and
  animation changes;
- a build can boot while input, title transitions, collision, or animation are
  still broken;
- a debug list can exist statically while the visible route never reaches
  DebugMode;
- S2 terrain data requires Map128-to-Map256 conversion;
- S2 object streams require ID/handler translation, not copied coordinates;
- native S1 sound keeps the audio ABI separate from graphics/layout ABI;
- VDP DMA, VBlank, VRAM slots, object slots, and stale RAM are part of feature
  correctness;
- prototype-only missing results/death/debug behavior must not be silently
  replaced with retail assumptions;
- user-supplied Scourge/SFACTOR art remains source-provenance-sensitive and
  should not be treated as automatically interchangeable with retail assets.

## 16. Current status and open investigations

Current historical status:

| Area | Status |
|---|---|
| Prototype address map and semantic cross-reference | Mapped/verified against exact source |
| Prototype overlay identity | Exact hash reproduced |
| Scourge mappings/DPLC/raw art | Implemented; reachable-frame coverage incomplete |
| Palette/player rendering | Implemented in checkpoints; all poses need live confirmation |
| Staged movement | Implemented/partial; complete visible movement acceptance open |
| Spin Dash | Checkpointed/partial |
| Peel Out | Experimental/unverified |
| Jump Dash/Drop Dash | Experimental/unverified |
| Insta-Shield | Checkpointed/partial; collision and VRAM issues open |
| Static title and input | Iterated; complete route unverified |
| Level select and Act 3 routes | Implemented experimentally; destinations unverified |
| Emerald/Special Stage menu | Scaffold/partial; unique layouts open |
| Debug-default mode | No complete accepted prototype artifact recorded |
| VDP/VRAM safety | Open because of `CA0F08` freeze and `$5C0` overlap |

Priority follow-up tests are:

1. exact title-to-level-to-movement run on one named ROM;
2. every reachable Scourge animation/DPLC frame;
3. high-speed ground, jump, roll, slope, and boundary behavior;
4. Spin Dash/Peel Out/Drop Dash/Insta-Shield collision matrix;
5. safe dynamic-art allocation and DMA ordering;
6. native DebugMode entry, placement, render, collision, exit, and restart;
7. S2 Map128 conversion visual/collision comparison against the source level;
8. native S1 sound-driver playback with track, voice, SFX, and Z80-state traces;
9. exact hardware test after emulator behavior is accepted.

## 17. Research handoff rule

The reliable order for future work is:

```text
exact prototype ROM/hash
  -> prototype code/address/ABI
  -> Scourge overlay and custom RAM/resource allocation
  -> isolated retail S1 behavior/assets
  -> explicitly converted S2 maps, objects, and audio
```

Every new ROM should be a new child artifact with its exact parent SHA-1,
changed scope, output SHA-1, checksum, and evidence status. Existing
checkpoints and other researchers’ artifacts must remain untouched.

## 18. Public-source cross-reference and APA citations

This section separates four kinds of evidence. **Public** means the behavior
was already reported by a public prototype reference. **Binary** means we
confirmed it by reading the supplied prototype bytes and following vectors,
branches, tables, calls, and RAM destinations. **Experiment** means it was
observed while building or playing a named Scourge child. **Inference** means
the result follows from the first three, but still needs a dedicated visible or
hardware acceptance test.

The important correction for future researchers is that “our disassembly” does
not mean that every line was recreated from zero without reference. The public
prototype split source was used as a comparison and source base, and it was
verified against the supplied 512 KiB ROM. Our contribution was the exact-ROM
validation, address/semantic cross-reference, targeted control-flow analysis,
and the Scourge compatibility experiments. Where a label agrees with the
public source, it is marked as confirmation rather than a new discovery.

### Additional public prototype detail

The public record is more specific than “unfinished levels.” It reports that
the title uses a standard SEGA screen without the SEGA scream or “Sonic Team
Presents,” retains a `PRESS START BUTTON` prompt, opens level select with
`A+START`, preserves the names Sparkling Zone and Clock Work Zone, and returns
to the SEGA screen after the accessible Star Light Act 1. The prototype route
is GHZ Acts 1–3, MZ Acts 1–3, Sparkling Act 1, and Star Light Act 1.
([Hidden Palace](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

The public gameplay list includes `RING` instead of `RINGS`, no red HUD flash,
50-ring extra lives, no second life at 200 rings, no continues, no checkpoints,
no time-over, music continuing during pause, no normal in-level Special Stage,
and no end-level bonus scoring. The prototype also has different camera
vertical behavior, missing score multiplication, a debug/jump input quirk,
and zones where falling can warp Sonic upward or fail to kill him. These are
original prototype observations, not later engine customizations.
([Hidden Palace](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

The zone-specific record is equally important: GHZ’s rolling ball is
functional but collision-incomplete; Labyrinth lacks water, bubbles, placed
objects, badniks, and a boss; Marble has UFOs, Spikes in place of Caterkiller,
debug-only Splats, and an earlier crushing-platform gimmick; Star Light has
different art, slope/camera issues, sparse objects, and no badnik coverage;
Sparkling has its neon nighttime presentation and incomplete object population;
and Clock Work has the “CLOCK ORK ZONE” title-card typo, incomplete/reused
backgrounds, missing objects, unfinished conveyors, and no completable act.
([Hidden Palace](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

The Special Stage is also a separate prototype system: one known layout, no
unique fade or completion screen, no Debug Mode, goal spheres that do not end
the stage normally, A/B rotation control rather than jump, and placeholder
emerald-related content. Audio differences include the higher-quality snare,
the 1-Up glitch, invalid track `$92`, different credits instrumentation, a
different ending, and absent drowning/emerald/SEGA-chant material.
([Hidden Palace](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29))

Preview screenshots are a separate historical layer. Some magazines showed
Debug Mode enabled, and pre-release material showed the act-end jump, the GHZ
rolling ball, Marble UFOs, and possible early Special-Stage ideas. Such
material cannot be used as proof that every preview feature is active in the
supplied dump.
([Hidden Palace news article](https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype);
[GamesRadar+](https://www.gamesradar.com/sonic-the-hedgehog-the-incredible-secrets-left-on-the-cutting-room-floor/))

### Cross-reference matrix

| Subject | Public record | What our binary work added or corrected | How we found it | Evidence label |
|---|---|---|---|---|
| Prototype identity | The public release is a 512 KiB January 1989 prototype. The public catalog describes the blank header, early title/level-select behavior, Sparkling and Clock Work, missing ending material, and numerous unfinished zones and objects. See [Hidden Palace’s prototype record](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29) and the linked [TCRF prototype catalog](https://tcrf.net/Proto%3ASonic_the_Hedgehog_%28Genesis%29). | The supplied `[REDACTED_LOCAL_PATH]` was measured as 512 KiB with SHA-1 `0b38a66d5e2ffa2394fccb41e4871419cd0a077d`, date `1989.JAN`, blank title, product `GM 00000000-00`, checksum `0000`, and region `JU`. The split source was only treated as matching after producing the same ROM hash. | Header parser, SHA-1, vector-table inspection, and byte-for-byte build verification. | Public + Binary |
| Boot/checksum behavior | Public pages describe the prototype as an early development build, but do not explain why its zero header checksum can still boot. | We located the prototype checksum gate at `$0306` and the checksum-error display at `$03B2`. After the calculated comparison at `$0338`, two NOPs replace the retail failure branch, so execution falls through into initialization. | Compared the 68000 instructions around the checksum comparison with REV01 and traced the fall-through path. | Binary |
| Mode layout | Public documentation identifies a title, level/demo behavior, Special Stage, and title shortcuts. | We recovered the prototype mode table at `$039C`: Sega `$2484`, title `$254C`, the duplicated level/demo target `$2BCE`, and Special Stage `$34FC`. This explains why the prototype’s two level entries are aliases rather than two independent game modes. | Vector and jump-table tracing, then semantic matching from VDP setup, asset loads, and mode writes. | Binary; public behavior confirmed |
| Zones and names | Public documentation reports Sparkling and Clock Work, incomplete Act 3 content, and unusual zone behavior. [Hidden Palace](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29) is the accessible detailed catalog used for that comparison. | The prototype’s six-zone table at `$1220A` contains GHZ, LZ, MZ, SLZ, SYZ, and SBZ records. The music bytes are `$81–$86`; the zone table also points to separate art, 16x16 block data, and 256x256 layout data. The public zone names describe the visible result; the binary table proves the loader contract behind it. | Followed `$480A` (`LevelDataLoad`) and `$48BA` (`LevelLayoutLoad`) into the 16-byte records, then decoded each pointer and metadata byte. | Public + Binary |
| Gameplay differences | Public references list 50 rings for an extra life, no time-over, no checkpoints, no normal Special Stage access, continuing music during pause, missing end bonuses, and other prototype rules. | We did not replace those rules with retail assumptions. Our notes treat them as prototype behavior unless direct code tracing or a controlled build says otherwise. The exact low-level hooks and missing transitions are recorded separately from the public symptom list. | Cross-read public behavior reports, then checked the relevant prototype state flags, mode dispatch, object handlers, and transition branches. | Public + Binary interpretation |
| Object system | Public catalogs mention dev objects, broken or unused badniks, unusual title objects, and incomplete object behavior. | We recovered the six-byte object record shape and found prototype-specific object IDs and handlers. In particular, early IDs `$02–$07` are executable development objects in the prototype where the corresponding retail entries are null or different; `$09` is Special Stage Sonic; `$10` is an animation test; `$11` is a bridge/development object. | Traced the object-position index around `$70000`, `$89EE` (`ObjPosLoad`), `$8B22` creation, `$8536` (`ExecuteObjects`), and `$87A6` (`BuildSprites`); then compared handler tables and live object effects. | Binary |
| Debug mode | Public material reports a debug list and debug-like behavior, while magazine previews sometimes showed debug mode enabled. [Hidden Palace’s release history](https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype) records that preview builds were shown with debug mode on in some coverage. | The prototype itself has a smaller `DebugMode` table at `$11E74` and a `v_debuguse` state, but our source and tests do not prove that debug is on by default. A static list is not the same as a reachable, working debug route. | Disassembled the debug entry/table, traced its initialization and object-placement path, and separated static presence from interactive route evidence. | Public + Binary; “default-on” remains unproven |
| Player physics | Public pages describe unfinished prototype gameplay, but do not provide the complete movement constants or the exact differences from REV01. | We recovered prototype initialization values: height `$13`, width `$09`, active width `$18`, maximum speed `$600`, acceleration `$0C`, and deceleration `$40` versus retail’s `$80`. The prototype also lacks several retail outer-control gates, including the full player-control lock, water-slide, and wind-tunnel branches. | Compared player initialization and movement routines instruction-by-instruction, following status bits, speed clamps, and branch conditions. | Binary |
| Scourge “speed uncapped” build | No public source documents our Scourge modification. | We added a staged speed model: ordinary cap `$500`, sprint cap `$C00`, and boost cap `$1FFF`; boost uses a 24-frame hold, with acceleration/braking tuned separately. Roll uses the high cap and slope force `$80`. This is a Scourge experiment, not a claim about the original prototype. | Isolated movement hooks in `scourge_moveset_patch.asm`, assembled children, then played/inspected the resulting behavior. Full high-speed collision acceptance remains open. | Experiment; partial |
| Scourge abilities | No public prototype reference documents Insta-Shield, Peel Out, Drop Dash, or Jump Dash in our branch. | Spin Dash, Peel Out, Drop Dash, Jump Dash, and Insta-Shield were added in separate experimental stages. Their graphics, animation, collision, and resource interactions exposed failures that a boot test could not reveal. | One-feature child builds, exact hashes, runtime traces, visible tests, and failure preservation. The SG09 Insta-Shield checkpoint also showed the `$5C0` VRAM collision with prototype explosion data. | Experiment; partial |
| Player graphics/DPLC | Public source repositories expose the ordinary S1 art, mapping, DPLC, and animation organization, but not our SFACTOR asset import. [The public prototype split](https://github.com/Totally-Not-Filter/s1-proto-disasm) and [Sonic Retro’s S1 source](https://github.com/sonicretro/s1disasm) are useful structural references. | We found that importing the SFACTOR player required coordinated mapping, DPLC, raw art, palette, and animation work. The prototype’s sprite admission rules also reject ID 0 render-only objects, while effects need special handling. | Followed the prototype `BuildSprites` path, compared frame tile counts, traced DPLC source-nibble interpretation, and tested reachable frames in Scourge children. | Binary + Experiment |
| S1 versus S2 map size | Public technical work states that Sonic 1 chunks are 256x256 pixels and Sonic 2 chunks are 128x128, while the 8x8 tile itself remains the same size. [Clownacy’s S1-to-S2 porting notes](https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/) explain the format change and compatibility shim. Sonic Retro’s source also exposes `chunk_size = $200` and separate S1 `map16`/`map256` data. | We confirmed that S1/prototype terrain uses 16x16 Map16 blocks and 256x256 Map256 chunks, while S2 source data uses 8x8 Map16 blocks and 128x128 Map128 chunks. Therefore S2 Map128 was not “backported” directly: it had to be combined 2x2 into an S1 Map256, with Map16 IDs, art banks, compression, layout, and collision kept consistent. | Read the prototype decompression/layout loaders, measured the raw chunk sizes, compared S1/S2 source definitions, and validated the conversion path in `build_death_egg_assets.py`. | Public + Binary + Experiment |
| “Why S2 looks blown out” | Public S1/S2 porting documentation warns that level data formats and VRAM/resource assumptions differ, partly because S2 must accommodate Sonic and Tails. [Clownacy](https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/) documents the 256-to-128 chunk change and other engine differences. | “Blown out” is the expected symptom of feeding 128x128 S2 chunks to a 256x256 S1 consumer or using the wrong block scale. The fix is a format adapter, not a global visual scale change. | Compared chunk byte counts and tile/block coordinates, then inspected the S1 loader’s fixed `$200` chunk reads and the generated S1 buffers. | Inference strongly supported by Binary + Experiment |
| Sound driver | Public prototype documentation reports audible differences, including a higher-quality snare, a bad track `$92` pointer/crash, missing drowning/emerald/SEGA-chant material, and different credit/ending audio. [Hidden Palace](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29) provides the public symptom list; [Sonic Retro’s S1 source](https://github.com/sonicretro/s1disasm) provides the retail source organization. | We traced the prototype loader at `$1136`: it copies an approximately `$1C5C`-byte raw driver from around `$756D0` directly to Z80 RAM `$A00000`, whereas REV01 uses a later compressed-driver path around `$134A`. Thus “native S1 sound driver” must be qualified as prototype-native or retail-native; it is not interchangeable merely because both are called S1. | Followed the Z80 reset, copy count, source address, destination, and release/init calls; compared the corresponding retail loader. | Public + Binary |
| Native sound versus graphics | Public sources treat sound and level data as separate subsystems, and the public S1 source keeps sound in its own source/data area. | Our experiments show that keeping the native prototype sound driver does not determine whether graphics are 128x128 or 256x256. Map format, art decompression, VRAM allocation, and sound-driver ABI are separate contracts. | Cross-subsystem call tracing and isolated Scourge resource/audio tests. | Binary + Experiment |
| What Scourge changed | Public documentation describes the original prototype; it cannot validate our custom Scourge behavior. | Scourge uses the prototype-S1 execution model and ABI first, then adds SFACTOR/S2 material through adapters. The experiments revealed stale RAM/effect slots, DMA timing hazards, title-input hook hazards, incomplete route transitions, and the need to regenerate runtime hook targets after code movement. | Named child-ROM lineage, source/ROM parity checks, GDB control-flow traces, headless integrity checks, and visible/hardware acceptance boundaries. | Experiment; some conclusions are inference |

### Plain-language conclusion for fellow researchers

The public record tells us **what people could see** in the prototype: it is an
unfinished early Sonic 1 with Sparkling and Clock Work, odd menus, incomplete
zones, missing retail systems, and broken or unused objects. Our disassembly
tells us **where those behaviors live**: the short mode table, six-zone loader,
prototype checksum fall-through, early object tables, early player routines,
and raw Z80 driver loader. The Scourge experiments tell us **what happens when
we try to reuse those systems**: matching names or matching-looking code is not
enough; every pointer, object ID, sprite resource, VRAM slot, DMA timing rule,
collision table, and input hook must match the prototype ABI.

The strongest differences from the public summaries are therefore not claims
that the public catalog was wrong. They are lower-level confirmations and new
engineering observations: the exact addresses and table fields, the reason the
zero-checksum prototype boots, the exact prototype-versus-REV01 movement
differences, the raw-driver loading path, and the practical failure modes found
by the Scourge children. “Debug mode on by default,” fully uncapped speed,
working abilities, and accepted Act 3/level-select routes are **not** facts
about the original prototype; they are custom-build goals whose acceptance must
be demonstrated on a named ROM.

### Recommended citation of the private research record

The local notes are unpublished project records, not official Sega documents.
For a paper or forum post, cite them as unpublished research material and give
the exact artifact/hash in the text. Replace “Project Research Notes” with the
researcher or team name if desired:

> (Project Research Notes, 2026a, pp. 1–17; Project Research Notes, 2026b)

The two principal local records are [the full Scourge/prototype research
notes](REDACTED_LOCAL_REFERENCE) and [the focused prototype
disassembly notes](REDACTED_LOCAL_REFERENCE). The source-level compatibility
cross-reference is [CROSS_REFERENCE.md](REDACTED_LOCAL_REFERENCE).

### References

Clownacy. (2023, September 9). *Porting Sonic 1’s levels to Sonic 2*.
Clownacy’s Corner. https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/

GamesRadar+. (2011). *Sonic the Hedgehog: The incredible secrets left on the
cutting room floor*. https://www.gamesradar.com/sonic-the-hedgehog-the-incredible-secrets-left-on-the-cutting-room-floor/

Hidden Palace. (2021, January 1). *Sonic the Hedgehog (Prototype)*. Hidden
Palace. https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29

Hidden Palace. (n.d.). *Dreams come true: Sonic 1 (MD) prototype*. Hidden
Palace. Retrieved September 5, 2026, from
https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype

Mega-Drive-Developers-Collective. (n.d.). *Sonic-1-Prototype: Research
disassembly of the Sonic 1 prototype*. GitHub.
https://github.com/Mega-Drive-Developers-Collective/Sonic-1-Prototype

Project Research Notes. (2026a). *Sonic 1 prototype disassembly notes*
[Unpublished research notes]. Sonic development workspace.

Project Research Notes. (2026b). *S1 prototype and Scourge complete research
notes* [Unpublished research and development record]. Sonic development
workspace.

Sonic Retro. (n.d.). *Sonic 1 disassembly*. GitHub.
https://github.com/sonicretro/s1disasm

Sonic Retro. (n.d.). *_Constants.asm* [Source code]. GitHub.
https://raw.githubusercontent.com/sonicretro/s1disasm/AS/_Constants.asm

The Cutting Room Floor. (n.d.). *Proto: Sonic the Hedgehog (Genesis)*. The
Cutting Room Floor. Retrieved September 5, 2026, from
https://tcrf.net/Proto%3ASonic_the_Hedgehog_%28Genesis%29

Totally-Not-Filter. (n.d.). *s1-proto-disasm: A split multi-assembler
disassembly of the Sonic 1 prototype*. GitHub.
https://github.com/Totally-Not-Filter/s1-proto-disasm
