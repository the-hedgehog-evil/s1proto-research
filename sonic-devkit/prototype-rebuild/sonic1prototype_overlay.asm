; Incremental Sonic 1 prototype rebuild.
; Unknown regions remain reference bytes until reconstructed.
	cpu 68000
zeroOffsetOptimization = 0
	include "REDACTED_LOCAL_PATH"

	org $0
	binclude "REDACTED_LOCAL_PATH",$0,$34FC

	org $34FC
GM_Special:
	bsr.w PaletteFadeOut
	move.w (v_vdp_buffer1).w,d0
	andi.b #%10111111,d0
	move.w d0,(vdp_control_port).l
	bsr.w ClearScreen
	lea (vdp_control_port).l,a5
	move.w #$8F01,(a5)
	move.l #$946F93FF,(a5)
	move.w #$9780,(a5)
	move.l #$50000081,(a5)
	move.w #0,(vdp_data_port).l
.wait:
	move.w (a5),d1
	btst #1,d1
	bne.s .wait
	move.w #$8F02,(a5)
	moveq #$14,d0
	bsr.w QuickPLC
	bsr.w SS_BGLoad
	lea (v_objspace).w,a1
	moveq #0,d0
	move.w #$7FF,d1
.clear_objects:
	move.l d0,(a1)+
	dbf d1,.clear_objects
	lea (v_misc_variables).w,a1
	moveq #0,d0
	move.w #$3F,d1
.clear_misc:
	move.l d0,(a1)+
	dbf d1,.clear_misc
	lea (v_timingandscreenvariables).w,a1
	moveq #0,d0
	move.w #$27,d1
.clear_timing:
	move.l d0,(a1)+
	dbf d1,.clear_timing
	lea (v_ngfx_buffer).w,a1
	moveq #0,d0
	move.w #$7F,d1
.clear_ngfx:
	move.l d0,(a1)+
	dbf d1,.clear_ngfx
	moveq #$0A,d0
	bsr.w PalLoad1
	jsr (SS_Load).l
	move.l #0,(v_scrposx).w
	move.l #0,(v_scrposy).w
	move.b #$09,(v_player).w
	move.w #$458,(v_player+obX).w
	move.w #$4A0,(v_player+obY).w
	lea (vdp_control_port).l,a6
	move.w #$8B03,(a6)
	move.w #$8004,(a6)
	move.w #$8AAF,(v_hint_hreg).w
	move.w #$9011,(a6)
	bsr.w SS_PalCycle
	clr.w (v_ssangle).w
	move.w #$40,(v_ssrotate).w
	move.w #$89,d0
	bsr.w QueueSound2
	move.w #0,(v_btnpushtime1).w
	lea (DemoDataPtr).l,a1
	moveq #0,d0
	move.b (v_zone).w,d0
	lsl.w #2,d0
	movea.l (a1,d0.w),a1
	move.b 1(a1),(v_btnpushtime2).w
	subq.b #1,(v_btnpushtime2).w
	move.w #$708,(v_generictimer).w
	move.w (v_vdp_buffer1).w,d0
	ori.b #%01000000,d0
	move.w d0,(vdp_control_port).l
	bsr.w PaletteFadeIn
.loop:
	bsr.w PauseGame
	move.b #$0A,(v_vint_routine).w
	bsr.w WaitForVInt
	bsr.w MoveSonicInDemo
	move.w (v_jpadhold1).w,(v_jpadhold2).w
	bsr.w ExecuteObjects
	bsr.w BuildSprites
	jsr (SS_ShowLayout).l
	bsr.w SS_AnimateBG
	tst.w (f_demo).w
	beq.s .check_mode
	tst.w (v_generictimer).w
	beq.s GM_Special_After
.check_mode:
	cmpi.b #$10,(v_gamemode).w
	beq.w .loop

	; Prototype addresses and Special Stage constants used above.
