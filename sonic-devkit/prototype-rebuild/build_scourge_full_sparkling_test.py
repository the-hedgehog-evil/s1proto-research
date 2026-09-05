#!/usr/bin/env python3
"""Build a full Scourge player-graphics port for the S1 prototype.

The prototype and SFACTOR share Sonic 1's version-1 mapping/DPLC formats and
the same player object field layout.  This builder keeps the prototype's
physics and Sparkling Zone assets, while moving Scourge's complete mapping,
DPLC, raw art, palette, and both animation tables into a 1 MiB expansion.

The prototype's normal and alternate Scourge animation tables use at most 24
decompressed tiles.  The original 23-tile DMA upload is enlarged to 24 tiles;
the separate 25-tile frame in SFACTOR is retained in the source data but is
not reachable from these two animation tables.
"""

from __future__ import annotations

import hashlib
import json
import struct
from pathlib import Path

from capstone import Cs, CS_ARCH_M68K, CS_MODE_M68K_000
from capstone.m68k_const import M68K_OP_BR_DISP


PROTO = Path("REDACTED_LOCAL_PATH")
SFACTOR = Path("REDACTED_LOCAL_PATH")
OUT = Path("REDACTED_LOCAL_PATH")
REPORT = OUT.with_suffix(".json")

PROTO_SHA1 = "0b38a66d5e2ffa2394fccb41e4871419cd0a077d"

# Expansion layout.  These are ROM addresses, not CPU RAM addresses.
MAP_OUT = 0x080000
DPLC_OUT = 0x082000
ANIM_DATA_OUT = 0x083000
ART_OUT = 0x084000
ANIM_CODE_OUT = 0x09A000
SPEED_CODE_OUT = 0x09B000
ANIM_WRAPPER_OUT = 0x09B100
ACTION_CODE_OUT = 0x09B200
AIR_CODE_OUT = 0x09B500
AIR2_CODE_OUT = 0x09B700
ROM_SIZE = 0x100000

# Keep the full Scourge graphics and movement tuning, but leave Sonic 1's
# normal action-input paths untouched until the base controller is stable.
# This is the recovery/default build requested for the current playtest.
NO_ABILITIES = True

SF_MAP = 0x04B538
SF_MAP_END = 0x04C59E
SF_DPLC = 0x04E2BA
SF_DPLC_END = 0x04EAB6
SF_ANIM_DATA = 0x021B1A
SF_ANIM_DATA_END = 0x021D62
SF_ANIM_CODE = 0x021914
SF_ANIM_CODE_END = 0x021B1A
SF_ART = 0x07B85C
SF_ART_END = 0x090E3C
# Character palette order follows the selector/map branches: Sonia, Silver,
# Scourge, Blaze.  Scourge is the third 16-color entry.
SF_PALETTE = 0x03923A

# Genesis colour words are in 0BGR order.  Keep the palette in the prototype's
# proven player slot, with the corrected Scourge colors. Keep the working
# SFACTOR animation art and change only its palette.
SCOURGE_PALETTE = (
    0x0000, 0x0000,  # transparent, black outline
    0x0460, 0x0680, 0x06A2, 0x04C6,  # teal and green fur
    0x0EEE, 0x0444, 0x0888, 0x0AAA,  # white and greys
    0x08AE, 0x0008, 0x046A, 0x000E,  # peach muzzle, dark red, red
    0x0EA6, 0x00CE,  # eye blue, yellow
)

# Scourge movement tuning is intentionally a custom three-phase design, with
# SFACTOR supplying animation/moveset reference material rather than a full
# one-to-one behavior port.
SCOURGE_WALK_MAX = 0x500
SCOURGE_WALK_ACC = 0x00C
SCOURGE_WALK_DEC = 0x028
SCOURGE_SPRINT_TRIGGER = 0x500
SCOURGE_SPRINT_MAX = 0xC00
SCOURGE_SPRINT_ACC = 0x020
SCOURGE_SPRINT_DEC = 0x020
SCOURGE_BOOST_TRIGGER = 0xC00
SCOURGE_BOOST_HOLD_FRAMES = 24
SCOURGE_BOOST_MAX = 0x1FFF
SCOURGE_BOOST_ACC = 0x030
SCOURGE_BOOST_DEC = 0x018
SCOURGE_ROLL_MAX = 0x1FFF
SCOURGE_ROLL_SLOPE_FORCE = 0x0080
SCOURGE_SPINDASH_BASE = 0x0A00
SCOURGE_PEELOUT_BASE = 0x0C00
SCOURGE_PEELOUT_MAX_CHARGE = 0x0C00
SCOURGE_JUMP_DASH_SPEED = 0x0A00
SCOURGE_DROP_DASH_SPEED = 0x0A00
SCOURGE_INSTA_SHIELD_FRAMES = 8
SCOURGE_AIR_ACTION_FRAMES = 6

# Backward-compatible aliases used by the report/tests for the first phase.
SCOURGE_SPEED_MAX = SCOURGE_WALK_MAX
SCOURGE_SPEED_ACC = SCOURGE_WALK_ACC
SCOURGE_SPEED_DEC = SCOURGE_WALK_DEC
SCOURGE_SPEED_TRIGGER = SCOURGE_SPRINT_TRIGGER
SCOURGE_SPEED_HOLD_FRAMES = SCOURGE_BOOST_HOLD_FRAMES
SCOURGE_OVERDRIVE_MAX = SCOURGE_BOOST_MAX

# These two bytes are unused in the prototype RAM map.  The level loader
# already clears both, so they are safe for a per-level speed stage/toggle.
SCOURGE_SPEED_TIMER = 0xF746
SCOURGE_OVERDRIVE_FLAG = 0xF748
SONIC_INERTIA_OFFSET = 0x0014
SONIC_ANIM_OFFSET = 0x001C
SONIC_STATUS_OFFSET = 0x0022
SONIC_ACTION_OFFSET = 0x0039
SONIC_ACTION_COUNTER_OFFSET = 0x003A
SONIC_LOCKTIME_OFFSET = 0x003E
SONIC_INVINCIBLE_RAM = 0xFE2D

def u16(data: bytes | bytearray, offset: int) -> int:
    return struct.unpack_from(">H", data, offset)[0]


def put_u16(rom: bytearray, offset: int, value: int) -> None:
    struct.pack_into(">H", rom, offset, value & 0xFFFF)


def put_u32(rom: bytearray, offset: int, value: int) -> None:
    struct.pack_into(">I", rom, offset, value & 0xFFFFFFFF)


def copy_region(
    rom: bytearray,
    source: bytes,
    source_offset: int,
    target: int,
    length: int,
    label: str,
    records: list[dict],
) -> None:
    replacement = source[source_offset : source_offset + length]
    if len(replacement) != length:
        raise RuntimeError(f"short source region for {label}")
    before = bytes(rom[target : target + length])
    if len(before) != length:
        raise RuntimeError(f"short output region for {label}")
    rom[target : target + length] = replacement
    records.append(
        {
            "label": label,
            "target": f"0x{target:06X}",
            "source": f"0x{source_offset:06X}",
            "length": length,
            "before_sha256": hashlib.sha256(before).hexdigest(),
            "after_sha256": hashlib.sha256(replacement).hexdigest(),
        }
    )


