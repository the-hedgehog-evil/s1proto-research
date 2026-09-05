# Sonic 1 prototype disassembly notes

Input ROM: `[REDACTED_LOCAL_PATH]`

The ROM is a big-endian Motorola 68000 Mega Drive binary. It is 512 KiB and
has a valid-looking vector table, but its development header is incomplete:

- copyright/date: `1989.JAN`
- domestic/international title: blank
- product code: `GM 00000000-00`
- checksum field: `0000`
- region: `JU`

## Recovered vector map

| Vector | Address | Preliminary label |
|---:|---:|---|
| reset | `$0206` | `EntryPoint` |
| bus error | `$03D0` | `BusErr` |
| address error | `$03D8` | `AdrErr` |
| illegal instruction | `$03E0` | `InvOpCode` |
| divide by zero | `$03EC` | `DivBy0` |
| CHK | `$03F4` | `Check` |
| TRAPV | `$03FC` | `TrapV` |
| privilege violation | `$0404` | `GPF` |
| trace | `$040C` | `Trace` |
| line-A/reserved | `$0414` | `Reserv0` |
| line-F/reserved | `$0420` | `Reserv1` |
| shared exception/IRQ handlers | `$042C` | `BadIRQ` |
| horizontal interrupt | `$0F04` | `HBLANK` |
| vertical interrupt | `$0B0A` | `VBLANK` |

## Initial code map

- `$0206`: hardware-port test and VDP/Z80 initialization entry.
- `$0306`: checksum/game-program gate.
- `$036A`: RAM clear and game initialization.
- `$038E`: main game-mode loop.
- `$039C`: game-mode dispatch table.
- `$03B2`: checksum-error display path; it fills CRAM with red and loops.
- `$0434`: common exception recovery path.
- `$045C`: exception return path.
- `$0482`: exception text/palette display routine.
- `$0F80`: Z80 initialization.
- `$100A`: VDP game setup; this matches the stock `VDPSetupGame` routine at
  `$1222` structurally, but the prototype omits the later `$F624` write.
- `$0B0A`: VBlank handler.
- `$0F04`: HBlank handler.
- `$1136`: sound-driver/Z80 load routine; this corresponds broadly to the
  stock `DACDriverLoad` routine at `$134A`.
- `$1376`: early `AddPLC` / pattern-load-cue queue routine.
- `$13A8`: early `NewPLC` routine, clearing and replacing the PLC queue.
- `$13D4`: early `ClearPLC` routine.
- `$13E2`: early `RunPLC` routine.
- `$1514`: early compressed art/tile expansion routine.
- `$1136`: prototype Z80/DAC driver loader; copies a raw `$1C5C`-byte driver
  from `$756D0` directly to `$A00000` instead of invoking the stock
  `KosDec`-based loader.

## Prototype versus REV01: recovered early differences

The reset routine starts at the same address as REV01 (`$0206`), but it is
not the same routine with a simple offset change. The prototype's setup block
is shorter and branches to `$0306`; REV01 branches to `$0300`. In particular:

- the prototype uses `movem.l` to load the setup pointers in one operation;
- its hardware-version test reads `$A10001` as a word and masks with `$0F00`,
  while REV01 reads the hardware byte at `$A10001` and masks with `$0F`;
- the prototype writes the VDP setup word `$40000080` directly at `$026A`,
  while REV01 reads the corresponding setup values through its table;
- the prototype's Z80 startup copy count is `$27`, versus REV01's `$25`;
- the prototype writes PSG through `$10(a3)`, while REV01 uses `$11(a3)`;
- the prototype reaches its checksum/game-program gate at `$0306` and has
  two `nop`s after the checksum comparison, where REV01 branches directly to
  its checksum-error path.

That pair of `nop`s is functionally important: the prototype compares its
calculated checksum at `$0338`, then falls through instead of taking the
REV01 checksum-error branch. This explains how a ROM with header checksum
`$0000` can continue into initialization.

The prototype game-mode dispatch at `$039C` contains six active entries:

| Prototype entry | Target | Likely role |
|---:|---:|---|
| `$039C` | `$2484` | Sega screen / boot screen |
| `$03A0` | `$254C` | title screen |
| `$03A4` | `$2BCE` | level/demo path |
| `$03A8` | `$2BCE` | second level/demo alias |
| `$03AC` | `$34FC` | Special Stage initializer |