PaletteFadeOut = $19D2
ClearScreen = $10A6
QuickPLC = $14E2
PalLoad1 = $1AA8
QueueSound2 = $11AA
PauseGame = $11B6
WaitForVInt = $201C
MoveSonicInDemo = $3078
ExecuteObjects = $8536
BuildSprites = $87A6
SS_ShowLayout = $10872
SS_AnimateBG = $39B2
PaletteFadeIn = $1950
SS_Load = $10B70
DemoDataPtr = $3100
vdp_data_port = $C00000
vdp_control_port = $C00004
v_vdp_buffer1 = $FFFFF60C
v_objspace = $FFFFD000
v_misc_variables = $FFFFF700
v_timingandscreenvariables = $FFFFFE60
v_ngfx_buffer = $FFFFAA00
v_scrposx = $FFFFF700
v_scrposy = $FFFFF704
v_player = $FFFFD000
v_hint_hreg = $FFFFF624
v_ssangle = $FFFFF780
v_ssrotate = $FFFFF782
v_btnpushtime1 = $FFFFF790
v_btnpushtime2 = $FFFFF792
v_generictimer = $FFFFF614
v_jpadhold1 = $FFFFF604
v_jpadhold2 = $FFFFF602
v_jpadpress1 = $FFFFF605
v_jpadpress2 = $FFFFF603
v_vint_routine = $FFFFF62A
v_zone = $FFFFFE10
v_gamemode = $FFFFF600
f_demo = $FFFFFFF0
GM_Special_After = $3662
ArtTile_SS_Plane_1 = $200
ArtTile_SS_Plane_5 = $600

	org $3660
	binclude "REDACTED_LOCAL_PATH",$3660,$A

	org $366A
SS_BGLoad:
	lea (v_ram_start).l,a1
	lea (Eni_SSBg1).l,a0
	move.w #$4051,d0
	bsr.w EniDec
	move.l #$50000001,d3
	lea (v_ram_start+$80).l,a2
	moveq #6,d7
.row_group:
	move.l d3,d0
	moveq #3,d6
	moveq #0,d4
	cmpi.w #3,d7
	bhs.s .row_phase
	moveq #1,d4
.row_phase:
	moveq #7,d5
.tile_row:
	movea.l a2,a1
	eori.b #1,d4
	bne.s .upload_tile
	cmpi.w #6,d7
	bne.s .next_tile
	lea (v_ram_start).l,a1
.upload_tile:
	movem.l d0-d4,-(sp)
	moveq #7,d1
	moveq #7,d2
	bsr.w TilemapToVRAM
	movem.l (sp)+,d0-d4
.next_tile:
	addi.l #$100000,d0
	dbf d5,.tile_row
	addi.l #$3800000,d0
	eori.b #1,d4
	dbf d6,.row_phase
	addi.l #$10000000,d3
	bpl.s .next_group
	swap d3
	addi.l #$C000,d3
	swap d3
.next_group:
	adda.w #$80,a2
	dbf d7,.row_group
	lea (v_ram_start).l,a1
	lea (Eni_SSBg2).l,a0
	move.w #$4000,d0
	bsr.w EniDec
	lea (v_ram_start).l,a1
	move.l #$40000003,d0
	moveq #$3F,d1
	moveq #$1F,d2
	bsr.w TilemapToVRAM
	lea (v_ram_start).l,a1
	move.l #$50000003,d0
	moveq #$3F,d1
	moveq #$3F,d2
	bsr.w TilemapToVRAM

	; Prototype addresses used by SS_BGLoad.
v_ram_start = $FF0000
Eni_SSBg1 = $639B8
Eni_SSBg2 = $6477C
EniDec = $1514
TilemapToVRAM = $1216

	org $372E
	binclude "REDACTED_LOCAL_PATH",$372E,$2

	org $3730