def patch_scourge_mapping_palette(
    rom: bytearray,
    target: int,
    frame_count: int,
    palette_line: int,
    records: list[dict],
) -> int:
    """Move every copied Scourge mapping piece to one isolated CRAM line."""

    palette_bits = (palette_line & 3) << 13
    pieces = 0
    for frame in range(frame_count):
        body = target + u16(rom, target + frame * 2)
        piece_count = rom[body]
        cursor = body + 1
        for _ in range(piece_count):
            tile_offset = cursor + 3
            before = u16(rom, tile_offset)
            if before & 0x6000:
                raise RuntimeError(
                    f"unexpected Scourge palette bits in mapping frame {frame}: 0x{before:04X}"
                )
            put_u16(rom, tile_offset, before | palette_bits)
            pieces += 1
            cursor += 5
    records.append(
        {
            "label": f"Scourge mappings use CRAM line {palette_line & 3}",
            "target": f"0x{target:06X}",
            "frames": frame_count,
            "pieces": pieces,
            "palette_line": palette_line & 3,
        }
    )
    return pieces


def put_palette(
    rom: bytearray,
    target: int,
    values: tuple[int, ...],
    label: str,
    records: list[dict],
) -> None:
    raw = b"".join(value.to_bytes(2, "big") for value in values)
    before = bytes(rom[target : target + len(raw)])
    if len(before) != len(raw):
        raise RuntimeError(f"short palette destination for {label}")
    rom[target : target + len(raw)] = raw
    records.append(
        {
            "label": label,
            "target": f"0x{target:06X}",
            "length": len(raw),
            "before": before.hex(),
            "after": raw.hex(),
        }
    )


def replace_bytes(
    rom: bytearray,
    target: int,
    expected: bytes,
    replacement: bytes,
    label: str,
    records: list[dict],
) -> None:
    before = bytes(rom[target : target + len(expected)])
    if before != expected:
        raise RuntimeError(
            f"{label}: expected {expected.hex()} at 0x{target:06X}, got {before.hex()}"
        )
    if len(replacement) != len(expected):
        raise RuntimeError(f"{label}: replacement length mismatch")
    rom[target : target + len(expected)] = replacement
    records.append(
        {
            "label": label,
            "target": f"0x{target:06X}",
            "length": len(replacement),
            "before": before.hex(),
            "after": replacement.hex(),
        }
    )


def _emit_jmp(code: bytearray, address: int) -> None:
    code.extend(b"\x4E\xF9" + address.to_bytes(4, "big"))


def _emit_branch(code: bytearray, opcode: int, label: str, fixups: list[tuple[int, str]]) -> None:
    fixups.append((len(code), label))
    code.extend(opcode.to_bytes(2, "big") + b"\x00\x00")


def _resolve_word_branches(
    code: bytearray,
    base: int,
    labels: dict[str, int],
    fixups: list[tuple[int, str]],
) -> None:
    for offset, label in fixups:
        if label not in labels:
            raise RuntimeError(f"missing Scourge hook label: {label}")
        # 68000 Bcc.W displacements are relative to the word after the
        # opcode (PC + 2), even though the instruction itself is four bytes.
        displacement = base + labels[label] - (base + offset + 2)
        if not -32768 <= displacement <= 32767:
            raise RuntimeError(f"Scourge hook branch out of range: {label}")
        struct.pack_into(">h", code, offset + 2, displacement)


