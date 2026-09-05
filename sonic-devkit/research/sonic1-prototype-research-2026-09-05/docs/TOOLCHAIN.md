# Toolchain and working method

## The approach

The project does not treat a ROM as a pile of bytes to edit manually. It treats
the prototype as a set of contracts: startup, mode dispatch, level loading,
object execution, collision, dynamic graphics, VDP/DMA timing, and sound.

The workflow is:

```text
exact ROM/hash
  -> structured definitions
  -> original analysis functions
  -> small controlled example
  -> assembler or synthetic fixture
  -> emulator capture
  -> background debugger record
```

## Custom tools

### Structured definitions

`src/prototype_defs.py` stores named addresses and data layouts. A zone record
is represented as a typed object with PLC IDs, level-data pointer, Map16
pointer, Map256 pointer, music, and palette fields. This makes a pointer-table
claim reviewable without relying on an editor's private format.

### Analysis functions

`src/prototype_functions.py` performs big-endian reads, header inspection,
zone-table decoding, Genesis checksum calculation, object-record decoding,
and a small Map128-to-Map256 conversion fixture. The functions are written for
research inspection and are deliberately independent of any commercial ROM
asset.

### Emulator capture

`tools/capture_blastem.sh` launches BlastEm against the exact supplied ROM in
an isolated Xvfb display, waits for a stable frame, and captures the display as
PNG. Isolation is the default, even when the shell already has a `DISPLAY`
variable. The capture manifest records the ROM hash, emulator command, display
number, and timestamp.

### Background debugger

`tools/background_debugger.py` launches BlastEm with its POSIX GDB remote stub
and speaks the small packet protocol directly. It records the initial and
breakpoint register sets, selected RAM bytes, and whether the expected entry
points were reached. It does not use desktop key injection and does not
alter the ROM file; debugger-only RAM writes are disabled by default.

This is useful for answering questions such as “did reset reach initialization
or did the emulator only create a window?” A debugger trace still does not
replace visible, audible, or real-hardware acceptance.

## Tool distinction

Standard tools such as a disassembler, assembler, emulator, and debugger are
inputs to the workflow. The research layer is our own: definitions, parsers,
fixtures, report schemas, evidence labels, and cross-check functions. The
development kit remains an active work in progress, so every release records
which functions are stable and which are experimental.