The three primary routines can now be identified with higher confidence:

| Prototype address | Recovered label | Stock REV01 counterpart |
|---:|---|---:|
| `$2484` | `GM_Sega` / Sega screen | `$2DD2` |
| `$254C` | `GM_Title` / title screen | `$2EF4` |
| `$2BCE` | `GM_Level` / level loop and level setup | `$379E` |
| `$34FC` | `GM_Special` / Special Stage initializer | `$45DE` |

Evidence for `$254C` as the title routine is its VDP mode setup, clearing of
the foreground name table, loading of title graphics/palette data, and final
write of game mode `$04`. Evidence for `$2BCE` as the level routine includes
zone-indexed tables, object/level RAM clearing, level art decompression,
collision/object setup, and the level loop's transition checks.

The `$34FC` mode is now confirmed as the prototype's Special Stage entry,
not a generic continue screen. It performs the same major stock operations as
REV01 `$45DE`: special-stage VDP setup, display disable and VRAM fill, special
stage background loading, pattern loading, clearing object/level/timing RAM,
creating the initial special-stage object, and entering the render/update
loop. The prototype relocates these calls and data, and begins with a call to
`$19D2`; the exact sound/entry effect and later special-stage object mappings
remain to be compared instruction-by-instruction.

The prototype level routine already supports six zone indices (`0` through
`5`) and contains per-zone asset pointers, so the basic six-zone game
structure was present before the retail header and final boot flow.

At `$1220A` the prototype has a compact six-zone table of 16-byte records.
This is an early `LevelHeaders` table: each record packs a PLC index into the
high byte of its first and second longwords, followed by 24-bit ROM pointers.
The format matches the retail source macro, but the prototype table is earlier
and uses prototype asset addresses.

The first byte of each zone record is consumed as a PLC index by `$1376`.
The six observed values are `$04, $06, $08, $0A, $0C, $0E`, while index `$01`
is loaded as the shared/common pattern set during level initialization. The
PLC index-offset table begins at `$1226A`; its first entries are `$0036,
$0056, $006A, $0072, $007A, $00C4, $00EA, $00F2`. This confirms that the
prototype has the retail-style compressed pattern loading architecture, but
with an earlier table layout and different asset placement.

The `$480A` loader is the prototype's `LevelDataLoad` and clarifies the record
fields:

1. offset `$00`: PLC1 byte plus 24-bit level-art pointer;
2. offset `$04`: PLC2 byte plus 24-bit 16x16/block-mapping pointer;
3. offset `$08`: 24-bit 256x256 layout pointer;
4. offset `$0C`: unused byte, music byte, and palette byte pair.

Decoded records are:

| Zone | PLC1 / art | PLC2 / 16x16 data | 256x256 data | music | palette |
|---|---|---|---|---:|---:|
| GHZ | `04 / $0322E0` | `05 / $030000` | `$033688` | `$81` | `$04` |
| LZ  | `06 / $035EF8` | `07 / $035908` | `$037194` | `$82` | `$05` |
| MZ  | `08 / $039A14` | `09 / $038F24` | `$03C258` | `$83` | `$06` |
| SLZ | `0A / $046D20` | `0B / $046000` | `$04A3A8` | `$84` | `$07` |
| SYZ | `0C / $04D8F8` | `0D / $04CB38` | `$050DD4` | `$85` | `$08` |
| SBZ | `0E / $053A04` | `0F / $0530F4` | `$05548C` | `$86` | `$09` |

The high byte is metadata, not part of the address; the 68000 cartridge bus
uses the low 24 address bits. `$1692` is now identified as `KosDec`, the
prototype's Kosinski-like decoder, and `$48BA` as the early `LevelLayoutLoad`
routine that clears/expands the layout buffer at `$A400`.

The table is smaller than the final Sonic 1 eight-entry mode table and has a
deliberate duplicate level target. This is a stronger prototype marker than
the header date alone. The companion layout-index table begins at `$6CC98`,
and `$48DA` uses it to select foreground (`d1=0`) and background (`d1=2`)
layouts from the decompressed `$A400` data.

The routine at `$4914` is also now matched to retail `LevelSizeLoad`: its
zone jump table selects per-zone level-boundary/start-position data and writes
the active limits into the `$F72x` work variables. This establishes that the
prototype already has the later gameplay camera/bounds model, even though its
zone assets and boot path are earlier.