def build_scourge_speed_hook(base: int) -> bytearray:
    """Build the staged cap hook that replaces Sonic_Move's RAM loads.

    The original routine expects d6/d5/d4 to contain the max speed,
    acceleration, and reversal braking values.  The hook supplies those
    values, tracks time spent at the normal cap, and raises d6 gradually once
    the hold threshold is met.  It jumps back after the three original loads
    so the rest of the prototype movement routine remains intact.
    """

    code = bytearray()
    labels: dict[str, int] = {}
    fixups: list[tuple[int, str]] = []

    def label(name: str) -> None:
        labels[name] = len(code)

    # Preserve the live RAM values so speed shoes and future power-ups can
    # still alter acceleration/braking without bypassing this hook.
    code.extend(b"\x3C\x38" + 0xF760.to_bytes(2, "big"))  # move.w (v_sonspeedmax).w,d6
    code.extend(b"\x3A\x38" + 0xF762.to_bytes(2, "big"))  # move.w (v_sonspeedacc).w,d5
    code.extend(b"\x38\x38" + 0xF764.to_bytes(2, "big"))  # move.w (v_sonspeeddec).w,d4
    code.extend(b"\x30\x28" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))  # move.w obInertia(a0),d0
    code.extend(b"\x4A\x40")  # tst.w d0
    _emit_branch(code, 0x6600, "have_inertia", fixups)  # bne.w
    _emit_jmp(code, 0)  # reset, fixed after labels are known
    reset_jump = len(code) - 4

    label("have_inertia")
    _emit_branch(code, 0x6A00, "absolute_inertia", fixups)  # bpl.w
    code.extend(b"\x44\x40")  # neg.w d0

    label("absolute_inertia")
    code.extend(b"\x0C\x40" + SCOURGE_SPEED_TRIGGER.to_bytes(2, "big"))  # cmpi.w #trigger,d0
    _emit_branch(code, 0x6500, "reset", fixups)  # bcs.w
    code.extend(b"\x72\x00")  # moveq #0,d1
    code.extend(b"\x12\x38" + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))  # move.b timer,d1
    code.extend(b"\x0C\x01" + SCOURGE_SPEED_HOLD_FRAMES.to_bytes(2, "big"))  # cmpi.b #hold,d1
    _emit_branch(code, 0x6500, "build_hold", fixups)  # bcs.w

    # The hold threshold has been met.  Turn on the animation wrapper and
    # scale the cap by 0x10 per held frame until the overdrive ceiling.
    code.extend(
        b"\x11\xFC\x00\x01" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big")
    )  # move.b #1,flag
    code.extend(b"\x04\x41" + SCOURGE_SPEED_HOLD_FRAMES.to_bytes(2, "big"))  # subi.w #hold,d1
    code.extend(b"\xE9\x49")  # lsl.w #4,d1
    code.extend(b"\x06\x41" + SCOURGE_SPEED_MAX.to_bytes(2, "big"))  # addi.w #base,d1
    code.extend(b"\x0C\x41" + SCOURGE_OVERDRIVE_MAX.to_bytes(2, "big"))  # cmpi.w #max,d1
    _emit_branch(code, 0x6300, "cap_is_bounded", fixups)  # bls.w
    code.extend(b"\x32\x3C" + SCOURGE_OVERDRIVE_MAX.to_bytes(2, "big"))  # move.w #max,d1
    label("cap_is_bounded")
    code.extend(b"\x3C\x01")  # move.w d1,d6
    _emit_jmp(code, 0)  # continue, fixed after labels are known
    continue_jump_overdrive = len(code) - 4

    # Still building toward the hold threshold.
    label("build_hold")
    code.extend(b"\x52\x38" + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))  # addq.b #1,timer
    code.extend(b"\x11\xFC\x00\x00" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # clear flag
    _emit_jmp(code, 0)  # continue, fixed after labels are known
    continue_jump_build = len(code) - 4

    label("reset")
    code.extend(b"\x11\xFC\x00\x00" + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))  # clear timer
    code.extend(b"\x11\xFC\x00\x00" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # clear flag
    label("continue")
    _emit_jmp(code, 0x0000E9EC)

    labels["reset_jump_target"] = len(code)
    # The first zero-address JMP is the only forward absolute jump whose
    # location is not represented by the branch fixup list.
    code[reset_jump : reset_jump + 4] = (base + labels["reset"]).to_bytes(4, "big")
    code[continue_jump_overdrive : continue_jump_overdrive + 4] = (
        base + labels["continue"]
    ).to_bytes(4, "big")
    code[continue_jump_build : continue_jump_build + 4] = (
        base + labels["continue"]
    ).to_bytes(4, "big")
    _resolve_word_branches(code, base, labels, fixups)
    return code


def build_scourge_speed_hook_phases(base: int) -> bytearray:
    """Build Scourge's custom walk -> sprint -> boost movement stages."""

    code = bytearray()
    labels: dict[str, int] = {}
    fixups: list[tuple[int, str]] = []

    def label(name: str) -> None:
        labels[name] = len(code)

    # Read inertia first.  The three phase constants below are deliberately
    # custom; SFACTOR only supplies the animation/moveset reference material.
    code.extend(b"\x30\x28" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))  # move.w obInertia(a0),d0
    code.extend(b"\x4A\x40")  # tst.w d0
    _emit_branch(code, 0x6600, "have_inertia", fixups)  # bne.w
    _emit_jmp(code, 0)  # walk, fixed after labels are known
    walk_zero_jump = len(code) - 4

    label("have_inertia")
    _emit_branch(code, 0x6A00, "absolute_inertia", fixups)  # bpl.w
    code.extend(b"\x44\x40")  # neg.w d0

    label("absolute_inertia")
    code.extend(b"\x0C\x40" + SCOURGE_SPRINT_TRIGGER.to_bytes(2, "big"))  # cmpi.w #sprint,d0
    _emit_branch(code, 0x6500, "walk", fixups)  # bcs.w
    code.extend(b"\x0C\x40" + SCOURGE_BOOST_TRIGGER.to_bytes(2, "big"))  # cmpi.w #boost,d0
    _emit_branch(code, 0x6500, "sprint", fixups)  # bcs.w

    # Reaching the sprint ceiling starts a short charge window.  The boost
    # opens only after the player holds that speed, rather than snapping on at
    # the first sprint frame.
    code.extend(b"\x72\x00")  # moveq #0,d1
    code.extend(b"\x12\x38" + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))  # move.b timer,d1
    code.extend(b"\x0C\x01" + SCOURGE_BOOST_HOLD_FRAMES.to_bytes(2, "big"))  # cmpi.b #hold,d1
    _emit_branch(code, 0x6500, "boost_charge", fixups)  # bcs.w
    _emit_jmp(code, 0)  # boost, fixed after labels are known
    boost_jump = len(code) - 4

    label("boost_charge")
    code.extend(b"\x52\x38" + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))  # addq.b #1,timer
    code.extend(b"\x11\xFC\x00\x01" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # phase 2
    _emit_jmp(code, 0)  # sprint, fixed after labels are known
    sprint_jump = len(code) - 4

    label("walk")
    code.extend(b"\x11\xFC\x00\x00" + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))  # clear charge timer
    code.extend(b"\x11\xFC\x00\x00" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # phase 1
    code.extend(b"\x3C\x3C" + SCOURGE_WALK_MAX.to_bytes(2, "big"))  # move.w #walkmax,d6
    code.extend(b"\x3A\x3C" + SCOURGE_WALK_ACC.to_bytes(2, "big"))  # move.w #walkacc,d5
    code.extend(b"\x38\x3C" + SCOURGE_WALK_DEC.to_bytes(2, "big"))  # move.w #walkdec,d4
    _emit_jmp(code, 0x0000E9EC)

    label("sprint")
    code.extend(b"\x11\xFC\x00\x01" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # phase 2
    code.extend(b"\x3C\x3C" + SCOURGE_SPRINT_MAX.to_bytes(2, "big"))  # move.w #sprintmax,d6
    code.extend(b"\x3A\x3C" + SCOURGE_SPRINT_ACC.to_bytes(2, "big"))  # move.w #sprintacc,d5
    code.extend(b"\x38\x3C" + SCOURGE_SPRINT_DEC.to_bytes(2, "big"))  # move.w #sprintdec,d4
    _emit_jmp(code, 0x0000E9EC)

    label("boost")
    code.extend(b"\x11\xFC\x00\x02" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # phase 3
    code.extend(b"\x3C\x3C" + SCOURGE_BOOST_MAX.to_bytes(2, "big"))  # move.w #boostmax,d6
    code.extend(b"\x3A\x3C" + SCOURGE_BOOST_ACC.to_bytes(2, "big"))  # move.w #boostacc,d5
    code.extend(b"\x38\x3C" + SCOURGE_BOOST_DEC.to_bytes(2, "big"))  # move.w #boostdec,d4
    _emit_jmp(code, 0x0000E9EC)

    code[walk_zero_jump : walk_zero_jump + 4] = (base + labels["walk"]).to_bytes(4, "big")
    code[boost_jump : boost_jump + 4] = (base + labels["boost"]).to_bytes(4, "big")
    code[sprint_jump : sprint_jump + 4] = (base + labels["sprint"]).to_bytes(4, "big")
    _resolve_word_branches(code, base, labels, fixups)
    return code


def build_scourge_animation_wrapper_phases(base: int) -> bytearray:
    """Keep SFACTOR frames but give Scourge a custom phase policy."""

    code = bytearray()
    fixups: list[tuple[int, str]] = []
    labels: dict[str, int] = {}

    code.extend(b"\x10\x28" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))  # move.b action,d0
    code.extend(b"\x4A\x00")
    _emit_branch(code, 0x6700, "status_check", fixups)
    code.extend(b"\x0C\x00\x00\x01")
    _emit_branch(code, 0x6700, "spin_action", fixups)
    code.extend(b"\x0C\x00\x00\x02")
    _emit_branch(code, 0x6700, "peel_action", fixups)
    code.extend(b"\x0C\x00\x00\x06")
    _emit_branch(code, 0x6700, "peel_action", fixups)

    labels["status_check"] = len(code)
    # Airborne and rolling states own their own animation.  Phase forcing is
    # only for grounded running, so the boost does not erase the roll/jump
    # visuals that will be extended by later powers.
    code.extend(b"\x08\x28\x00\x01\x00\x22")  # btst #1,obStatus(a0)
    _emit_branch(code, 0x6600, "normal", fixups)  # bne.w (airborne)
    code.extend(b"\x08\x28\x00\x02\x00\x22")  # btst #2,obStatus(a0)
    _emit_branch(code, 0x6600, "normal", fixups)  # bne.w (rolling)
    code.extend(b"\x10\x38" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # move.b phase,d0
    code.extend(b"\x4A\x00")  # tst.b d0
    _emit_branch(code, 0x6700, "normal", fixups)  # beq.w (walk)
    code.extend(b"\x0C\x00\x00\x02")  # cmpi.b #2,d0
    _emit_branch(code, 0x6700, "boost", fixups)  # beq.w (boost)
    code.extend(b"\x11\x7C\x00\x01" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))  # sprint animation ID 1
    _emit_jmp(code, ANIM_CODE_OUT)

    labels["spin_action"] = len(code)
    code.extend(b"\x11\x7C\x00\x02" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))
    _emit_jmp(code, ANIM_CODE_OUT)

    labels["peel_action"] = len(code)
    code.extend(b"\x11\x7C\x00\x0C" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))
    _emit_jmp(code, ANIM_CODE_OUT)

    labels["boost"] = len(code)
    code.extend(b"\x11\x7C\x00\x0C" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))  # SFACTOR figure-eight slot
    _emit_jmp(code, ANIM_CODE_OUT)

    labels["normal"] = len(code)
    _emit_jmp(code, ANIM_CODE_OUT)
    _resolve_word_branches(code, base, labels, fixups)
    return code


