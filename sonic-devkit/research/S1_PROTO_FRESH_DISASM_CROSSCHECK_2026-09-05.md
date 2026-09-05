# Fresh S1 Prototype Disassembly and Public Cross-Check

**Working date:** 2026-09-05

This audit uses a clean checkout of the public AS-targeted prototype source,
then checks that source against a fresh 68000 disassembly of the supplied ROM.
It is separate from the local prototype-engine customization tree.

## 1. Fresh-source identity

Fresh source:

```text
Repository: Totally-Not-Filter/s1-proto-disasm
Commit:     8c76650716d8df315abe15e41e85e4bc454cf554
URL:        https://github.com/Totally-Not-Filter/s1-proto-disasm/tree/8c76650716d8df315abe15e41e85e4bc454cf554
```

The repository describes itself as a reworked AS-targeted disassembly of the
Sonic 1 prototype. It is a public research source, not an official Sega source
listing. The earlier Mega-Drive Developers Collective project is the upstream
research disassembly family ([MDDC](https://github.com/Mega-Drive-Developers-Collective/Sonic-1-Prototype)).

Input ROM:

```text
Path:   PROTOTYPE_ROM
Size:   524288 bytes (512 KiB)
SHA-1:  0b38a66d5e2ffa2394fccb41e4871419cd0a077d
```

The clean source was assembled in a temporary checkout with AS and p2bin. Two
case-only aliases were needed on Linux for files that the original Windows
workflow resolves case-insensitively; no ROM data or source logic was changed.
The build reported a `$1C5C`-byte sound driver and produced:

```text
Fresh output SHA-1: 0b38a66d5e2ffa2394fccb41e4871419cd0a077d
Fresh output size:  524288 bytes
Binary comparison:  identical to PROTOTYPE_ROM
```

That establishes a clean, reproducible source identity. It does not by itself
prove that every public label is semantically correct, so the important entry
points below were also decoded directly from the ROM.

## 2. Fresh binary-disassembly method

The fresh binary pass used a 68000-aware radare2 analysis and direct hex
inspection:

1. Read the header and vector table from offset `$000000`.
2. Disassemble the reset path at `$0206` and follow its branches.
3. Decode the mode table at `$039C` and the zone records at `$1220A`.
4. Decode the loader entry points at `$1136`, `$1376`, `$1692`, `$2BCE`,
   `$480A`, and `$48BA`.
5. Decode the player and collision entry points at `$E96C`, `$E9E0`, `$1014C`,
   and `$103A4`.
6. Compare the resulting instruction flow and data contracts with the fresh
   source labels and with the retail S1 reference.

The raw command output is intentionally treated as evidence, while semantic
names remain classified as confirmed, probable, or unresolved. Automatic
disassembly can mistake compressed data and pointer tables for code.

## 3. Annotated disassembly excerpts

The comments below show the citation style used for source comments. `[B]`
means the supplied ROM was decoded directly. `[P]` means a public source or
catalog supports the general context. `[E]` means a Scourge engine-customization
experiment, not original prototype behavior.

```asm
; [P] Public prototype identity and visible differences:
;     Hidden Palace, Sonic the Hedgehog (Prototype),
;     https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29
; [P] Public preservation catalog:
;     The Cutting Room Floor, Proto: Sonic the Hedgehog (Genesis),
;     https://tcrf.net/Proto%3ASonic_the_Hedgehog_%28Genesis%29
; [B] Exact-ROM confirmation: 512 KiB, SHA-1
;     0b38a66d5e2ffa2394fccb41e4871419cd0a077d.

EntryPoint:                 ; [B] Fresh decode begins at $0206
```

The reset sequence confirms the prototype’s word hardware-version read and
`$0F00` mask, direct `$40000080` VDP write, `$27` Z80 copy count, and PSG
offset. These are binary findings; the public pages establish the early-build
context but do not supply these instruction-level details.

```asm
; [B] The checksum comparison at $0338 is followed by two NOPs.
;     This is why header checksum $0000 can fall through to initialization.
; [P] The public prototype references document the incomplete development
;     build, but do not describe this exact branch mechanism.

; [B] Mode targets recovered from $039C:
;     Sega=$2484, Title=$254C, Level/Demo=$2BCE, duplicate=$2BCE,
;     Special Stage=$34FC.
```

The mode and checksum comments should cite the local audit when used in source
because those exact addresses come from our binary pass, not from a public
visible-differences page.

## 4. Cross-check results

| Topic | Fresh binary result | Public comparison | Classification |
|---|---|---|---|
| Header | Blank title, `1989.JAN`, `GM 00000000-00`, checksum `0000`, region `JU` | The public prototype record identifies the same early 512 KiB build ([Hidden Palace](https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29); [TCRF](https://tcrf.net/Proto%3ASonic_the_Hedgehog_%28Genesis%29)). | Confirmed public + binary |
| Reset | `$0206` reads hardware state as a word, masks `$0F00`, writes direct VDP setup, copies `$27` Z80 bytes, and uses the prototype PSG offset. | Public source repositories provide the source representation, but public catalogs generally do not explain these startup instructions. | Fresh binary finding |
| Checksum gate | `$0306` leads to the comparison at `$0338`; two NOPs replace the retail failure branch. | No detailed public symptom entry explains this boot mechanism. | Fresh binary finding |
| Mode dispatch | `$039C` branches to Sega `$2484`, title `$254C`, level/demo `$2BCE` twice, and Special Stage `$34FC`. | Public documentation reports title, level-select/demo, and Special Stage behavior. | Binary detail; public behavior corroboration |
| Level headers | `$1220A` contains six 16-byte records with PLC, level-art, Map16, Map256, music, and palette fields. | The public AS source exposes the same broad `LevelHeaders` macro and six early zone records. | Source-confirmed + binary-verified |
| Map format | The loader at `$480A` copies 16x16 data, decompresses Map256 data into the `$FF0000` buffer, then loads layout/palette. | Sonic Retro’s S1 source separates `map16` and `map256`; Clownacy documents the S1 256x256 versus S2 128x128 chunk change ([Sonic Retro](https://github.com/sonicretro/s1disasm); [Clownacy](https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/)). | Confirmed |
| Sound loader | `$1136` copies raw driver bytes from approximately `$756D0` to Z80 RAM `$A00000`; fresh build reports `$1C5C` bytes. | Public source keeps the S1 sound driver as a separate subsystem; Hidden Palace catalogs audible prototype differences. | Binary + public context |
| Player | `$E96C`/`$E98E`/`$E9A8` are normal/jump/roll mode families; `$E9E0` is the movement dispatcher. | Public source labels the same routines, but the exact prototype-versus-retail constants are local analysis. | Source-confirmed + binary-verified |
| Collision | `$1014C` reads the expanded `$A400` layout; `$103A4` follows the collision-index path and prototype arrays. | Sonic Retro provides the retail collision organization as the comparison target. | Binary semantic match |
| Debug | Prototype debug tables and object-placement code exist, but a static table does not prove default-on or fully working interactive debug. | Public coverage reports debug-like prototype behavior and preview material with debug enabled ([Hidden Palace news](https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype)). | Public + binary; default-on unresolved |

## 5. What differs from the public documentation

The public sources are strongest at recording visible behavior: unfinished
zones, Sparkling/Clock Work naming, unusual level select, missing systems,
unused objects, audio oddities, and incomplete endings. They are not wrong
because they omit low-level implementation details.

The fresh binary pass adds the implementation layer:

- why the zero-checksum image boots;
- the exact mode targets and duplicate level alias;
- the six-zone record layout and pointer fields;
- the prototype’s raw sound-driver copy path;
- the exact player/collision entry points and relocated data dependencies;
- the difference between a static DebugMode table and a working default-on
  route.

The public split source and our binary pass agree on the broad organization.
The difference is evidentiary: public source labels are source-level claims,
while the fresh pass verifies the supplied artifact itself. A label is marked
“binary” only when the bytes, branch targets, and side effects support it.

## 6. Engine customizations developed on the prototype

The work built on this source should be described as prototype-engine
customization and integration. The developments include:

- **Audio:** native prototype S1-family driver retention, custom music/voice/
  SFX insertion, queue testing, and driver-aware playback experiments.
- **Graphics:** SFACTOR/Scourge player mappings, DPLC, animation, raw art,
  palettes, title art, signs, effects, and Sparkling visual passes.
- **Physics:** staged walk/sprint/boost speed, high-speed roll, slope force,
  jump/airborne movement, and targeted preservation of prototype collision.
- **Actions:** Spin Dash, Peel Out, Drop Dash, Jump Dash, Insta-Shield,
  roll-jump, offensive collision, action animation, and action SFX.
- **Level integration:** S2 Map128-to-S1 Map256 conversion, Map16/art-bank
  remapping, compressed output, layout generation, collision alignment, and
  object-stream adapters.
- **Development flow:** static title presentation, level selection, emerald/
  Special Stage state scaffolding, debug-state experiments, and safer input
  hooks.
- **Runtime safety:** VBlank/DMA ordering, VRAM ownership, object-slot reuse,
  stale RAM clearing, and resource-overlap diagnostics.

These are `[E]` developments. They must not be presented as features of the
original prototype. For example, a `$1FFF` Scourge speed ceiling is a custom
high-speed setting; “debug on by default” is a custom test objective; and a
converted S2 level is not evidence that the original prototype contained S2
data.

## 7. Citation policy for future source comments

Use a citation in a source comment when the comment makes a historical or
comparative claim that a fellow researcher may want to verify. Do not cite
every instruction. A useful pattern is:

```asm
; [P] S1 retail format reference: Sonic Retro, Sonic 1 disassembly,
;     https://github.com/sonicretro/s1disasm
; [P] S1/S2 chunk-size comparison: Clownacy (2023),
;     https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/
; [B] Prototype-specific claim: fresh exact-ROM audit,
;     RESEARCH_TREE
; [E] Custom engine behavior: identify the child ROM and SHA-1 in the note.
```

## References

Clownacy. (2023, September 9). *Porting Sonic 1’s levels to Sonic 2*.
Clownacy’s Corner. https://clownacy.wordpress.com/2023/09/09/porting-sonic-1s-levels-to-sonic-2/

Hidden Palace. (2021, January 1). *Sonic the Hedgehog (Prototype)*. Hidden
Palace. https://hiddenpalace.org/Sonic_the_Hedgehog_%28Prototype%29

Hidden Palace. (n.d.). *Dreams come true: Sonic 1 (MD) prototype*. Retrieved
September 5, 2026, from
https://hiddenpalace.org/News/Dreams_Come_True:_Sonic_1_%28MD%29_Prototype

Mega-Drive-Developers-Collective. (n.d.). *Sonic-1-Prototype: Research
disassembly of the Sonic 1 prototype*. GitHub.
https://github.com/Mega-Drive-Developers-Collective/Sonic-1-Prototype

Sonic Retro. (n.d.). *Sonic 1 disassembly*. GitHub.
https://github.com/sonicretro/s1disasm

The Cutting Room Floor. (n.d.). *Proto: Sonic the Hedgehog (Genesis)*. The
Cutting Room Floor. Retrieved September 5, 2026, from
https://tcrf.net/Proto%3ASonic_the_Hedgehog_%28Genesis%29

Totally-Not-Filter. (n.d.). *S1-proto-disasm: An AS-targeted disassembly of the
Sonic 1 prototype*. GitHub. https://github.com/Totally-Not-Filter/s1-proto-disasm
