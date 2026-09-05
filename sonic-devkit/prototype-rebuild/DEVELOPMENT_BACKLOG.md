# Scourge-in-S1-Proto backlog

## 0. Active project direction

The working target is a playable Scourge version built on the Sonic 1
prototype, not a modern REV01 codebase replacement. Keep the prototype
address map, prototype-only objects, original presentation, and `FixBugs=0`
behavior unless a change is explicitly isolated and verified. Import
canonical REV01 assets and documented behavior as data/routine-specific
backports.

Current baseline scope:

- Scourge player art and Spin Dash are active.
- Insta-Shield accepts A/B/C in the air and is limited to one use per jump.
- Super Peel Out and the custom Spark Zone presentation are disabled.
- Prototype debug placement records are preserved, with one horizontal spring
  appended per zone.
- The REV01 asset import is the next major workstream; it is not complete in
  the current ROM.

Next implementation order:

1. Inventory and map canonical REV01 level art, palettes, layouts, and object
   position data against the prototype addresses.
2. Keep the pointer-safe REV01 palette group enabled, then translate one
   canonical zone at a time while keeping prototype code and
   collision routines intact.
3. Add regression checks for title boot, level entry, rings, monitors,
   badniks, special-stage entry, and return-to-title.

## 1. Special Stage routines

Status: active. Reconstructed and hash-verified:

- `GM_Special` `$34FC–$365F`
- `SS_BGLoad` `$366A–$372D`
- `SS_PalCycle` `$3730–$3809`
- Special Stage Sonic object `$10CB8–$111C1`

Next: `SS_AnimateBG` at `$39B2` and its animation data.

## 2. Prototype objects

The forward child preserves the native prototype S1 object table and emits
19 selected Rev 01 reference streams under `generated/object_import/s1/`.
It also translates all 35 available S2 streams under
`generated/object_import/s2/`; the SS1 Death Egg route embeds translated
`DEZ_1.bin` at ROM `0x132000`. Shared IDs use the native S1 handler, known
numeric mismatches use explicit translations, and unsupported S2 IDs use the
safe `$71` invisible-barrier placeholder. The generated manifest is the
source-of-truth for counts and IDs.

Remaining acceptance work: import additional S2 art/mappings where exact
visual behavior is required, and visibly test DEZ object spawning, collision,
button state, and the existing S1 routes in BlastEm.

## 3. Assets and sound

Label compressed art/layout boundaries, Nemesis/Kosinski/Enigma inputs,
palette blocks, music indexes, sound effects, DAC samples, and Z80 driver
entry points. Every imported asset needs a source address and decompression
format.

## 4. Automated comparison

Generate prototype-versus-stock tables for symbols, addresses, bytes, object
IDs, assets, and behavior notes. Track confidence and distinguish relocation
from actual logic changes.

## 5. SoniCkity integration

Expose object registration, zone-independent placement, subtype editing,
physics toggles, anti-gravity vectors, debug inspection, and runtime behavior
switches without changing the default prototype behavior.

## 6. Portable builds

Vendor the Object 09 source currently referenced from `/tmp/s1proto-filter`,
remove temporary-path dependencies, and provide one reproducible build command
for the overlay and the full split source.

## 7. Regression testing

Automate assembly, binary size, SHA-1, selected byte ranges, BlastEm startup,
Special Stage entry, object creation, input, music, and return-to-title tests.
