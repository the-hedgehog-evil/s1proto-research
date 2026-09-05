# SoniCkity monitored rendering finding — 2026-08-03

## Observation

The internal Sonic 1 player reached `GM_Level` with `display=on` and no 68K
fault, but the initial screenshot showed garbled Sonic, HUD, and title-card
graphics. The Green Hill plane art, palette, scroll state, and collision scene
were substantially valid. The fault was repeatable from
`.sonickity/state/sonic1_playable_runtime.pkl`.

## Diagnosis

The checkpoint repair drained the level PLC but did not reproduce two VBlank
graphics transfers:

- PLC 0 (`PLC_Main`) uploads the common HUD/lives/ring graphics.
- `SonicDynPLC` selects and copies the current Sonic animation tiles from
  `Art_Sonic` into the Sonic VRAM range beginning at tile `$780`.

The sprite table and active object table could therefore be present while the
pattern data used by those sprites was stale. This explains why the background
looked correct while Sonic and HUD pixels were corrupted.

## Repair

`DevkityAgent.fast_forward_level_start()` now calls
`_repair_loaded_common_graphics()`. The compatibility repair executes PLC 0,
then applies the ROM's frame-specific SonicDynPLC entries and invalidates the
VDP tile cache. The frame-8 test reports:

`common-graphics hud-plc=ok/66316 sonic-dplc=frame$08 tiles=15`

The resulting frame has readable `SCORE`, `TIME`, and `RINGS` HUD text and a
coherent Sonic sprite at the canonical Green Hill spawn. This is a runtime
checkpoint repair, not a claim that the full VBlank DMA path is complete.

## Verification

- `[REDACTED_LOCAL_PATH]`
- Native emulator libraries built.
- 159 emulator tests passed.
- Stock disassembly and exact prototype overlay checks passed.

Captured diagnostic frame: `sonickity-player-current.png` (pre-repair) and the
new internal verification frame is available as `/tmp/sonickity-fixed.png`.

## Live playtest follow-up

The patched GUI was launched and foreground-captured in
`sonickity-player-playtest-final-foreground.png`. HUD and Sonic rendered
correctly at startup. A one-second Right-button input was then sent and
captured in `sonickity-player-playtest-right.png`.

During that input, the monitor continued to report `display=on faults=0`, but
Sonic disappeared after the animation frame advanced. This narrows the next
runtime task: perform SonicDynPLC uploads whenever `obFrame` changes during
the live VBlank path, not only during checkpoint startup repair.

That live synchronization path is now implemented in
`DevkityAgent.sync_runtime_sonic_graphics()` and called by the session after
each emulated frame. The repeated one-second Right-input test kept Sonic
visible after the animation advanced. The final capture is
`sonickity-player-animation-right-fixed.png`; the monitor remained at
`display=on faults=0`.

## Responsiveness finding

The subsequent player session appeared frozen. Process inspection showed the
main Python thread consuming about 98% CPU, while the monitor continued to
advance from frame 1408 to frame 1604 with `display=on faults=0`. This was a
severe throughput/UI-responsiveness failure, not a confirmed 68K deadlock. The
test process was terminated after recording the evidence. The full Python
runner needs a performance or frame-budget fix before extended playtesting.

## Backend performance boundary

Benchmarks from the playable checkpoint:

- Full Python runner: approximately 3 FPS in the GUI.
- Python player-fast path: 16.8 FPS without rendering.
- Native scaffold: 536 FPS without rendering and 37.4 FPS with rendering.

The native scaffold is not yet safe for this runtime checkpoint: an opt-in live
test corrupted the scene and reached illegal PC `$000005EE`. Native execution
remains opt-in through `SONICKITY_ENABLE_NATIVE=1`; the player defaults away
from the slow full-Python reference backend. Native execution is a performance
target requiring state-sync and illegal-PC coverage before it can become the
default.

The session now detects a native illegal-PC result and switches back to the
Python fast backend instead of leaving the experimental native runner active.
The native backend remains a development target until its state synchronization
and bus-write behavior are corrected.

Native bus faults now trigger the same automatic fallback, preventing an
experimental native session from continuing after it has corrupted the live
bus state.

## Resolved accelerated player path

The performance boundary above records the earlier experimental state and is
now superseded. The following fixes were completed and verified on 2026-08-03:

- The fast-runner stall signature now includes frame, master-clock, and PC
  progress, so standing still no longer switches to the slow full runner.
- Checkpoint repair clears stale object/sprite queues before rebuilding the
  sprite table. The visible list fell from 39 duplicate entries to 14 valid
  entries.
- GHZ waterfall and large/small flower animation art is reseeded into VRAM.
- `WaitForVBlank` now terminates the unused Python frame budget immediately.
- Duplicate synthetic VBlank execution and unsafe multi-instruction DBF loop
  skipping were removed. Only true DBF timing self-loops are collapsed.
- The native 68000 core gained the object-loader, animation, decompression,
  shift, bit-operation, MOVE, arithmetic, jump, and bus behavior encountered
  by the live GHZ path. Unsupported future instructions transfer cleanly to
  the Python core instead of freezing.
- Game logic executes natively by default. The short VBlank hardware handler
  remains on the Python VDP/Z80 reference model and is mirrored back into the
  native state afterward.
- Native and Python use the same approximate frame-cycle model and one cycle
  slice per frame, eliminating instruction-boundary drift on heavy
  decompression frames.
- Tk playback now keeps fractional wall-clock frame debt instead of rounding
  each tick independently, reuses its `ImageTk.PhotoImage`, and targets 60
  emulated FPS with 20 presentation FPS.

Differential verification passed for movement frames 1-360 and idle frames
through the former frame-462 fallback point. Each checked frame had identical
PC, SR, data/address registers, and all 64 KiB of WRAM. A 2,000-frame native
idle soak retained the native backend with no fallback at 407.64 CPU-only FPS.

The mixed render benchmark sustained 64.71 emulated FPS and 32.36 rendered
FPS before the final Tk pacing change. In the final untouched GUI run, the
monitor advanced from frame counter 713 to 1967 in 30 seconds. Accounting for
the monitor's master-clock divisor, that is approximately 59.6 emulated FPS.
The run remained at PC `$29AA`, `display=on`, and `faults=0`.

Final clean capture:
`[REDACTED_LOCAL_PATH]`.

Final workspace verification:

- Native libraries build cleanly.
- 162 emulator tests pass.
- The modified stock disassembly builds successfully.
- Prototype overlay and supplied prototype ROM remain byte-identical at SHA-1
  `0b38a66d5e2ffa2394fccb41e4871419cd0a077d`.