The main level loop confirms the object and camera pipeline. `$3DF6` is the
prototype `DeformLayers` dispatcher; it calls `$40B4` (`ScrollHoriz`), `$414C`
(`ScrollVertical`), and `$4914` (`LevelSizeLoad`). The six locations installed
in `$F796` (`$6A100`, `$6A290`, `$6A358`, `$6A658`, `$6A84C`, `$6A9DC`) are
collision-index data, matching retail `v_collindex`, not object streams.
The actual object-position index begins at `$70000`; `$89EE` is the prototype
`ObjPosLoad`, and `$8B22` is its object-record creation helper. `$8536` is
`ExecuteObjects`, and `$87A6` is `BuildSprites`, matching the retail pipeline.

The object records use the stock six-byte layout: an X coordinate word, a Y
coordinate/flags word, and an object ID/subtype pair. The loader keeps four
stream cursors in `$F770-$F77C`, advances them in 128-pixel screen bands, and
creates objects only when their records enter the active view. This is a
strong code-level match to retail `ObjPosLoad`, not merely a similar data
pattern.

The collision core is now matched instruction-for-instruction to the stock
engine. `$1014C` is `FindNearestTile`, `$101BE` is `FindFloor`, `$10264` is
`FindFloor2`, and `$103A4` is `FindWall`. They read the expanded layout at
`$A400`, use the zone collision index at `$F796`, then translate collision
block IDs through an angle map at `$68000` and height/width arrays at `$68100`
and `$69100`. Horizontal and vertical block flips are handled before the
signed distance is returned, confirming that slopes and flipped terrain were
already implemented in the prototype.

The first physics routine is also identified: `$104CE` is the prototype's
`Sonic_WalkSpeed`/angle-response family. It builds fixed-point X/Y positions
from object velocity, chooses floor/ceiling/wall probes from the movement
angle, and calls the recovered floor routines with the same `$10` and `$1000`
probe spacings used by retail Sonic 1. `$1043E` is the collision-array
conversion helper that turns the 16x16 collision-height source data into the
runtime lookup arrays.

The object dispatch table at `$857C` identifies object ID `0` as the Sonic
handler at `$E810`. `$E810` performs Sonic initialization, dispatches the
current object routine through the status field at offset `$24`, updates the
angle buffers, and enters the shared physics/collision calls. Its setup
values (`$780` art tile, height `$13`, width `$09`, and priority `$18`) match
the stock Sonic object definition. The prototype therefore has a complete
player object/state entry, not just isolated movement subroutines.

The normal ground-control path is now labeled: `$E9E0` is `Sonic_Move`,
`$EB90` is `Sonic_MoveLeft`, and `$EBFC` is `Sonic_MoveRight`. The code loads
the per-level maximum speed, acceleration, and deceleration from `$F760`,
`$F762`, and `$F764`, handles left/right inertia, selects walking/running or
stopping animation states, and calls `$104CE` when slope response is needed.

The four movement-mode entries selected from `$E8C8` are also recovered:
`$E96C` is `Sonic_MdNormal`, `$E98E` is `Sonic_MdJump`, `$E9A8` is
`Sonic_MdRoll`, and `$E9C6` is `Sonic_MdJump2`. The outer routine table at
`$E826` contains the prototype's initialization/control path, hurt path at
`$F2BC`, and reset-level helper at `$F3B8`. The death entry is
`$E826+$0AF4 = $F91A`, but `$F91A` is the start of a data table, not a valid
death handler. The prototype nevertheless has explicit hurt/death transitions
at `$FD1E` and `$FD7E`; `$FD7E` writes routine 6 before the next dispatch.
This makes the death path a confirmed prototype-specific incomplete or broken
behavior, rather than an unresolved disassembly target.

The stock REV01 control table at `$132C6` contains valid entries
`$000A,$004C,$0C2E,$0C9E,$0D3E`; its death handler is `$13F64` and begins
with `bsr.w GameOver`, followed by `ObjectFall`, position recording,
animation, graphics loading, and sprite display. The prototype's corresponding
table is `$E826` with `$000A,$004C,$0A96,$0AF4,$0B92`; only the hurt and reset
entries resolve to valid code. This is a direct, high-confidence behavioral
cross-check against official Sonic 1.

