#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/tmp/prototype_sequence_examples.bin}"
mkdir -p "$(dirname "$OUT")"
vasmm68k_mot -quiet -m68000 -Fbin -o "$OUT" "$ROOT/src/prototype_sequence_examples.asm"
sha1sum "$OUT"
