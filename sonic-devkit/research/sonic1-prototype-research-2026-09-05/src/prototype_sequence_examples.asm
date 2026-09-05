; Original illustrative 68000 examples for the prototype research record.
; These are deliberately generic sequence examples, not a complete game source
; listing and not a commercial asset dump.
;
; Public comparison: Sonic Retro, Sonic 1 disassembly, and the cited prototype
; research record. Binary addresses: docs/FINAL_RESEARCH_RECORD.md.

PROTO_MOVE_ENTRY       equ     $E9E0
PROTO_MAX_SPEED        equ     $F760
PROTO_ACCELERATION     equ     $F762
PROTO_DECELERATION     equ     $F764
PROTO_GRAVITY_CONTEXT  equ     $FFFFFE13

; A narrow movement-sequence hook. The native player routine remains the
; owner of state, collision, animation, and return flow.
Sequence_AdjustSpeed:
        move.w  PROTO_MAX_SPEED.l,d0
        cmp.w   d0,d1
        ble.s   .within_limit
        move.w  d0,d1
.within_limit:
        rts

; A generic gravity-context setter. Collision probes must still be adapted
; separately; changing this byte alone is intentionally insufficient.
Sequence_SetGravityDirection:
        move.b  d0,PROTO_GRAVITY_CONTEXT.l
        rts