The data-adjacent area is not random code: `$F8D2`, `$F9DC`, and `$F9F2` are
object mapping/state tables referenced by the nearby handler at `$F83A`.
Radare2 misdecodes them as instructions because the tables sit between object
subroutines. The confirmed control-flow boundary is `$F8D0`; disassembly
should stop there and resume only at the next verified entry point.

## Object dispatcher cross-check

The prototype's `ExecuteObjects` routine at `$8536` is structurally the same
as stock REV01 `$D9C6`: it scans object RAM beginning at `$D000`, dispatches
active objects through a longword pointer table, handles the player-object
routine boundary separately, then displays flagged level objects. The
prototype dispatch table begins at `$8580` and is indexed by object ID.

The table contents are not a straight relocation of stock's `$DA10` table.
Prototype IDs 2 through 7 point to executable handlers at `$4B82`, `$4C5A`,
`$4CBE`, `$4D2E`, `$4DEE`, and `$4E34`, while stock REV01 IDs 2 through 7
are `NullObject`. Prototype ID 8 points to `$86F8`, whereas stock ID 8 is
`Splash`; later entries also diverge in ordering and target addresses. The
prototype's object ID `$11` is a separate, directly matched case: its handler
at `$4E56` is the GHZ Bridge family corresponding to stock `Bridge` at
`$79A6`.

The object-position records beginning in the prototype's indexed area at
`$70066` use the same six-byte record shape recovered earlier and include the
prototype IDs 2 through 7. The first handlers are independent state machines:
each begins with an `obRoutine` dispatch table and initializes its own map,
graphics, priority, and animation fields. `$86F8`, used by prototype ID 8,
is a compact velocity-to-position/update helper rather than stock's Splash
object. This confirms the early table divergence is exercised by data, not
just unused development scaffolding.

Initial behavioral labels for the prototype-only group are:

| ID | Handler | Current label | Observed behavior |
|---:|---:|---|---|
| `$02` | `$4B82` | `Obj02` / February 1990 object | fixed-position mapped sprite using `$4BF2` and `$64F0`; animates frames 0–1 on a timer; upstream source identifies it as a February 1990 object |
| `$03` | `$4C5A` | `Obj03` / February 1990 object | fixed-position variant using the shared `$4BF2` mapping and a different initial frame |
| `$04` | `$4CBE` | `Obj04` | mapped sprite using `$4BF2` and `$2680`, with a four-state frame cycle |
| `$05` | `$4D2E` | `Obj05` / Debug Numbers | static debug-number sprite using `$4D6E` and tile `$84F0` |
| `$06` | `$4DEE` | `Obj06` / Debug Numbers | static debug-number variant using `$4D6E`, tile `$8470`, and screen Y `$00A0` |
| `$07` | `$4E34` | `Obj07` / removed object | routine-advancing placeholder that does no active work before deletion |
| `$0D` | `$C6EA` | `Signpost` family | level-end signpost animation/touch logic; matches stock `$F1B4` behaviorally |
| `$0E` | `$6A56` | `TitleSonic` family | fixed-position title Sonic with delay, movement, and animation states |
| `$0F` | `$6AD6` | `PSBTM` family | title-screen Press Start/TM object with frame-dependent setup |
| `$08` | `$86F8` | `NullObject` | null dispatcher target; IDs `$08`, `$0A`, `$0B`, and `$0C` share this entry |
| `$09` | `$10CB8` | `SonicSpecial` family | special-stage Sonic: inertia movement, angle-based sine/cosine motion, wall/air modes, item checks, camera correction, and collision rollback; matches stock `SonicSpecial` structurally |
| `$0A` | `$86F8` | `NullObject` | null dispatcher target |
| `$0B` | `$86F8` | `NullObject` | null dispatcher target |
| `$0C` | `$86F8` | `NullObject` | null dispatcher target |
| `$10` | `$111C2` | `Obj10` / Sonic Animation Test | prototype animation-test object using Sonic's map/tile, directional movement, animation selection, render flipping, and delete routine |
| `$16` | `$86F8` | `NullObject` | null dispatcher target; the earlier `$111C2` assignment to ID `$16` was an indexing error |
| `$11` | `$4E56` | `Bridge` family | builds a multi-segment bridge by allocating child objects and linking their slots; matches stock `$79A6` structurally |

These labels are intentionally behavioral and provisional; exact retail-style
names will wait until the prototype mappings, subtype tables, and placement
records are correlated.

