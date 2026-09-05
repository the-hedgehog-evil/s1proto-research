# Sonic 1 object-list comparison

Comparison date: 2026-09-04.

This compares two layers:

1. The object-pointer catalog: which object IDs have a dispatcher entry.
2. The object-position streams: which object IDs are actually placed in each Sonic 1 zone.

Object-position IDs are shown normalized with `raw_id & 0x7F`. The high bit is the
Sonic 1 remember/respawn flag, not a separate object. This report covers the
Sonic 1/retro-zone package; it does not enumerate every Scourge-native object or
the separate MF debug lists.

## Exact artifacts

| Label | Artifact | Size | SHA-1 |
|---|---|---:|---|
| Your current game | [`Scourge the Hedgehog MF1 DEZ visual object repair v1.bin`](REDACTED_LOCAL_REFERENCE) | 4 MiB | `fadf95176501a89ec52ae67d67fde8bc33e47db8` |
| S1 prototype | [`sonic1prototype.bin`](REDACTED_LOCAL_REFERENCE) | 512 KiB | `0b38a66d5e2ffa2394fccb41e4871419cd0a077d` |
| Sonic 1 REV00 | [`sonic1-rev00-stock-2026-08-04.bin`](REDACTED_LOCAL_REFERENCE) | 551,288 B | `2e987e69a0b53ecdd8c255562fa78045cee0dd4d` |
| Sonic 1 REV01 | [`Sonic_The_Hedgehog_W_REV01_h3C.bin`](REDACTED_LOCAL_REFERENCE) | 512 KiB | `1f1e480f768237eb0c0e725b622b0d791f47a7a9` |

REV00 stream semantics were taken from the revision-aware reference `objpos`
files because the preserved REV00 export is an extended build rather than a
clean 512 KiB retail image. REV00 and REV01 have the same normalized IDs in
every canonical stream, but their record counts differ by three records overall.

## Pointer-catalog result

| Build | Pointer-table width | Catalog result |
|---|---:|---|
| Your current game | `$01-$5E` (94 slots) | Prototype-width table; three entries are current custom bridges/adapters. IDs `$5F-$FF` are retired before execution/display. |
| S1 prototype | `$01-$5E` (94 slots) | Prototype object table. |
| REV00 | `$01-$8C` (140 slots) | Full retail catalog. |
| REV01 | `$01-$8C` (140 slots) | Full retail catalog; same ID/name coverage as REV00, with relocated code addresses. |

The current game pointer bytes equal the exact prototype table for all IDs except:

| ID | Prototype | Current game | Retail REV00/REV01 |
|---|---|---|---|
| `$08` | `NullObject` | Current Lamppost adapter | `Splash` |
| `$0A` | `NullObject` | Current custom bridge payload | `DrownCount` |
| `$0B` | `NullObject` | Current custom bridge payload | `Pole` |

Other important semantic differences in the shared range are `$03-$07`
(`Obj03-Obj07` in the prototype versus retail `NullObject`), `$0C`
(`NullObject` versus `FlapDoor`), `$16` (`NullObject` versus `Harpoon`),
`$19` (`GBall` versus `Obj19`), `$1B` (`Obj1B` versus `WaterSurface`),
`$2A` (`Obj2A` versus `AutoDoor`), and `$4F` (`Splats` versus `Obj4F`).

## Retail objects absent from the current pointer catalog

These 46 retail IDs are not present in the current game's `$01-$5E` native
table:

```text
$5F Bomb              $60 Orbinaut          $61 LabyrinthBlock
$62 Gargoyle          $63 LabyrinthConvey   $64 Bubble
$65 Waterfall         $66 Junction          $67 RunningDisc
$68 Conveyor          $69 SpinPlatform      $6A Saws
$6B ScrapStomp        $6C VanishPlatform    $6D Flamethrower
$6E Electro           $6F SpinConvey        $70 Girder
$71 Invisibarrier     $72 Teleport          $73 BossMarble
$74 BossFire          $75 BossSpringYard    $76 BossBlock
$77 BossLabyrinth     $78 Caterkiller       $79 Lamppost
$7A BossStarLight    $7B BossSpikeball     $7C RingFlash
$7D HiddenBonus      $7E SSResult           $7F SSRChaos
$80 ContScrItem       $81 ContSonic         $82 ScrapEggman
$83 FalseFloor        $84 EggmanCylinder    $85 BossFinal
$86 BossPlasma        $87 EndSonic          $88 EndChaos
$89 EndSTH           $8A CreditsText        $8B EndEggman
$8C TryChaos
```

