# Prototype cross-reference index

This index records verified prototype symbols that are useful when converting
beta behavior into SoniCkity features. Addresses are 68000 ROM addresses in
the supplied `1989.JAN` prototype.

| Prototype address | Symbol / behavior | Stock reference | Confidence | Integration use |
|---:|---|---:|---|---|
| `$10CB8` | `SonicSpecial` dispatcher | stock `SonicSpecial` | high | object ID `$09` handler |
| `$10CCE` | `Obj09_Main` / initialization and mode dispatch | stock special-stage Sonic setup | high | baseline for alternate physics |
| `$10D2E` | `Obj09_Modes` table; wall branch begins `$10D32` | stock special-stage movement modes | high | anti-gravity or rotation toggle point |
| `$10D56` | display, item checks, camera, stage rotation, animation | stock special-stage display tail | high | input-controlled rotation/debug hooks |
| `$10DA0` | directional inertia control | stock special-stage movement | high | configurable acceleration and speed caps |
| `$10DDC` | angle-to-sine/cosine movement and rollback | stock special-stage movement/collision | high | alternate gravity vector |
| `$10E2C` | left input acceleration | stock special-stage input helper | high | control tuning |
| `$10E5C` | right input acceleration | stock special-stage input helper | high | control tuning |
| `$10E88` | jump vector calculation | stock special-stage jump | high | jump impulse / shoe ability |
| `$10ECE` | `SS_FixCamera` | stock special-stage camera helper | high | camera policy for inverted sections |
| `$10EF8` | `Obj09_ExitStage` | stock special-stage exit routine | high | stage transition behavior |
| `$10F3C` | `Obj09_Exit2` | stock special-stage reload routine | high | retry/reset behavior |
| `$10F7C` | `Obj09_Fall` / gravity and collision rollback | stock special-stage fall routine | high | anti-gravity implementation seam |
| `$111C2` | `Obj10` / Sonic animation test | no retail counterpart | high | devkit animation test object |
| `$34FC` | `GM_Special` / Special Stage mode entry and loop | stock Special Stage mode | high | mode-level hooks and debug instrumentation |
| `$366A` | `SS_BGLoad` / Special Stage background setup | stock Special Stage background loader | high | background and rotation experiments |
| `$3730` | `SS_PalCycle` / palette, scroll, and background animation state | stock Special Stage palette cycle | high | palette and environment effects |

The current overlay reconstructs `GM_Special` at `$34FC–$365F`, `SS_BGLoad` at
`$366A–$372D`, and the complete Object 09 source through `$111C1`; other
regions remain reference bytes. The next source-overlay slice is the palette
cycle routine at `$3730`.

Source authority: the verified split project
[`Totally-Not-Filter/s1-proto-disasm`](https://github.com/Totally-Not-Filter/s1-proto-disasm).