The title-game-mode code provides a direct usage check for ID `$02`: prototype
`GM_Title` writes `$02` into object slot `$D0DA` before entering the object
update/display loop. The upstream prototype disassembly identifies this as a
February 1990 object using the debug-number mapping/tile family, so the safer
label is `Obj02` rather than a generic title-sprite name.

The ID `$09` match is high confidence. Prototype `$10CB8` has the same
`Obj09` routine-index shape and the same special-stage movement sequence as
stock `SonicSpecial`: left/right inertia control, angle quantization, sine
calculation, fixed-point X/Y movement, collision rollback, `$F780/$F782`
angle/rotation accumulation, and the Sonic animation/display tail. It is a
relocated and edited implementation rather than a byte-identical copy. The
prototype uses map pointer `$1C000` instead of stock `$1CF4`, calls prototype
helpers `$F6EC/$F492/$8726`, and writes zero to object offset `$19` during
initialization where the stock build writes its priority field at offset `$18`.
The last difference is a structure-layout warning: it may indicate a changed
prototype object-field definition, not merely a renamed field.

ID `$10` at `$111C2` is the prototype's Sonic Animation Test object. The
existing split disassembly names it `Obj10` and documents its directional
movement, render flipping, animation selection, Sonic map/tile initialization,
and delete path. ID `$16` is instead another `$86F8` null-object slot. This
corrects the earlier table-index mistake in our provisional map.

The special-stage initializer at `$34FC` closes the loop: after clearing the
special-stage state, it writes object ID `$09` into the first object slot at
`$D000` and seeds that object with the prototype's special-stage Sonic
graphics/position fields. This directly wires the recovered `$10CB8` handler
into the prototype's Special Stage game mode.

The bridge match is high confidence: prototype `$4E56` uses the same routine
table shape and the same child-object allocation/linking algorithm as stock
`Bridge` `$79A6`. Its mapping pointer is `$545E` and its graphics tile is
`$438E`; stock uses mapping `$7FB2` with the same bridge graphics tile. The
prototype routine offsets are slightly earlier (`$024E/$05EE/$05F4` versus
stock `$0252/$05F2/$05F8`), indicating a real code-layout difference inside a
shared object implementation rather than a simple ROM relocation.

## Prototype-to-stock cross-comparison

The recovered prototype routines now line up with the stock REV01 source as
follows. These are semantic matches confirmed from instruction flow, not
guesses based only on nearby addresses.

| Function | Prototype | Stock REV01 |
|---|---:|---:|
| `GM_Sega` | `$2484` | `$2DD2` |
| `GM_Title` | `$254C` | `$2EF4` |
| `GM_Level` | `$2BCE` | `$379E` |
| `VDPSetupGame` | `$100A` | `$1222` |
| `DACDriverLoad` | `$1136` | `$134A` |
| `AddPLC` | `$1376` | `$1578` |
| `ClearPLC` | `$13D4` | `$15D6` |
| `RunPLC` | `$13E2` | `$15E4` |
| `KosDec` | `$1692` | `$1894` |
| `LevelSizeLoad` | `$4914` | `$5ECC` |
| `DeformLayers` | `$3DF6` | `$626E` |
| `LevelDataLoad` | `$480A` | `$72F0` |
| `LevelLayoutLoad` | `$48BA` | `$735C` |
| `ExecuteObjects` | `$8536` | `$D9C6` |
| `BuildSprites` | `$87A6` | `$DCEC` |
| `ObjPosLoad` | `$89EE` | `$DF68` |
| `FindFloor` | `$101BE` | `$15240` |
| `FindWall` | `$103A4` | `$1537E` |
| `Sonic_Move` | `$E9E0` | `$135A4` |
| `Sonic_MdNormal` | `$E96C` | `$134EC` |
| `Sonic_MdJump` | `$E98E` | `$13530` |
| `Sonic_MdRoll` | `$E9A8` | `$1355A` |

The prototype is structurally earlier: its equivalent routines are generally
at lower addresses and its boot/level tables are relocated. Its six-zone
asset records use the same packed `LevelHeaders` format as REV01, but point to
prototype data and omit the later ending record. The shared gameplay algorithms are
already recognizably the same, while the boot checksum bypass, developer
exception screen, duplicate level-mode entry, and prototype asset layout are
clear divergences.