SS_PalCycle:
	tst.w (f_pause).w
	bmi.s .return
	subq.w #1,(v_palss_time).w
	bpl.s .return
	lea (vdp_control_port).l,a6
	move.w (v_palss_num).w,d0
	addq.w #1,(v_palss_num).w
	andi.w #$1F,d0
	lsl.w #2,d0
	lea ($380A).l,a0
	adda.w d0,a0
	move.b (a0)+,d0
	bpl.s .set_time
	move.w #$1FF,d0
.set_time:
	move.w d0,(v_palss_time).w
	moveq #0,d0
	move.b (a0)+,d0
	move.w d0,(v_ssbganim).w
	lea ($388A).l,a1
	lea (a1,d0.w),a1
	move.w #$8200,d0
	move.b (a1)+,d0
	move.w d0,(a6)
	move.b (a1),(v_scrposy_vdp).w
	move.w #$8400,d0
	move.b (a0)+,d0
	move.w d0,(a6)
	move.l #$40000010,(vdp_control_port).l
	move.l (v_scrposy_vdp).w,(vdp_data_port).l
	moveq #0,d0
	move.b (a0)+,d0
	bmi.s .cycle_2
	lea ($3898).l,a1
	adda.w d0,a1
	lea (v_palette_line_3+$E).w,a2
	move.l (a1)+,(a2)+
	move.l (a1)+,(a2)+
	move.l (a1)+,(a2)+
.return:
	rts
.cycle_2:
	move.w (v_palss_index).w,d1
	cmpi.w #$8A,d0
	blo.s .cycle_index
	addq.w #1,d1
.cycle_index:
	mulu.w #$2A,d1
	lea ($38E0).l,a1
	adda.w d1,a1
	andi.w #$7F,d0
	bclr #0,d0
	beq.s .cycle_fg
	lea (v_palette_line_4+$E).w,a2
	move.l (a1),(a2)+
	move.l 4(a1),(a2)+
	move.l 8(a1),(a2)+
.cycle_fg:
	adda.w #$C,a1
	lea (v_palette_line_3+$1A).w,a2
	cmpi.w #$A,d0
	blo.s .cycle_copy
	subi.w #$A,d0
	lea (v_palette_line_4+$1A).w,a2
.cycle_copy:
	move.w d0,d1
	add.w d0,d0
	add.w d1,d0
	adda.w d0,a1
	move.l (a1)+,(a2)+
	move.w (a1)+,(a2)+
	rts

	; Special Stage palette-cycle state and palette RAM addresses.
f_pause = $FFFFF63A
v_palss_num = $FFFFF79A
v_palss_time = $FFFFF79C
v_palss_index = $FFFFF79E
v_ssbganim = $FFFFF7A0
v_scrposy_vdp = $FFFFF616
v_palette_line_3 = $FFFFFB40
v_palette_line_4 = $FFFFFB60

	org $380A
	binclude "REDACTED_LOCAL_PATH",$380A,$D4AE

	org $10CB8
	; Compatibility equates for the verified split Object 09 source.
obRender = $1
obGfx = $2
obMap = $4
obX = $8
obY = $C
obVelX = $10
obVelY = $12
obInertia = $14
obHeight = $16
obWidth = $17
obPriority = $19
obAnim = $1C
obStatus = $22
obRoutine = $24
objoff_30 = $30
objoff_32 = $32
objoff_36 = $36
objoff_37 = $37
objoff_38 = $38
v_ssbuffer1 = $FF0000
Map_Sonic = $1C000
ArtTile_Sonic = $780
id_Roll = 2
bitA = 6
bitB = 4
bitL = 2
bitR = 3
bitStart = 7
btnL = $04
btnR = $08
btnC = $20
sfx_Jump = $A0
sfx_Bumper = $B4
sfx_Ring = $B5
Sonic_LoadGfx = $F6EC
DisplaySprite = $874C
SpeedToPos = $8726
CalcSine = $204E
CalcAngle = $231C
Sonic_Animate = $F492
SS_RemoveCollectedItem = $10ACC
	include "REDACTED_LOCAL_PATH"

	org $111C2
	binclude "REDACTED_LOCAL_PATH",$111C2,$6EE3E

	end
