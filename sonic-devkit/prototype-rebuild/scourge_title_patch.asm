; Scourge title-screen patch for the supplied 1 MiB prototype build.
; The split prototype disassembly is used only for labels, constants, and
; routine addresses.  All untouched bytes come from scourge_title_base_v1.bin.
	cpu 68000
zeroOffsetOptimization = 0
	include "REDACTED_LOCAL_PATH"
	include "REDACTED_LOCAL_PATH"

; Minimal prototype constants needed by the isolated loader.  These are
; copied from the disassembly's verified symbol map without assembling the
; prototype's sound tables or RAM declarations into this patch.
vdp_data_port:      equ $C00000
vdp_control_port:   equ $C00004
vram_fg:            equ $C000
vram_bg:            equ $E000
tile_size:          equ $20
v_vdp_buffer1:      equ $FFFFF60C
v_vdp_buffer2:      equ $FFFFF644
v_objspace:         equ $FFFFD000
v_objspace_end:     equ $FFFFF000
v_palette:          equ $FFFFFB00
v_palette_end:      equ $FFFFFB80
v_spritetablebuffer: equ $FFFFF800
v_spritetablebuffer_end: equ $FFFFFA80
v_gamemode:         equ $FFFFF600
v_jpadhold1:        equ $FFFFF604
v_jpadpress1:       equ $FFFFF605
v_vint_routine:     equ $FFFFF62A
v_generictimer:     equ $FFFFF614
v_zone:             equ $FFFFFE10
v_debuguse:         equ $FFFFFE08
f_demo:             equ $FFFFFFF0
btnStart:           equ $80
btnABC:             equ $70
ClearScreen:        equ $000010A6
WaitForVInt:        equ $0000201C
ReadJoypads:        equ $00000FB0
PlayLevel:          equ $000027AA

	org 0
	binclude "scourge_title_base_v1.bin",$0,$254C

	org $254C
	; Replace the prototype GM_Title entry with the isolated title loader.
	jmp (ScourgeTitle_Init).l

	org $2552
	binclude "scourge_title_base_v1.bin",$2552,$100000-$2552

	org $100000
	; Keep the data before the code so the DMA macros know the exact lengths
	; during their first assembly pass.
	align $100
ScourgeTitle_Art:
	binclude "REDACTED_LOCAL_PATH"
ScourgeTitle_Art_End:

	align $100
ScourgeTitle_Map:
	binclude "REDACTED_LOCAL_PATH"
ScourgeTitle_Map_End:

	align $100
ScourgeTitle_Palette:
	binclude "REDACTED_LOCAL_PATH"
ScourgeTitle_Palette_End:

	org $110000
	; Wait for a 68K-to-VDP DMA transfer to finish.  BlastEm exposes the
	; Genesis DMA-busy flag as status bit 1.
ScourgeTitle_WaitDMA:
.wait_dma:
	move.w (vdp_control_port).l,d6
	btst #1,d6
	bne.s .wait_dma
	rts

	; FIFO-paced 68K writes for the custom bitmap.  Keep this title loader
	; independent of extended-ROM DMA source-address handling.
ScourgeTitle_WriteWords:
	; d2 = complete VDP destination command, a0 = source, d0 = word count-1
	move.l d2,(vdp_control_port).l
.write_loop:
.wait_fifo:
	move.w (vdp_control_port).l,d6
	btst #8,d6
	bne.s .wait_fifo
	move.w (a0)+,(vdp_data_port).l
	dbf d0,.write_loop
.wait_empty:
	move.w (vdp_control_port).l,d6
	btst #9,d6
	beq.s .wait_empty
	rts

ScourgeTitle_Init:
	; Match the prototype's title VDP mode, then keep the display dark while
	; the complete uncompressed title image is transferred.
	lea (vdp_control_port).l,a6
	move.w #$8000+%0100,(a6)
	move.w #$8200+vram_fg>>10,(a6)
	move.w #$8400+vram_bg>>13,(a6)
	move.w #$9000+%0001,(a6)
	move.w #$9200,(a6)
	move.w #$8B00+%0011,(a6)
	move.w #$8C00+%10000001,(a6)
	move.w #$8700+%00100000,(a6)
	; Seed register 1 and its RAM buffer before using the shared display
	; macros.  Without this, disable_display could leave the VDP control
	; command latch half-written and turn every following command into noise.
	move.w #$8114,(a6)
	move.w #$8114,(v_vdp_buffer1).w
	disable_display
	jsr (ClearScreen).l

	clearRAM v_objspace,v_objspace_end
	clearRAM v_palette,v_palette_end

	; The image uses all four CRAM lines and the visible 40x28 area of a
	; 64x32 Plane A map.  Write each stream through the VDP FIFO with the
	; same full/empty status pacing used by safe Genesis CPU transfers.
	move.w #$8F02,(vdp_control_port).l
	lea (ScourgeTitle_Art).l,a0
	move.w #((ScourgeTitle_Art_End-ScourgeTitle_Art)>>1)-1,d0
	move.l #$40000000,d2
	jsr (ScourgeTitle_WriteWords).l

	lea (ScourgeTitle_Map).l,a0
	move.w #((ScourgeTitle_Map_End-ScourgeTitle_Map)>>1)-1,d0
	move.l #($40000000+(((vram_fg)&$3FFF)<<16)+(((vram_fg)&$C000)>>14)),d2
	jsr (ScourgeTitle_WriteWords).l

	lea (ScourgeTitle_Palette).l,a0
	move.w #((ScourgeTitle_Palette_End-ScourgeTitle_Palette)>>1)-1,d0
	move.l #$C0000000,d2
	jsr (ScourgeTitle_WriteWords).l

	; This custom screen is a complete static bitmap.  Use VInt 02 for the
	; palette/pad transfers only; VInt 04 would run the prototype's level
	; DPLC loader each frame and overwrite these title tiles.
	lea (ScourgeTitle_Palette).l,a0
	lea (v_palette).w,a1
	moveq #64-1,d0
.copy_palette:
	move.w (a0)+,(a1)+
	dbf d0,.copy_palette

	; Keep the title available for normal input, but retain the retail-style
	; timeout as a safety net if the emulator has no usable pad mapping.
	move.w #720,(v_generictimer).w
	move.b #4,(v_zone).w
	move.w #0,(v_debuguse).w
	move.w #0,(f_demo).w
	move.b #$02,(v_vint_routine).w
	move.w #$8154,(v_vdp_buffer1).w
	move.w #$8154,(vdp_control_port).l
	enable_display

ScourgeTitle_Loop:
	move.b #$02,(v_vint_routine).w
	jsr (WaitForVInt).l
	; Read once from the mainline as well as VInt 02.  This keeps the static
	; title responsive even when the emulator's VDP interrupt path is only
	; servicing the palette/sprite transfer portion.
	jsr (ReadJoypads).l
	subq.w #1,(v_generictimer).w
	tst.w (v_generictimer).w
	beq.s .start_game
	; Accept Start as well as A/B/C, and accept a held button.  VInt 02
	; refreshes these joypad bytes through the prototype's standard transfers;
	; using the held byte also makes keyboard/gamepad mappings reliable when
	; the press edge is shorter than one rendered frame.  Directions are also
	; accepted as a last-resort keyboard fallback so an emulator mapping that
	; lacks a Start key cannot strand the player on this static screen.
	move.b (v_jpadhold1).w,d0
	or.b (v_jpadpress1).w,d0
	andi.b #$FF,d0
	beq.s ScourgeTitle_Loop
	; Use the prototype's normal level-entry path after Press Start.
	.start_game:
	jmp (PlayLevel).l

	end