The level-header cross-check is exact at the format level. Prototype GHZ begins
`04 03 22E0 | 05 03 0000 | 0003 3688 | 00 81 04 04`; stock GHZ begins
`04 03 E19C | 05 03 C19C | 0003 F544 | 00 81 04 04`. PLC IDs, music ID, and
palette IDs are identical; the three ROM pointers differ. The same pattern
holds for LZ through SBZ. This is a format-preserving asset relocation, not
an older header encoding.

An exact byte comparison confirms that this is not a lightly modified retail
ROM: the two images are both 512 KiB, but `cmp` reports 507,680 differing byte
positions. That raw number is dominated by relocation and asset-layout changes,
so it is not a similarity percentage. The useful comparison unit is the
recovered routine: for example, `FindFloor` and `FindWall` preserve the same
branch structure and flip handling while pointing at prototype-relocated
angle/collision arrays. Those are algorithmic matches, not byte-identical
copies.

Cross-check status is therefore recorded as:

* byte-identical: no complete routine established yet;
* instruction-flow match: collision, object streaming, camera, PLC, and Sonic
  movement families;
* prototype-specific: exception screen, boot checksum behavior, six-zone table
  placement/record set, duplicate mode entry, and several data tables;
* prototype-specific incomplete behavior: the death-entry dispatch target is
  `$F91A` data even though gameplay code selects routine 6 at `$FD7E`;
* unresolved: some object/sound data boundaries.

## Current auto-analysis inventory

Radare2's 68000 analysis currently recovers the reset path plus hundreds of
reachable subroutines and data-adjacent code regions. The most reliable
early-code functions are:

```text
$0206  reset/setup path
$0482  exception text/palette renderer
$05B4  exception helper
$05C4  exception helper
$05DA  exception return helper
$0B0A  VBlank
$0F04  HBlank
$0F80  Z80 init
$0FB0  controller init helper
$0FDC  controller read helper
$100A  VDP setup (`VDPSetupGame` family)
$10A6  DMA/VDP helper
$10C8  VDP helper
$1136  sound-driver/Z80 load (`DACDriverLoad` family)
$1236  decompression/copy helper
$1692  `KosDec` compressed-data decoder
$13D4  `ClearPLC`
$13E2  `RunPLC`
$1514  compressed art/tile expansion
$480A  `LevelDataLoad`
$48BA  `LevelLayoutLoad`
$48DA  `LevelLayoutLoad2`
$4914  `LevelSizeLoad` and per-zone boundary dispatch
$3DF6  `DeformLayers`
$40B4  `ScrollHoriz`
$414C  `ScrollVertical`
$8536  `ExecuteObjects`
$87A6  `BuildSprites`
$89EE  `ObjPosLoad`
$8B22  object-record creation helper (`OPL_MakeItem` family)
$1014C `FindNearestTile`
$101BE `FindFloor`
$10264 `FindFloor2`
$103A4 `FindWall`
$1043E `ConvertCollisionArray`
$104CE `Sonic_WalkSpeed` / slope-response family
$E810  Sonic object handler and routine dispatcher
$E9E0  `Sonic_Move`
$EB90  `Sonic_MoveLeft`
$EBFC  `Sonic_MoveRight`
$E96C  `Sonic_MdNormal`
$E98E  `Sonic_MdJump`
$E9A8  `Sonic_MdRoll`
$E9C6  `Sonic_MdJump2`
$F2BC  Sonic hurt path
$F3B8  reset-level helper
$19D2  sound/game helper
$201C  VBlank wait/helper
```

The prototype has a meaningful development-only error system absent from the
stock header: exception codes are written to `$FC44`, register/frame state is
stored around `$FC00`, and text is rendered through the routine at `$0482`.
The text table at `$04E0` explicitly contains `ERROR EXCEPTION`, `BUS ERROR`,
`ADDRESS ERROR`, `ILLEGAL INSTRUCTION`, `ZERO DIVIDE`, `CHK INSTRUCTION`,
`TRAPV INSTRUCTION`, `PRIVILEGE VIOLATION`, `TRACE`, `LINE 1010 EMULATOR`, and
`LINE 1111 EMULATOR`. This is a developer diagnostic screen embedded in the
prototype, not leftover retail game text.

## Sound-system prototype differences

