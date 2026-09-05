# Full-ROM playability test

The internal emulator was tested with `roms/Sonic_The_Hedgehog_W_REV01_h3C.bin`.

Observed sequence:

1. ROM header validates successfully.
2. The 900-frame autoboot reaches `GM_Level` at frame 693.
3. The unmodified internal path stalls in the title-card handoff: Sonic remains uninitialized and only Object 34 title-card objects remain active.
4. Inspection showed the title-card positions had reached their target, but the PLC buffer remained pending.
5. The new `fast_forward_level_start` path drains the PLC, clears four title-card objects, runs Sonic's routine-0 initialization, and resumes the ROM object loop.
6. After 20 frames, Sonic is a live ROM Object 01 at GHZ start coordinates (`x=80`, `y=944`, routine `$02`), and real level objects (`$25`, `$26`) are active.

This proves the emulator can now reach a real ROM level-object state. It is not yet a claim of complete visual/gameplay fidelity: input, collision, rendering, and level progression still need direct play testing.

Input smoke test from the generated checkpoint:

- Holding Right for 30 emulator frames moved Sonic from `x=80` to `x=347`.
- Inertia reached `1267`; the runtime camera advanced to `x=182`.
- The checkpoint is available at `devkity/.sonickity/state/sonic1_playable_runtime.pkl`.