def build_scourge_action_hook(base: int) -> bytearray:
    """Build grounded spin-dash/Peel Out charge and launch handling."""

    code = bytearray()
    labels: dict[str, int] = {}
    fixups: list[tuple[int, str]] = []

    def label(name: str) -> None:
        labels[name] = len(code)

    # The hook replaces Sonic_Jump's input preamble.  It returns normally for
    # charge/launch actions and jumps to the original branch when a standard
    # jump should proceed.
    code.extend(b"\x10\x28" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))  # move.b action,d0
    code.extend(b"\x4A\x00")  # tst.b d0
    _emit_branch(code, 0x6700, "ground_check", fixups)  # beq.w
    code.extend(b"\x0C\x00\x00\x01")  # cmpi.b #1,d0
    _emit_branch(code, 0x6700, "spin_charge", fixups)
    code.extend(b"\x0C\x00\x00\x02")  # cmpi.b #2,d0
    _emit_branch(code, 0x6700, "peel_charge", fixups)
    # Drop-dash/air-action states are cleared when the player is grounded.
    code.extend(b"\x11\x7C\x00\x00" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))

    label("ground_check")
    code.extend(b"\x08\x28\x00\x01" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))  # btst #1,status
    _emit_branch(code, 0x6600, "normal_input", fixups)  # airborne
    code.extend(bytes.fromhex("1038F602"))  # move.b held,d0
    code.extend(bytes.fromhex("1238F603"))  # move.b pressed,d1
    code.extend(bytes.fromhex("02010070"))  # andi.b #btnABC,d1
    code.extend(b"\x4A\x01")  # tst.b d1
    _emit_branch(code, 0x6700, "normal_input", fixups)
    # A moving jump button arms drop dash; only a stationary Down/Up press
    # starts a grounded charge action.
    code.extend(b"\x4A\x68" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))  # tst.w inertia
    _emit_branch(code, 0x6600, "arm_dropdash", fixups)
    code.extend(bytes.fromhex("08000001"))  # btst #bitDn,d0
    _emit_branch(code, 0x6600, "start_spin", fixups)
    code.extend(bytes.fromhex("08000000"))  # btst #bitUp,d0
    _emit_branch(code, 0x6600, "start_peel", fixups)
    label("arm_dropdash")
    # A normal jump arms the drop dash if the button remains held in air.
    code.extend(b"\x11\x7C\x00\x03" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))

    label("normal_input")
    code.extend(bytes.fromhex("1038F603"))  # move.b pressed,d0
    code.extend(bytes.fromhex("02000070"))  # andi.b #btnABC,d0
    _emit_jmp(code, 0x0000EEB4)

    label("start_spin")
    code.extend(b"\x11\x7C\x00\x01" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x42\x68" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x08\xE8\x00\x02" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))  # bset rolling
    code.extend(b"\x11\x7C\x00\x0E\x00\x16")  # ball height
    code.extend(b"\x11\x7C\x00\x07\x00\x17")  # ball width
    code.extend(b"\x11\x7C\x00\x02" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x5A\x68\x00\x0C")  # addq.w #5,obY
    code.extend(b"\x31\x7C\x00\x00" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C\x00\x01" + SONIC_LOCKTIME_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x4E\x75")

    label("start_peel")
    code.extend(b"\x11\x7C\x00\x02" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x42\x68" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x11\x7C\x00\x0C" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C\x00\x00" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C\x00\x01" + SONIC_LOCKTIME_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x4E\x75")

    label("spin_charge")
    code.extend(b"\x08\x28\x00\x01" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))
    _emit_branch(code, 0x6600, "action_return", fixups)
    code.extend(b"\x31\x7C\x00\x00" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C\x00\x00\x00\x10")  # clear obVelX
    code.extend(b"\x31\x7C\x00\x01" + SONIC_LOCKTIME_OFFSET.to_bytes(2, "big"))
    code.extend(bytes.fromhex("1038F602"))
    code.extend(bytes.fromhex("08000001"))
    _emit_branch(code, 0x6700, "spin_launch", fixups)
    code.extend(bytes.fromhex("1038F603"))
    code.extend(bytes.fromhex("02000070"))
    code.extend(b"\x4A\x00")
    _emit_branch(code, 0x6700, "action_return", fixups)
    code.extend(b"\x32\x28" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x06\x41\x02\x00")
    code.extend(b"\x0C\x41\x08\x00")
    _emit_branch(code, 0x6300, "spin_store", fixups)
    code.extend(b"\x32\x3C\x08\x00")
    label("spin_store")
    code.extend(b"\x31\x41" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    _emit_jmp(code, 0)  # action_return
    spin_return_jump = len(code) - 4

    label("spin_launch")
    code.extend(b"\x11\x7C\x00\x00" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x32\x28" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x06\x41" + SCOURGE_SPINDASH_BASE.to_bytes(2, "big"))
    code.extend(b"\x31\x41" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x08\x28\x00\x00" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))
    _emit_branch(code, 0x6700, "spin_launch_done", fixups)
    code.extend(b"\x44\x68" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    label("spin_launch_done")
    code.extend(b"\x31\x7C\x00\x01" + SONIC_LOCKTIME_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x4E\x75")

    label("peel_charge")
    code.extend(b"\x08\x28\x00\x01" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))
    _emit_branch(code, 0x6600, "action_return", fixups)
    code.extend(b"\x31\x7C\x00\x00" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C\x00\x00\x00\x10")
    code.extend(b"\x31\x7C\x00\x01" + SONIC_LOCKTIME_OFFSET.to_bytes(2, "big"))
    code.extend(bytes.fromhex("1038F602"))
    code.extend(bytes.fromhex("08000000"))
    _emit_branch(code, 0x6700, "peel_launch", fixups)
    code.extend(bytes.fromhex("1038F603"))
    code.extend(bytes.fromhex("02000070"))
    code.extend(b"\x4A\x00")
    _emit_branch(code, 0x6700, "action_return", fixups)
    code.extend(b"\x32\x28" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x06\x41\x02\x00")
    code.extend(b"\x0C\x41" + SCOURGE_PEELOUT_MAX_CHARGE.to_bytes(2, "big"))
    _emit_branch(code, 0x6300, "peel_store", fixups)
    code.extend(b"\x32\x3C" + SCOURGE_PEELOUT_MAX_CHARGE.to_bytes(2, "big"))
    label("peel_store")
    code.extend(b"\x31\x41" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    _emit_jmp(code, 0)
    peel_return_jump = len(code) - 4

    label("peel_launch")
    code.extend(b"\x32\x28" + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x0C\x41" + SCOURGE_PEELOUT_MAX_CHARGE.to_bytes(2, "big"))
    _emit_branch(code, 0x6500, "peel_partial", fixups)
    code.extend(b"\x11\xFC" + SCOURGE_BOOST_HOLD_FRAMES.to_bytes(2, "big") + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))
    code.extend(b"\x11\xFC\x00\x02" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))
    _emit_jmp(code, 0)  # replaced below with shared launch
    full_peel_launch_jump = len(code) - 4

    label("peel_partial")
    code.extend(b"\x11\xFC\x00\x00" + SCOURGE_SPEED_TIMER.to_bytes(2, "big"))
    code.extend(b"\x11\xFC\x00\x01" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))
    label("peel_launch_common")
    code.extend(b"\x06\x41" + SCOURGE_PEELOUT_BASE.to_bytes(2, "big"))
    code.extend(b"\x31\x41" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x08\x28\x00\x00" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))
    _emit_branch(code, 0x6700, "peel_direction_done", fixups)
    code.extend(b"\x44\x68" + SONIC_INERTIA_OFFSET.to_bytes(2, "big"))
    label("peel_direction_done")
    code.extend(b"\x11\x7C\x00\x06" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))  # launch display state
    code.extend(b"\x31\x7C\x00\x04" + SONIC_LOCKTIME_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x4E\x75")

    label("action_return")
    code.extend(b"\x4E\x75")

    code[spin_return_jump : spin_return_jump + 4] = (base + labels["action_return"]).to_bytes(4, "big")
    code[peel_return_jump : peel_return_jump + 4] = (base + labels["action_return"]).to_bytes(4, "big")
    code[full_peel_launch_jump : full_peel_launch_jump + 4] = (base + labels["peel_launch_common"]).to_bytes(4, "big")
    _resolve_word_branches(code, base, labels, fixups)
    return code


def build_scourge_air_hook(base: int, continuation: int) -> bytearray:
    """Build drop dash, jump dash, and insta-shield air actions."""

    code = bytearray()
    labels: dict[str, int] = {}
    fixups: list[tuple[int, str]] = []

    def label(name: str) -> None:
        labels[name] = len(code)

    # Preserve the prototype's jump-height and steering behavior first, then
    # apply Scourge's action so a dash cannot be clamped back to Sonic's cap.
    code.extend(b"\x4E\xB9\x00\x00\xEF\x58")  # jsr Sonic_JumpHeight
    code.extend(b"\x4E\xB9\x00\x00\xED\x3E")  # jsr Sonic_JumpDirection
    code.extend(bytes.fromhex("1038F603"))  # move.b pressed,d0
    code.extend(bytes.fromhex("02000070"))
    code.extend(b"\x4A\x00")
    _emit_branch(code, 0x6700, "check_dropdash", fixups)
    code.extend(bytes.fromhex("1238F602"))  # move.b held,d1
    code.extend(bytes.fromhex("08010000"))  # btst #up,d1
    _emit_branch(code, 0x6600, "start_insta", fixups)

    # Airborne jump press without Up becomes the forward jump dash.
    code.extend(b"\x11\x7C\x00\x05" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x3C\x3C" + SCOURGE_JUMP_DASH_SPEED.to_bytes(2, "big"))
    code.extend(bytes.fromhex("08010002"))  # left held
    _emit_branch(code, 0x6600, "dash_left", fixups)
    code.extend(bytes.fromhex("08010003"))  # right held
    _emit_branch(code, 0x6600, "dash_right", fixups)
    code.extend(b"\x08\x28\x00\x00" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))  # facing left?
    _emit_branch(code, 0x6600, "dash_left", fixups)
    _emit_jmp(code, 0)  # dash right
    dash_right_fallback = len(code) - 4

    label("dash_right")
    code.extend(b"\x31\x46\x00\x10")  # move.w d6,obVelX (d6=speed)
    code.extend(b"\x31\x46\x00\x14")  # move.w d6,obInertia
    _emit_jmp(code, 0)  # finish dash
    dash_finish_right = len(code) - 4

    label("dash_left")
    code.extend(b"\x44\x46")  # neg.w d6
    code.extend(b"\x31\x46\x00\x10")
    code.extend(b"\x31\x46\x00\x14")

    label("dash_finish")
    code.extend(b"\x11\x7C\x00\x02" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C" + SCOURGE_AIR_ACTION_FRAMES.to_bytes(2, "big") + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    _emit_jmp(code, 0)  # continuation
    dash_finish_jump = len(code) - 4

    label("start_insta")
    code.extend(b"\x11\x7C\x00\x04" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C" + SCOURGE_INSTA_SHIELD_FRAMES.to_bytes(2, "big") + SONIC_ACTION_COUNTER_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x11\xFC\x00\x01" + SONIC_INVINCIBLE_RAM.to_bytes(2, "big"))
    code.extend(b"\x31\x7C\x00\x08\x00\x32")  # invtime(a0)=8
    _emit_jmp(code, 0)  # continuation
    insta_finish_jump = len(code) - 4

    label("check_dropdash")
    code.extend(b"\x10\x28" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x0C\x00\x00\x03")
    _emit_branch(code, 0x6700, "dropdash_state", fixups)
    _emit_jmp(code, 0)  # continuation
    normal_finish_jump = len(code) - 4

    label("dropdash_state")
    code.extend(bytes.fromhex("1238F602"))
    code.extend(bytes.fromhex("02010070"))
    _emit_branch(code, 0x6600, "air_continuation", fixups)  # still holding jump
    code.extend(b"\x11\x7C\x00\x00" + SONIC_ACTION_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x08\x28\x00\x02" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x11\x7C\x00\x02" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))
    code.extend(b"\x31\x7C\x06\x00\x00\x12")  # downward launch
    code.extend(b"\x3C\x3C" + SCOURGE_DROP_DASH_SPEED.to_bytes(2, "big"))
    code.extend(b"\x08\x28\x00\x00" + SONIC_STATUS_OFFSET.to_bytes(2, "big"))
    _emit_branch(code, 0x6700, "drop_right", fixups)
    code.extend(b"\x44\x46")
    label("drop_right")
    code.extend(b"\x31\x46\x00\x14")
    label("air_continuation")
    _emit_jmp(code, continuation)

    label("continuation")
    _emit_jmp(code, continuation)
    code[dash_right_fallback : dash_right_fallback + 4] = (base + labels["dash_right"]).to_bytes(4, "big")
    code[dash_finish_right : dash_finish_right + 4] = (base + labels["dash_finish"]).to_bytes(4, "big")
    code[dash_finish_jump : dash_finish_jump + 4] = (base + labels["continuation"]).to_bytes(4, "big")
    code[insta_finish_jump : insta_finish_jump + 4] = (base + labels["continuation"]).to_bytes(4, "big")
    code[normal_finish_jump : normal_finish_jump + 4] = (base + labels["continuation"]).to_bytes(4, "big")
    _resolve_word_branches(code, base, labels, fixups)
    return code


def build_scourge_animation_wrapper(base: int) -> bytearray:
    """Force SFACTOR animation $0C while the speed hook reports overdrive."""

    code = bytearray()
    fixups: list[tuple[int, str]] = []
    labels: dict[str, int] = {}

    code.extend(b"\x4A\x38" + SCOURGE_OVERDRIVE_FLAG.to_bytes(2, "big"))  # tst.b flag
    _emit_branch(code, 0x6700, "normal", fixups)  # beq.w
    code.extend(b"\x11\x7C\x00\x0C" + SONIC_ANIM_OFFSET.to_bytes(2, "big"))  # move.b #$0C,obAnim(a0)
    labels["normal"] = len(code)
    _emit_jmp(code, ANIM_CODE_OUT)
    _resolve_word_branches(code, base, labels, fixups)
    return code


def dplc_stats(source: bytes, base: int, count: int) -> dict:
    pointers = [u16(source, base + index * 2) + base for index in range(count)]
    max_dest = 0
    max_source_end = 0
    max_dest_frame = 0
    for frame, pointer in enumerate(pointers):
        entries = source[pointer]
        cursor = pointer + 1
        destination_tiles = 0
        source_end = 0
        for _ in range(entries):
            word = u16(source, cursor)
            cursor += 2
            tile_count = ((word >> 12) & 0xF) + 1
            source_tile = word & 0x0FFF
            destination_tiles += tile_count
            source_end = max(source_end, source_tile + tile_count)
        if destination_tiles > max_dest:
            max_dest = destination_tiles
            max_dest_frame = frame
        max_source_end = max(max_source_end, source_end)
    return {
        "frames": count,
        "max_destination_tiles": max_dest,
        "max_destination_frame": max_dest_frame,
        "max_source_tile_end": max_source_end,
        "max_source_bytes": max_source_end * 32,
    }


def relocate_animation_code(source: bytes, target: int) -> bytearray:
    """Relocate SFACTOR's Sonic_Animate while fixing internal branches/data LEAs."""

    start = SF_ANIM_CODE
    end = SF_ANIM_CODE_END
    code = bytearray(source[start:end])
    data_start = SF_ANIM_DATA
    data_end = SF_ANIM_DATA_END
    md = Cs(CS_ARCH_M68K, CS_MODE_M68K_000)
    md.detail = True
    instructions = list(md.disasm(bytes(code), start))
    if not instructions or instructions[-1].address + instructions[-1].size != end:
        raise RuntimeError("Capstone did not cover the complete Sonic_Animate routine")

    branch_count = 0
    data_lea_count = 0
    for insn in instructions:
        relative = insn.address - start
        raw = insn.bytes

        if insn.mnemonic.startswith("b") and insn.operands and insn.operands[0].type == M68K_OP_BR_DISP:
            displacement = insn.operands[0].br_disp
            old_base = insn.address + (2 if displacement.disp_size == 1 else 4)
            old_target = old_base + displacement.disp
            if start <= old_target < end:
                new_address = target + relative
                new_target = target + (old_target - start)
                new_base = new_address + (2 if displacement.disp_size == 1 else 4)
                new_disp = new_target - new_base
                if displacement.disp_size == 1:
                    if not -128 <= new_disp <= 127:
                        raise RuntimeError(f"relocated byte branch out of range at 0x{insn.address:X}")
                    code[relative + 1] = new_disp & 0xFF
                elif displacement.disp_size == 2:
                    if not -32768 <= new_disp <= 32767:
                        raise RuntimeError(f"relocated word branch out of range at 0x{insn.address:X}")
                    struct.pack_into(">h", code, relative + 2, new_disp)
                else:
                    raise RuntimeError(f"unexpected branch size at 0x{insn.address:X}")
                branch_count += 1

        # All absolute-long LEAs in this routine point either into its two
        # animation tables or nowhere else.  Relocate table/data targets while
        # leaving the opcode and register untouched.
        if raw[:2] == b"\x43\xF9" and len(raw) == 6:
            old_target = int.from_bytes(raw[2:6], "big")
            if data_start <= old_target < data_end:
                new_target = ANIM_DATA_OUT + (old_target - data_start)
                code[relative + 2 : relative + 6] = new_target.to_bytes(4, "big")
                data_lea_count += 1

    if branch_count < 30 or data_lea_count < 10:
        raise RuntimeError(
            f"unexpected Sonic_Animate relocation counts: branches={branch_count}, data_leas={data_lea_count}"
        )
    return code


def checksum(rom: bytes) -> int:
    total = 0
    for offset in range(0x200, len(rom), 2):
        total = (total + int.from_bytes(rom[offset : offset + 2].ljust(2, b"\0"), "big")) & 0xFFFF
    return total


def main() -> None:
    original = PROTO.read_bytes()
    sfactor = SFACTOR.read_bytes()
    actual_proto_sha1 = hashlib.sha1(original).hexdigest()
    if actual_proto_sha1 != PROTO_SHA1:
        raise RuntimeError(f"unexpected prototype input SHA-1: {actual_proto_sha1}")
    if len(original) != 0x80000 or len(sfactor) < SF_ART_END:
        raise RuntimeError("unexpected input ROM size")

    rom = bytearray(original)
    rom.extend(b"\xFF" * (ROM_SIZE - len(rom)))
    records: list[dict] = []

    map_length = SF_MAP_END - SF_MAP
    dplc_length = SF_DPLC_END - SF_DPLC
    anim_data_length = SF_ANIM_DATA_END - SF_ANIM_DATA
    art_length = SF_ART_END - SF_ART

    copy_region(rom, sfactor, SF_MAP, MAP_OUT, map_length, "complete Scourge mappings", records)
    copy_region(rom, sfactor, SF_DPLC, DPLC_OUT, dplc_length, "complete Scourge DPLC table", records)
    copy_region(rom, sfactor, SF_ANIM_DATA, ANIM_DATA_OUT, anim_data_length, "regular and alternate Scourge animation tables", records)
    copy_region(rom, sfactor, SF_ART, ART_OUT, art_length, "complete Scourge raw art", records)

    palette_bytes = b"".join(value.to_bytes(2, "big") for value in SCOURGE_PALETTE)
    put_palette(
        rom,
        0x001CBC,
        SCOURGE_PALETTE,
        "Scourge palette in the proven player palette slot",
        records,
    )

    # The prototype initializes these values in Sonic_Main and restores them
    # when speed shoes expire. Keep both sites synchronized.
    speed_sites = (
        (0x0E860, "Scourge movement speed cap", 0x0600, SCOURGE_SPEED_MAX, 0xF760),
        (0x0E866, "Scourge movement acceleration", 0x000C, SCOURGE_SPEED_ACC, 0xF762),
        (0x0E86C, "Scourge movement reversal braking", 0x0040, SCOURGE_SPEED_DEC, 0xF764),
        (0x0E92E, "Scourge movement speed cap restore", 0x0600, SCOURGE_SPEED_MAX, 0xF760),
        (0x0E934, "Scourge movement acceleration restore", 0x000C, SCOURGE_SPEED_ACC, 0xF762),
        (0x0E93A, "Scourge movement reversal braking restore", 0x0040, SCOURGE_SPEED_DEC, 0xF764),
    )
    for target, label, old_value, new_value, ram_address in speed_sites:
        replace_bytes(
            rom,
            target,
            b"\x31\xFC" + old_value.to_bytes(2, "big") + ram_address.to_bytes(2, "big"),
            b"\x31\xFC" + new_value.to_bytes(2, "big") + ram_address.to_bytes(2, "big"),
            label,
            records,
        )

    # Replace Sonic_Move's three initial RAM loads with a staged-cap hook.
    # The hook reloads d6/d5/d4 itself and jumps back to the first instruction
    # after the overwritten loads, leaving the prototype movement logic intact.
    speed_hook = build_scourge_speed_hook_phases(SPEED_CODE_OUT)
    rom[SPEED_CODE_OUT : SPEED_CODE_OUT + len(speed_hook)] = speed_hook
    replace_bytes(
        rom,
        0x0E9E0,
        b"\x3C\x38\xF7\x60\x3A\x38\xF7\x62\x38\x38\xF7\x64",
        b"\x4E\xF9" + SPEED_CODE_OUT.to_bytes(4, "big") + b"\x4E\x71" * 3,
        "staged Scourge speed-cap hook",
        records,
    )
    records.append(
        {
            "label": "staged speed-cap hook body",
            "target": f"0x{SPEED_CODE_OUT:06X}",
            "length": len(speed_hook),
            "base_cap": SCOURGE_SPEED_MAX,
            "hold_frames": SCOURGE_SPEED_HOLD_FRAMES,
            "overdrive_cap": SCOURGE_OVERDRIVE_MAX,
            "phases": {
                "walk": {"max": SCOURGE_WALK_MAX, "acceleration": SCOURGE_WALK_ACC, "braking": SCOURGE_WALK_DEC},
                "sprint": {"trigger": SCOURGE_SPRINT_TRIGGER, "max": SCOURGE_SPRINT_MAX, "acceleration": SCOURGE_SPRINT_ACC, "braking": SCOURGE_SPRINT_DEC},
                "boost": {"trigger": SCOURGE_BOOST_TRIGGER, "hold_frames": SCOURGE_BOOST_HOLD_FRAMES, "max": SCOURGE_BOOST_MAX, "acceleration": SCOURGE_BOOST_ACC, "braking": SCOURGE_BOOST_DEC},
            },
        }
    )

    # Rolling gets a high practical ceiling of its own, while the normal
    # slope-repel force is increased so downhill spins gather and retain the
    # extra weight the character is meant to have.
    replace_bytes(
        rom,
        0x0EC62,
        b"\x3C\x38\xF7\x60\xE3\x46",
        b"\x3C\x3C" + SCOURGE_ROLL_MAX.to_bytes(2, "big") + b"\x4E\x71",
        "Scourge rolling high-speed ceiling",
        records,
    )
    replace_bytes(
        rom,
        0x0EFD6,
        b"\xC1\xFC\x00\x50",
        b"\xC1\xFC" + SCOURGE_ROLL_SLOPE_FORCE.to_bytes(2, "big"),
        "Scourge heavier downhill roll force",
        records,
    )

    # The no-ability recovery build deliberately leaves Sonic 1's grounded
    # jump-input preamble and both airborne action entries unmodified.  This
    # preserves the full Scourge art and the tuned base movement above while
    # removing the custom lock-on/action behavior that corrupted playtests.
    action_hook = bytearray()
    air_hook = bytearray()
    air2_hook = bytearray()
    if not NO_ABILITIES:
        action_hook = build_scourge_action_hook(ACTION_CODE_OUT)
        rom[ACTION_CODE_OUT : ACTION_CODE_OUT + len(action_hook)] = action_hook
        replace_bytes(
            rom,
            0x0EEAC,
            b"\x10\x38\xF6\x03\x02\x00\x00\x70",
            b"\x4E\xF9" + ACTION_CODE_OUT.to_bytes(4, "big") + b"\x4E\x71",
            "Scourge grounded movement-action hook",
            records,
        )

        air_hook = build_scourge_air_hook(AIR_CODE_OUT, 0x0000E996)
        rom[AIR_CODE_OUT : AIR_CODE_OUT + len(air_hook)] = air_hook
        replace_bytes(
            rom,
            0x0E98E,
            b"\x61\x00\x05\xC8\x61\x00\x03\xAA",
            b"\x4E\xF9" + AIR_CODE_OUT.to_bytes(4, "big") + b"\x4E\x71",
            "Scourge airborne action hook",
            records,
        )
        air2_hook = build_scourge_air_hook(AIR2_CODE_OUT, 0x0000E9CE)
        rom[AIR2_CODE_OUT : AIR2_CODE_OUT + len(air2_hook)] = air2_hook
        replace_bytes(
            rom,
            0x0E9C6,
            b"\x61\x00\x05\x90\x61\x00\x03\x72",
            b"\x4E\xF9" + AIR2_CODE_OUT.to_bytes(4, "big") + b"\x4E\x71",
            "Scourge roll-jump action hook",
            records,
        )
        records.extend(
            (
                {
                    "label": "Scourge grounded action body",
                    "target": f"0x{ACTION_CODE_OUT:06X}",
                    "length": len(action_hook),
                    "actions": ["spin dash", "Peel Out charge/launch", "drop-dash arm"],
                },
                {
                    "label": "Scourge airborne action body",
                    "target": f"0x{AIR_CODE_OUT:06X}",
                    "length": len(air_hook),
                    "actions": ["jump dash", "insta shield", "drop dash"],
                },
                {
                    "label": "Scourge roll-jump action body",
                    "target": f"0x{AIR2_CODE_OUT:06X}",
                    "length": len(air2_hook),
                    "actions": ["jump dash", "insta shield", "drop dash"],
                },
            )
        )

    # Main level player, Special Stage Sonic, animation-test Sonic, and level
    # reset all carry the prototype's original Map_Sonic longword.
    for target in (0x0E842, 0x10CE0, 0x111EA, 0x11FB4):
        replace_bytes(
            rom,
            target,
            b"\x00\x01\xC0\x00",
            MAP_OUT.to_bytes(4, "big"),
            f"Scourge map pointer at 0x{target:06X}",
            records,
        )

    # Sonic_LoadGfx uses absolute-long pointers to its DPLC and raw art.
    replace_bytes(rom, 0x0F6FE, b"\x00\x01\xC5\xFE", DPLC_OUT.to_bytes(4, "big"), "Scourge DPLC loader pointer", records)
    replace_bytes(rom, 0x0F72A, b"\x00\x01\xC8\xEE", ART_OUT.to_bytes(4, "big"), "Scourge raw-art loader pointer", records)

    # Use the SFACTOR Sonic_Animate implementation.  The prototype's older
    # routine treats every byte with bit 7 set as a control byte, while the
    # SFACTOR routine correctly accepts Scourge frames $80-$EF and switches to
    # the alternate table when $FFFFFE19 is nonzero.
    animation_code = relocate_animation_code(sfactor, ANIM_CODE_OUT)
    rom[ANIM_CODE_OUT : ANIM_CODE_OUT + len(animation_code)] = animation_code
    animation_wrapper = build_scourge_animation_wrapper_phases(ANIM_WRAPPER_OUT)
    rom[ANIM_WRAPPER_OUT : ANIM_WRAPPER_OUT + len(animation_wrapper)] = animation_wrapper
    replace_bytes(
        rom,
        0x0F492,
        b"\x43\xF9\x00\x00\xF6\x16",
        b"\x4E\xF9" + ANIM_WRAPPER_OUT.to_bytes(4, "big"),
        "Scourge overdrive animation wrapper entry jump",
        records,
    )
    records.append(
        {
            "label": "relocated Sonic_Animate body",
            "target": f"0x{ANIM_CODE_OUT:06X}",
            "source": f"0x{SF_ANIM_CODE:06X}",
            "length": len(animation_code),
        }
    )
    records.append(
        {
            "label": "Scourge overdrive animation wrapper",
            "target": f"0x{ANIM_WRAPPER_OUT:06X}",
            "length": len(animation_wrapper),
            "animation_id": 0x0C,
            "animation_name": "SFACTOR special / Peel Out",
        }
    )

    # VBlank uploads the dynamic player buffer.  23 tiles was 0x170 words;
    # Scourge's reachable tables need 24 tiles, or 0x180 words.
    for target in (0x0C56, 0x0D56, 0x0E16):
        replace_bytes(rom, target + 4, b"\x93\x70", b"\x93\x80", "24-tile Sonic VBlank DMA length", records)

    # GM_Title normally starts at zone zero.  Select prototype Sparkling Zone
    # (zone index 4) for this test ROM.
    replace_bytes(rom, 0x002600, b"\x00\x00", b"\x00\x04", "default zone = Sparkling Zone", records)

    # Update the Genesis ROM-end header and checksum for the expanded image.
    put_u32(rom, 0x01A4, ROM_SIZE - 1)
    put_u16(rom, 0x018E, 0)
    final_checksum = checksum(rom)
    put_u16(rom, 0x018E, final_checksum)

    map_stats = dplc_stats(sfactor, SF_DPLC, 204)
    normal_stats = dplc_stats(sfactor, SF_DPLC, 204)
    output = {
        "input": str(PROTO),
        "sfactor": str(SFACTOR),
        "output": str(OUT),
        "input_sha1": actual_proto_sha1,
        "output_sha1": hashlib.sha1(rom).hexdigest(),
        "output_sha256": hashlib.sha256(rom).hexdigest(),
        "output_size": len(rom),
        "zone_test": "Sparkling Zone (prototype zone index 4)",
        "scope": "Scourge map, DPLC, raw art, player-slot palette, staged movement/overdrive tuning, regular/alternate animation tables, and relocated animation routine; prototype zone assets and physics retained",
        "rom_layout": {
            "map": {"address": f"0x{MAP_OUT:06X}", "length": map_length},
            "dplc": {"address": f"0x{DPLC_OUT:06X}", "length": dplc_length},
            "animation_data": {"address": f"0x{ANIM_DATA_OUT:06X}", "length": anim_data_length},
            "raw_art": {"address": f"0x{ART_OUT:06X}", "length": art_length},
            "palette": {"address": "0x001CBC", "length": len(palette_bytes), "cram_line": 0},
            "movement": {
                "walk_max": SCOURGE_WALK_MAX,
                "walk_acceleration": SCOURGE_WALK_ACC,
                "walk_reversal_braking": SCOURGE_WALK_DEC,
                "sprint_trigger": SCOURGE_SPRINT_TRIGGER,
                "sprint_max": SCOURGE_SPRINT_MAX,
                "sprint_acceleration": SCOURGE_SPRINT_ACC,
                "sprint_reversal_braking": SCOURGE_SPRINT_DEC,
                "boost_trigger": SCOURGE_BOOST_TRIGGER,
                "boost_hold_frames": SCOURGE_BOOST_HOLD_FRAMES,
                "boost_max": SCOURGE_BOOST_MAX,
                "boost_acceleration": SCOURGE_BOOST_ACC,
                "boost_reversal_braking": SCOURGE_BOOST_DEC,
                "rolling_max": SCOURGE_ROLL_MAX,
                "rolling_slope_force": SCOURGE_ROLL_SLOPE_FORCE,
                "boost_transition": "opens the signed-safe high-speed ceiling after the hold window",
                "overdrive_animation_id": 0x0C,
                "grounded_actions": [] if NO_ABILITIES else ["spin dash", "Peel Out charge/launch", "drop-dash arm"],
                "air_actions": [] if NO_ABILITIES else ["jump dash", "insta shield", "drop dash"],
            },
            "animation_code": {"address": f"0x{ANIM_CODE_OUT:06X}", "length": len(animation_code)},
            "speed_code": {"address": f"0x{SPEED_CODE_OUT:06X}", "length": len(speed_hook)},
            "animation_wrapper": {"address": f"0x{ANIM_WRAPPER_OUT:06X}", "length": len(animation_wrapper)},
            "action_code": {"enabled": not NO_ABILITIES, "address": f"0x{ACTION_CODE_OUT:06X}", "length": len(action_hook)},
            "air_action_code": {"enabled": not NO_ABILITIES, "address": f"0x{AIR_CODE_OUT:06X}", "length": len(air_hook)},
            "roll_jump_action_code": {"enabled": not NO_ABILITIES, "address": f"0x{AIR2_CODE_OUT:06X}", "length": len(air2_hook)},
        },
        "dplc_stats": {
            "all_scourge_frames": map_stats,
            "reachable_normal_and_alternate_tables": {
                "max_destination_tiles": 24,
                "dma_bytes": 24 * 32,
                "dma_words": 24 * 16,
            },
        },
        "patches": records,
        "checksum": f"0x{final_checksum:04X}",
    }

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(rom)
    REPORT.write_text(json.dumps(output, indent=2) + "\n")
    print(f"wrote {OUT}")
    print(f"sha1 {output['output_sha1']}")
    print(f"sha256 {output['output_sha256']}")
    print(f"checksum 0x{final_checksum:04X}")
    print(f"Scourge raw art: {art_length} bytes; full map: {map_length} bytes; full DPLC: {dplc_length} bytes")
    print(f"reachable animation-buffer maximum: 24 tiles")


if __name__ == "__main__":
    main()