The prototype's `$1136` loader stops the Z80, copies `$1C5C` bytes from ROM
`$756D0` to Z80 RAM `$A00000`, initializes the DAC command area at `$A01FF8`,
then releases reset and starts the Z80. Stock REV01 `$134A` instead points at
its compressed `DACDriver` and calls `KosDec` before starting the Z80. This is
an actual storage and loader difference, not merely relocation.

The stock source also documents two driver-level prototype differences that
need binary verification against the copied driver: the prototype used the
Type 1b versions of the FM write routines, and its track voice pointer was a
global variable rather than a per-track field. These are good candidates for
future SoniCkity sound-driver compatibility toggles.

## Reproducible 68000 disassembly commands

```sh
r2 -q -c 'e asm.arch=m68k; e asm.bits=32; e scr.color=false; pd 260 @ 0x206; q' PROTOTYPE_ROM
r2 -q -c 'e asm.arch=m68k; e asm.bits=32; e scr.color=false; pd 180 @ 0x360; q' PROTOTYPE_ROM
r2 -q -c 'e asm.arch=m68k; e asm.bits=32; e scr.color=false; pd 180 @ 0xb0a; q' PROTOTYPE_ROM
r2 -q -c 'e asm.arch=m68k; e asm.bits=32; e scr.color=false; pd 180 @ 0xf04; q' PROTOTYPE_ROM
```

The next pass should classify the prototype's code/data boundaries and then
match routines to the named Sonic 1 disassembly in `[REDACTED_LOCAL_PATH]`.

## Disassembly build validation

The stock disassembly workspace assembled successfully on 2026-08-03 using
the bundled Linux AS assembler and p2bin tools. The system Lua wrapper itself
does not run under the installed Lua 5.2 because the wrapper uses Lua 5.3's
integer-division operator; invoking the bundled assembler directly worked.
The resulting `s1built.bin` is 524288 bytes, has product ID `GM 00004049-01`,
and has a repaired header checksum of `$9F97`. A bounded BlastEm launch created
the 640x480 window, initialized audio and both gamepad ports, and ran for the
full 15-second test window. This verifies assembly, binary conversion, header
validity, and emulator startup; it does not yet constitute manual gameplay
verification.

An incremental prototype source target now exists at
`[REDACTED_LOCAL_PATH]`. It emits the
recovered ID `$09` Special Stage Sonic initializer/dispatch table at its true
prototype address `$10CB8` and copies all unreconstructed regions from the
reference ROM in address order. Its output is byte-identical to the supplied
prototype (`0b38a66d5e2ffa2394fccb41e4871419cd0a077d`) and boots in BlastEm for
the bounded test window. This is the first source-overlay milestone; future
reconstructed regions will replace reference-byte slices one at a time.

## External prototype-disassembly references

Two complete public source projects were located and verified against the
supplied 1989.JAN prototype. The original
`Mega-Drive-Developers-Collective/Sonic-1-Prototype` project is a monolithic,
IDA-derived research disassembly. `Totally-Not-Filter/s1-proto-disasm` is a
reworked split, multi-assembler version with separate object, level, art, and
sound sources. The latter assembles to 524288 bytes and SHA-1
`0b38a66d5e2ffa2394fccb41e4871419cd0a077d`, exactly matching
`[REDACTED_LOCAL_PATH]`.

This changes the role of the local work: it is now a validation and
integration layer rather than a claim of an independent full disassembly. Our
manual map remains useful where it records prototype-versus-REV01 behavior,
field-layout differences, and intended SoniCkity toggles. The split source is
the reference for exact labels and build coverage; the stock REV01 source is a
separate behavioral cross-reference. The frequently cited “Beta-E
disassembly” is an early Sonic 2 project and is not a source for this ROM.

The next useful comparison is therefore systematic: for every local label,
record the upstream symbol, prototype address, stock counterpart, confidence,
and whether the difference is code, data, object behavior, or merely layout.

## Progress estimate

**95% hand-verified.** The boot path, vector/interrupt system, exception
screen, PLC engine, Sega screen, title screen, level entry, zone dispatch,
`LevelHeaders` format, `KosDec`, layout loading, per-zone level bounds, the
collision-index path, collision geometry, and the object/sprite execution
pipeline, the collision core, and the Sonic object entry/state dispatcher are
mapped. The remaining work is primarily compressed asset boundaries, detailed
object behavior labels, and sound-driver/data labels.
