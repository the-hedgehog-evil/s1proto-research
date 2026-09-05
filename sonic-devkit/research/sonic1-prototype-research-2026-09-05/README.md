# Sonic 1 Prototype Research Project

This repository is an independent research and preservation package for a
512 KiB Sonic 1 prototype. It documents how the prototype differs from
released Sonic 1 and provides small, original definitions and functions that
demonstrate those differences.

The package intentionally does not contain a commercial ROM, extracted
commercial art, or extracted commercial music. The supplied ROM is identified
by hash only and must be provided locally by the researcher.

## Research anchor

```text
Expected size: 524288 bytes
Expected SHA-1: 0b38a66d5e2ffa2394fccb41e4871419cd0a077d
Header: blank title, 1989.JAN, GM 00000000-00, checksum 0000, region JU
```

## What makes this toolchain different

This is not a conventional Sonic level editor, tile editor, or hex-editing
project. The tools were developed around the prototype's observed execution
contracts:

- `src/prototype_defs.py` defines the prototype's vectors, zone records,
  object records, memory locations, and loader constants in a readable form.
- `src/prototype_functions.py` implements original analysis and conversion
  functions over byte buffers rather than editing bytes by hand.
- `tools/inspect_prototype.py` reads the exact ROM and emits a structured JSON
  report with hashes, header fields, vectors, zone records, and checksum data.
- `tools/background_debugger.py` launches BlastEm's POSIX GDB remote stub and
  records 68000 registers, program-counter stops, and selected RAM without
  desktop keyboard injection.
- `tools/capture_blastem.sh` runs the exact ROM in an isolated emulator display
  and captures PNG evidence from the emulator window.
- `examples/` contains small demonstrations of the prototype contracts and
  generic modified sequences. These examples are research fixtures, not a
  replacement game or a finished development kit.

The broader development kit is still in progress. This repository is designed
so new definitions, functions, adapters, and test records can be added without
rewriting earlier evidence.

## Quick start

```bash
python3 tools/inspect_prototype.py /path/to/sonic1prototype.bin \
  --output reports/prototype.json

python3 tools/background_debugger.py /path/to/sonic1prototype.bin \
  --frames 180000 --output reports/debugger.json

DISPLAY=:123 tools/capture_blastem.sh /path/to/sonic1prototype.bin \
  captures/prototype-title.png
```

The capture script creates its own isolated X display by default. Set
`USE_EXISTING_DISPLAY=1` only when an existing display is intentionally part of
the test.
The emulator and debugger tests are separate evidence layers: a clean debugger
run does not prove visible gameplay, and a screenshot does not prove the
internal path that produced it.

## Contents

- [`docs/FINAL_RESEARCH_RECORD.md`](docs/FINAL_RESEARCH_RECORD.md) — the
  consolidated research record with public citations.
- [`docs/TOOLCHAIN.md`](docs/TOOLCHAIN.md) — the custom analysis, emulator,
  and debugger workflow.
- [`docs/EVIDENCE_METHOD.md`](docs/EVIDENCE_METHOD.md) — evidence labels and
  release rules.
- [`src/prototype_defs.py`](src/prototype_defs.py) — original structured
  definitions.
- [`src/prototype_functions.py`](src/prototype_functions.py) — original
  analysis/conversion functions.
- [`examples/`](examples/) — focused prototype difference demonstrations.
- [`captures/`](captures/) — emulator screenshots, when available.
- [`manifests/`](manifests/) — exact hashes and tool versions for test runs.

## Citation and licensing

Public sources are cited in the final research record and in relevant source
comments. Original code and documentation in this package are released under
the included MIT license. Public disassemblies and the original ROM remain
subject to their own provenance and licensing conditions.

This is an independent, noncommercial research project and is not endorsed by
Sega.