Of those 46 catalog entries, 23 are actually used by the canonical retail
object streams. They are the immediate runtime gap in the current game:

```text
$5F-$72  Bomb, Orbinaut, LabyrinthBlock, Gargoyle, LabyrinthConvey, Bubble,
         Waterfall, Junction, RunningDisc, Conveyor, SpinPlatform, Saws,
         ScrapStomp, VanishPlatform, Flamethrower, Electro, SpinConvey,
         Girder, Invisibarrier, Teleport
$78      Caterkiller
$79      Lamppost
$7D      HiddenBonus
```

The remaining retail-only IDs `$73-$77` and `$7A-$7C`, `$7E-$8C` are catalog
entries used by bosses, results, ending, and credits paths rather than by the
canonical zone object streams checked here.

## Stream totals

| Build | Canonical stream records | Unique normalized IDs |
|---|---:|---:|
| S1 prototype | 1,753 | 48 |
| REV00 | 4,031 | 79 |
| REV01 | 4,028 | 79 |
| Your current game | 4,028 | 79 |

The current game's 19 retro object blobs match the 19 REV01 reference object
blobs byte-for-byte. The current game therefore has the REV01 placements in its
data package, but the 23 IDs listed above are still retired by its native
dispatcher.

## Per-zone placed-object list

`REV01/current` is one column because the current package is an exact copy of
the REV01 object blobs at the stream level. A dash means the prototype has an
empty stream for that retail zone/act.

| Act | Prototype IDs | REV00 IDs | REV01/current IDs | Records: proto / 00 / 01 / game |
|---|---|---|---|---:|
| GHZ1 | `0D 11 18 19 1A 1C 1F 22 25 26 2B 36 3B 40 41 42 44 49` | `0D 11 18 1A 1C 1F 22 25 26 2B 36 3B 40 41 42 44 49 4B 79 7D` | `0D 11 18 1A 1C 1F 22 25 26 2B 36 3B 40 41 42 44 49 4B 79 7D` | 207 / 214 / 214 / 214 |
| GHZ2 | `0D 11 15 18 19 1A 1C 1F 22 25 26 2B 36 3B 3C 40 41 42 44 49` | `0D 11 15 18 1A 1C 1F 22 25 26 2B 36 3B 3C 40 41 42 44 49 4B 79 7D` | `0D 11 15 18 1A 1C 1F 22 25 26 2B 36 3B 3C 40 41 42 44 49 4B 79 7D` | 246 / 244 / 244 / 244 |
| GHZ3 | `11 15 17 18 19 1A 1C 1F 22 25 26 36 3B 3C 3E 40 41 42 44 49` | `11 15 17 18 1A 1C 1F 22 25 26 36 3B 3C 3E 40 41 42 44 49 79` | `11 15 17 18 1A 1C 1F 22 25 26 36 3B 3C 3E 40 41 42 44 49 79` | 269 / 286 / 286 / 286 |
| LZ1 | `-` | `0D 16 25 26 2C 2D 32 36 41 4B 52 56 57 60 61 62 63 64 65 71 79 7D` | `0D 16 25 26 2C 2D 32 36 41 4B 52 56 57 60 61 62 63 64 65 71 79 7D` | 0 / 188 / 189 / 189 |
| LZ2 | `-` | `0C 0D 16 25 26 2C 2D 32 36 41 4B 56 57 60 61 62 63 64 65 79 7D` | `0C 0D 16 25 26 2C 2D 32 36 41 4B 56 57 60 61 62 63 64 65 79 7D` | 0 / 138 / 138 / 138 |
| LZ3 | `-` | `0B 0C 16 25 26 2C 2D 32 36 3E 41 56 57 60 61 62 63 64 65 71 79` | `0B 0C 16 25 26 2C 2D 32 36 3E 41 56 57 60 61 62 63 64 65 71 79` | 0 / 250 / 245 / 245 |
| SBZ3 | `-` | `0C 16 25 26 2C 2D 32 36 41 52 56 57 60 61 62 64 6B 79` | `0C 16 25 26 2C 2D 32 36 41 52 56 57 60 61 62 64 6B 79` | 0 / 195 / 195 / 195 |
| MZ1 | `0D 13 22 25 26 2F 30 31 32 33 36 45 46 50 52 54 55` | `0D 13 22 25 26 2F 30 31 32 33 36 46 4B 52 54 55 71 78 79 7D` | `0D 13 22 25 26 2F 30 31 32 33 36 46 4B 52 54 55 71 78 79 7D` | 135 / 145 / 145 / 145 |
| MZ2 | `0D 13 15 22 25 26 2F 30 31 32 33 36 41 46 4C 4E 50 51 52 53 54 55` | `0D 13 15 22 25 26 2F 30 31 32 33 36 41 46 4B 4C 4E 51 52 54 55 71 78 79 7D` | `0D 13 15 22 25 26 2F 30 31 32 33 36 41 46 4B 4C 4E 51 52 54 55 71 78 79 7D` | 255 / 198 / 198 / 198 |
| MZ3 | `0D 13 15 22 25 26 2F 30 31 32 33 36 41 46 4C 50 51 52 53 54 55` | `13 15 22 25 26 2F 30 31 32 33 36 3E 41 46 4C 51 52 53 54 55 71 78 79` | `13 15 22 25 26 2F 30 31 32 33 36 3E 41 46 4C 51 52 53 54 55 71 78 79` | 261 / 232 / 232 / 232 |
| SLZ1 | `0D 13 18 25 26 41 53 59 5A 5B 5C 5D` | `0D 13 1C 25 26 3C 41 4B 53 59 5A 5B 5C 5D 5F 60 7D` | `0D 13 1C 25 26 3C 41 4B 53 59 5A 5B 5C 5D 5F 60 7D` | 100 / 223 / 223 / 223 |
| SLZ2 | `15 3C 56 59 5A 5B` | `0D 13 18 1C 25 26 41 4B 53 56 59 5A 5B 5C 5D 5E 5F 60 7D` | `0D 13 18 1C 25 26 41 4B 53 56 59 5A 5B 5C 5D 5E 5F 60 7D` | 27 / 187 / 187 / 187 |
| SLZ3 | `18 56 59 5A` | `13 15 18 1C 25 26 3C 3E 41 53 56 59 5A 5B 5C 5D 5E 5F 60 79` | `13 15 18 1C 25 26 3C 3E 41 53 56 59 5A 5B 5C 5D 5E 5F 60 79` | 23 / 250 / 250 / 250 |
| SYZ1 | `-` | `0D 12 18 1F 22 25 26 32 41 43 47 4B 50 56 57 58 79 7D` | `0D 12 18 1F 22 25 26 32 41 43 47 4B 50 56 57 58 79 7D` | 0 / 193 / 193 / 193 |
| SYZ2 | `-` | `0D 12 18 1F 22 25 26 41 43 47 4B 50 56 57 58 71 79 7D` | `0D 12 18 1F 22 25 26 41 43 47 4B 50 56 57 58 71 79 7D` | 0 / 230 / 230 / 230 |
| SYZ3 | `-` | `12 18 1F 22 25 26 32 3E 41 47 50 56 57 58 71 79` | `12 18 1F 22 25 26 32 3E 41 47 50 56 57 58 71 79` | 0 / 256 / 257 / 257 |
| SBZ1 | `-` | `0D 1E 25 26 2A 32 41 52 53 5F 66 69 6A 6B 6C 6D 6E 6F 70 71 78 79 7D` | `0D 1E 25 26 2A 32 41 52 53 5F 66 69 6A 6B 6C 6D 6E 6F 70 71 78 79 7D` | 0 / 308 / 308 / 308 |
| SBZ2 | `-` | `0D 15 1E 25 26 2A 32 41 52 53 5F 67 68 69 6A 6B 6C 6D 6E 71 72 78` | `0D 15 1E 25 26 2A 32 41 52 53 5F 67 68 69 6A 6B 6C 6D 6E 71 72 78` | 0 / 292 / 292 / 292 |
| FZ | `-` | `71` | `71` | 0 / 2 / 2 / 2 |

## Bottom line

The current data import is not the missing piece: the current game already
contains the complete REV01 object streams. The missing implementation is the
retail object dispatcher/resource layer for the 23 retail IDs that occur in
those streams, plus the remaining 23 retail catalog-only IDs if the goal is a
full `$01-$8C` retail object table. The two prototype-only placed IDs absent
from the retail stream set are `$19` `GBall` (GHZ) and `$45` `SideStomp` (MZ1).
Their pointer entries remain available in the current native table, but those
prototype placements were not imported into the current retro package.

Primary source listings: [`prototype Object Pointers.asm`](REDACTED_LOCAL_REFERENCE),
[`retail Object Pointers.asm`](REDACTED_LOCAL_REFERENCE),
and the preserved [`REV01 descriptor manifest`](REDACTED_LOCAL_REFERENCE). 
