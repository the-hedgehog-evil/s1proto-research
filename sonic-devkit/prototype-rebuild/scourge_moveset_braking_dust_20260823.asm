; Scourge moveset patch for the supplied 1 MiB prototype build.
; The title-screen work is intentionally not included here.
;
; Spin Dash controls:
;   Hold Down and tap A/B/C to charge.
;   Pumps 1-8 accept normal taps.
;   Pump 9 must be tapped within a 6-frame window after pump 8.
;   Pump 10 must be tapped within a 4-frame window after pump 9.
;   Release Down to launch.

	cpu 68000
zeroOffsetOptimization = 0
	include "REDACTED_LOCAL_PATH"
	include "REDACTED_LOCAL_PATH"

SonicMappingsVer = 1
	include "REDACTED_LOCAL_PATH"

; Prototype addresses and object offsets are from the verified 1989.JAN build.
v_jpadhold2:    equ $FFFFF602
v_jpadpress2:   equ $FFFFF603
v_jpadhold1:    equ $FFFFF604
v_player:       equ $FFFFD000
v_lvlobjspace:  equ $FFFFD800
v_shield:       equ $FFFFFE2C
v_invinc:       equ $FFFFFE2D
QueueSound2:    equ $000011AA
sfx_Roll:       equ $00BE
sfx_Shield:     equ $00AF
sfx_Skid:       equ $00A4
Ani_Sonic:      equ $0000F616
Sonic_Animate_Return: equ $0000F498
Sonic_JumpHeight: equ $0000EF58
v_framecount:   equ $FFFFFE04
v_sonframenum:  equ $FFFFF766
v_sgfx_buffer:  equ $FFFFC800
f_sonframechg:  equ $FFFFF767
v_sonspeedacc:  equ $FFFFF762
; Prototype slot 7 ($FFFFD1C0) is v_vanishsonic, so it cannot be reused for
; effect objects. Slot 4 ($FFFFD100) is unused, while slot 5 ($FFFFD140) is
; the Spin Dash dust object. Keep the real shield object at slot 6 untouched.
v_dustobj:      equ $FFFFD140
v_instaobj:     equ $FFFFD100
vdp_data_port:  equ $C00000
vdp_control_port: equ $C00004
v_vdp_buffer2:  equ $FFFFF644
tile_size:      equ 32
btnDn:          equ $02
btnL:           equ $04
btnR:           equ $08
btnABC:         equ $70
bitDn:          equ 1
bitL:           equ 2
bitR:           equ 3

obID:           equ $00
obY:            equ $0C
obX:            equ $08
obGfx:          equ $02
obMap:          equ $04
obVelX:         equ $10
obVelY:         equ $12
obInertia:      equ $14
obHeight:       equ $16
obWidth:        equ $17
obActWid:       equ $18
obPriority:     equ $19
obRender:       equ $01
obFrame:        equ $1A
obAniFrame:     equ $1B
obNextAni:      equ $1D
obTimeFrame:    equ $1E
obAnim:         equ $1C
obStatus:       equ $22
obRoutine:      equ $24
obColType:      equ $20
obColProp:      equ $21
objoff_2D:      equ $2D       ; unused Sonic object byte: charge active
objoff_2E:      equ $2E       ; unused Sonic object byte: pump count
objoff_2F:      equ $2F       ; unused Sonic object byte: bonus timing window
objoff_InstaTimer: equ $2B    ; Insta-Shield visual/invulnerability timer
objoff_InstaUsed:  equ $2C    ; one Insta-Shield allowed per jump
jumping:        equ $3C       ; prototype flag set only by a real jump
invtime:        equ $32       ; prototype's invincibility timer word
; $30 is the prototype's flashtime field, so it must not be reused here.
; These two prototype object bytes are not read by Sonic's normal logic.
objoff_SpinPhase: equ $29    ; Spin Dash rev animation phase
objoff_SpinDir:   equ $2A    ; locked Spin Dash direction
objoff_DustKind:  equ $1F    ; static dust-slot art bank: 0=Spin Dash, 1=brake

; The supplied title-base ROM already carries Scourge's complete S Factor
; mapping/DPLC/raw-art sheets at these relocated addresses.  The first five
; entries below are the stock roll frames; the six entries after the stock
; Sonic range are SFACTOR's dedicated Spin Dash frames.
Scourge_SFactor_Map:    equ $00080000
Scourge_SFactor_DPLC:   equ $00082000
Scourge_SFactor_Art:    equ $00084000
Scourge_SFactor_Roll1:  equ $2E
Scourge_SFactor_Roll2:  equ $2F
Scourge_SFactor_Roll3:  equ $30
Scourge_SFactor_Roll4:  equ $31
Scourge_SFactor_Roll5:  equ $32
Scourge_SFactor_SpinDash1: equ $6F
Scourge_SFactor_SpinDash2: equ $70
Scourge_SFactor_SpinDash3: equ $71
Scourge_SFactor_SpinDash4: equ $72
Scourge_SFactor_SpinDash5: equ $73
Scourge_SFactor_SpinDash6: equ $74
id_ExplosionItem: equ $27
id_Monitor:       equ $26
id_BossGreenHill: equ $3D
id_BossBall:      equ $48
AddPoints:        equ $0001164E
Scourge_Map_Moto:       equ $0000BA08
Scourge_MotoGfx:         equ $04F0
; Prototype rings start at $7B2, the sprite table starts at $7C0, and the
; horizontal-scroll table starts at $7E0. The free shared-art gap is $5C0-$67F.
Scourge_DustTile:        equ $05C0
DisplaySprite:          equ $0000874C
; Diagnostic switch: keep the dust code assembled, but allow a clean
; no-dust run to isolate the VDP upload/queue path from player animation.
Scourge_DustEnabled:    equ 1
Scourge_DustDMAEnabled: equ 1
Scourge_BrakeDustDuration: equ 6

	org 0
	binclude "scourge_title_base_v1.bin",$0,$87BE

	; The prototype's BuildSprites rejects queued objects with obID == 0.
	; Dust is a directly queued static object, so let the overlay recognize
	; its dedicated RAM slot without making that slot an executable object.
	org $87BE
	jmp (Scourge_BuildSpritesCheck).l
	; The hook occupies $87BE-$87C3.  Resume with the original six-byte bclr
	; at $87C4; resuming at $87C6 would split that instruction and corrupt all
	; subsequent sprite-building code.
	org $87C4
	bclr    #7,obRender(a0)
	org $87CA
	binclude "scourge_title_base_v1.bin",$87CA,$E8D6-$87CA

	; Lock the rendered facing after the normal movement routine has run.
	org $E8D6
	jmp (Scourge_SonicDisplay).l

	; Restore Sonic_Display and install narrow airborne hooks. The prototype
	; has two separate airborne mode entries; both must see the C press.
	org $E8DC
	binclude "scourge_title_base_v1.bin",$E8DC,$E98E-$E8DC

	org $E98E
	jmp (Scourge_SonicAir).l
	nop

	org $E996
	binclude "scourge_title_base_v1.bin",$E996,$E9C6-$E996

	org $E9C6
	jmp (Scourge_SonicAir2).l
	nop

	org $E9CE
	binclude "scourge_title_base_v1.bin",$E9CE,$EBE4-$E9CE

	; Replace only the six-byte stop-animation instructions. The replacement
	; preserves the prototype skid sound/state change and starts the supplied
	; puff in the same frame as the original stopping graphic.
	org $EBE4
	jmp (Scourge_BrakeLeft).l

	org $EBEA
	binclude "scourge_title_base_v1.bin",$EBEA,$EC4A-$EBEA

	org $EC4A
	jmp (Scourge_BrakeRight).l

	org $EC50
	binclude "scourge_title_base_v1.bin",$EC50,$ED3E-$EC50

	; Remove the prototype's roll-jump lock and its airborne walk-speed cap.
	; The replacement routine preserves directional steering, but allows a
	; launched Spin Dash to retain momentum up to Scourge's $1FFF ceiling.
	org $ED3E
	jmp (Scourge_SonicJumpDirection).l
	nop
	nop
	nop
	nop
	nop

	binclude "scourge_title_base_v1.bin",$ED4E,$EE4C-$ED4E

	org $EE4C
	; Replace the original Sonic_Roll entry with the spin-dash-aware entry.
	jmp (Scourge_SonicRoll).l

	; The hook overwrites the original first six bytes only.  The remainder
	; of the prototype Sonic_Roll routine is copied back unchanged.
	org $EE52
	binclude "scourge_title_base_v1.bin",$EE52,$EEAC-$EE52

	org $EEAC
	; The prototype checks jump input before it reaches Sonic_Roll.  Hook the
	; jump entry so Down + A/B/C starts or updates the charge first.
	jmp (Scourge_SonicJump).l

	org $EEB2
	; Preserve the prototype up to the animation hook, then restore the
	; remainder after the six-byte jump.
	binclude "scourge_title_base_v1.bin",$EEB2,$F492-$EEB2

	org $F492
	; Use the stock animation engine normally, but give charging its own
	; pump-indexed sprite state.  The handler intentionally keeps obAnim at
	; id_Roll so ReactToItem still treats charging Scourge as damaging.
	jmp (Scourge_SonicAnimate).l

	org $F498
	; The charge frames live in Scourge's relocated graphics bank.  The
	; prototype Sonic_LoadGfx routine otherwise indexes the stock Sonic DPLC
	; table with frames $6F-$74, producing invalid source addresses and broken
	; tiles (or a VDP read fault).  Point both loader tables at Scourge's bank.
	binclude "scourge_title_base_v1.bin",$F498,$F6EC-$F498
	jmp (Scourge_LoadGfx).l
	binclude "scourge_title_base_v1.bin",$F6F2,$F6FE-$F6F2
	dc.l Scourge_SFactor_DPLC
	binclude "scourge_title_base_v1.bin",$F702,$F72A-$F702
	dc.l Scourge_SFactor_Art
	binclude "scourge_title_base_v1.bin",$F72E,$FB4A-$F72E

	; Keep the prototype collision routine intact, but prepend a dedicated
	; Insta-Shield sweep before its original entry instructions.
	org $FB4A
	jmp (Scourge_ReactToItem).l
	nop
	binclude "scourge_title_base_v1.bin",$FB52,$100000-$FB52

	; Keep the new code outside the original 1 MiB image.
	org $100000

; ---------------------------------------------------------------------------
; ReactToItem wrapper for the prototype's temporary Insta-Shield.
; The original routine resumes at $FB52 after the eight bytes replaced by
; the hook above.
; ---------------------------------------------------------------------------
Scourge_ReactToItem:
	tst.b   objoff_InstaTimer(a0)
	beq.s   .original
	; A monitor can grant a real shield or invincibility during this pass.
	; Do not let the temporary Insta-Shield sweep continue after that power-up
	; is acquired, or its wider radius will incorrectly remain active.
	tst.b   (v_shield).w
	bne.s   .cancel_insta
	btst    #1,objoff_InstaUsed(a0)
	beq.s   .cancel_insta
	cmpi.w  #2,invtime(a0)
	bhi.s   .cancel_insta
	; Sonic_Display decrements the prototype's shared invincibility timer
	; before ReactToItem runs. Refresh it while the Insta-Shield timer lives so
	; high-bit projectile collision types remain defensive for the whole flash.
	move.b  #1,(v_invinc).w
	move.w  #2,invtime(a0)
	jsr     (Scourge_InstaSweep).l
	bra.s   .original
.cancel_insta:
	clr.b   objoff_InstaTimer(a0)
	bclr    #1,objoff_InstaUsed(a0)
	; If only our temporary two-frame invincibility was present, remove it.
	; A monitor-granted invincibility has a much longer timer and must survive.
	cmpi.w  #2,invtime(a0)
	bhi.s   .original
	clr.b   (v_invinc).w
	clr.w   invtime(a0)
.original:
	nop
	moveq   #0,d5
	move.b  obHeight(a0),d5
	jmp     $FB52

; ---------------------------------------------------------------------------
; Wider Insta-Shield collision sweep.
; The prototype's ordinary ReactToItem box is intentionally small and only
; destroys a subset of badnik collision types. This pass uses a 48px radius,
; opens monitors, destroys common badnik IDs, and feeds GHZ boss hits into
; the boss's existing flash/defeat state machine.
; ---------------------------------------------------------------------------
Scourge_InstaSweep:
	movem.l d0-d7/a1-a6,-(sp)
	move.w  obX(a0),d6
	move.w  obY(a0),d7
	lea     (v_lvlobjspace).l,a1
	moveq   #95,d5

.loop:
	tst.b   obRender(a1)
	bpl.w   .next
	tst.b   obColType(a1)
	beq.w   .next

	move.w  obX(a1),d0
	sub.w   d6,d0
	bpl.s   .x_positive
	neg.w   d0
.x_positive:
	cmpi.w  #$30,d0
	bhi.w  .next

	move.w  obY(a1),d0
	sub.w   d7,d0
	bpl.s   .y_positive
	neg.w   d0
.y_positive:
	cmpi.w  #$30,d0
	bhi.w  .next

	moveq   #0,d0
	move.b  obID(a1),d0
	cmpi.b  #id_Monitor,d0
	beq.s   .monitor
	cmpi.b  #id_BossGreenHill,d0
	beq.w   .boss
	cmpi.b  #id_BossBall,d0
	beq.w   .next

	; Badnik IDs present in the prototype. Springs, scenery, and ordinary
	; hazards are deliberately excluded from the offensive sweep.
	cmpi.b  #$1E,d0
	bcs.w   .next
	cmpi.b  #$1F,d0
	bls.s   .badnik
	cmpi.b  #$22,d0
	beq.s   .badnik
	cmpi.b  #$2B,d0
	bcs.w   .next
	cmpi.b  #$2D,d0
	bls.s   .badnik
	cmpi.b  #$40,d0
	beq.s   .badnik
	cmpi.b  #$42,d0
	beq.s   .badnik
	cmpi.b  #$43,d0
	beq.s   .badnik
	cmpi.b  #$4F,d0
	beq.s   .badnik
	cmpi.b  #$50,d0
	beq.s   .badnik
	cmpi.b  #$55,d0
	beq.s   .badnik
	bra.w   .next

.monitor:
	; Monitor routine 4 is Mon_BreakOpen in this prototype.
	move.b  #0,obColType(a1)
	move.b  #4,obRoutine(a1)
	bra.w   .next

.badnik:
	; Preserve the prototype's multi-hit convention if an object uses one.
	tst.b   obColProp(a1)
	beq.s   .destroy_badnik
	subq.b  #1,obColProp(a1)
	bne.w   .next

.destroy_badnik:
	bset    #7,obStatus(a1)
	moveq   #10,d0
	jsr     (AddPoints).l
	move.b  #id_ExplosionItem,obID(a1)
	move.b  #0,obRoutine(a1)
	bra.w   .next

.boss:
	; One Insta-Shield activation supplies one boss hit. Clearing coltype
	; starts the prototype's existing 32-frame boss flash cooldown.
	tst.b   obColProp(a1)
	beq.w   .next
	subq.b  #1,obColProp(a1)
	bne.s   .boss_cooldown
	bset    #7,obStatus(a1)
	bra.w   .next

.boss_cooldown:
	move.b  #0,obColType(a1)

.next:
	lea     $40(a1),a1
	dbf     d5,.loop
	movem.l (sp)+,d0-d7/a1-a6
	rts

Scourge_SonicRoll:
	; Charging is serviced by the jump hook before this routine is reached.
	; Keep the normal roll path from changing the charge state.
	tst.b   objoff_2D(a0)
	bne.s   .charging

	; Recreate the three original instructions overwritten by the hook,
	; then continue in the untouched prototype Sonic_Roll routine.
	move.w  obInertia(a0),d0
	bpl.s   .inertia_positive
	neg.w   d0
.inertia_positive:
	jmp     $EE54

.charging:
	rts

; ---------------------------------------------------------------------------
; Scourge_LoadGfx
; Prototype Sonic_LoadGfx with the DPLC source nibble corrected.  The
; original routine extracts the tile count from the upper nibble but leaves
; that nibble in d2, so a Scourge entry such as $B6C9 becomes an impossible
; source address instead of source tile $6C9.
; ---------------------------------------------------------------------------
Scourge_LoadGfx:
	moveq   #0,d0
	move.b  obFrame(a0),d0
	; Only the level player may use the relocated Spin Dash DPLC path.
	; Title-screen and special-stage Sonic objects must stay on the
	; prototype's normal loader or their art tables are interpreted wrongly.
	cmpa.w  #(v_player&$FFFF),a0
	bne.w   .prototype_loader
	tst.b   objoff_2D(a0)
	beq.w   .prototype_loader
	cmp.b   (v_sonframenum).w,d0
	beq.s   .nochange

	move.b  d0,(v_sonframenum).w
	lea     (Scourge_SFactor_DPLC).l,a2
	add.w   d0,d0
	adda.w  (a2,d0.w),a2
	moveq   #0,d1
	move.b  (a2)+,d1
	subq.b  #1,d1
	bmi.s   .nochange
	lea     (v_sgfx_buffer).w,a3
	move.b  #1,(f_sonframechg).w

.readentry:
	moveq   #0,d2
	move.b  (a2)+,d2
	move.w  d2,d0
	lsr.b   #4,d0
	lsl.w   #8,d2
	move.b  (a2)+,d2
	andi.w  #$0FFF,d2
	lsl.w   #5,d2
	lea     (Scourge_SFactor_Art).l,a1
	adda.l  d2,a1

.loadtile:
	movem.l (a1)+,d2-d6/a4-a6
	movem.l d2-d6/a4-a6,(a3)
	lea     tile_size(a3),a3
	dbf     d0,.loadtile
	dbf     d1,.readentry

.nochange:
	rts

.prototype_loader:
	; F6F2 is the original loader immediately after the six bytes replaced
	; by the absolute jump hook at F6EC. Its tables remain the prototype's
	; relocated $82000/$84000 Scourge tables.
	jmp     $F6F2

; ---------------------------------------------------------------------------
; Prototype BuildSprites admission hook for the directly queued dust object.
; ---------------------------------------------------------------------------
Scourge_BuildSpritesCheck:
	tst.b   obID(a0)
	bne.s   .valid
	cmpa.w  #(v_dustobj&$FFFF),a0
	beq.s   .valid
	cmpa.w  #(v_instaobj&$FFFF),a0
	beq.s   .valid
	; Original .skipobj target from prototype BuildSprites ($8870).
	jmp     ($00008870).l
.valid:
	; Continue at the original bclr instruction after the replaced check.
	jmp     ($000087C4).l

; ---------------------------------------------------------------------------
; Scourge_SonicDisplay
; Recreate the two original entry instructions while forcing the locked
; charge direction immediately before Sonic is added to the sprite list.
; ---------------------------------------------------------------------------
Scourge_SonicDisplay:
	cmpa.w  #(v_player&$FFFF),a0
	bne.s   .other_display
	tst.b   objoff_2D(a0)
	beq.s   .player_display
	moveq   #0,d1
	move.b  objoff_SpinDir(a0),d1
	andi.b  #1,d1
	andi.b  #$FE,obStatus(a0)
	or.b    d1,obStatus(a0)
	andi.b  #$FC,obRender(a0)
	or.b    d1,obRender(a0)

.player_display:
	; Recreate the prototype's flash/display decision, then draw the
	; one-frame Insta-Shield object after Scourge's own sprite.
	move.w  $30(a0),d0
	beq.s   .display_now
	subq.w  #1,$30(a0)
	lsr.w   #3,d0
	bcc.s   .after_display
.display_now:
	jsr     (DisplaySprite).l
.after_display:
	bsr.w   Scourge_BrakingDustDisplay
	bsr.w   Scourge_InstaShieldDisplay
	jmp     $E8E8

.other_display:
	jmp     $E8DC

; ---------------------------------------------------------------------------
; Prototype braking dust. Sonic_Move calls the two stop branches after
; inertia has crossed the braking threshold. The static queue object keeps
; the puff independent from Sonic's animation/map state.
; ---------------------------------------------------------------------------
Scourge_BrakeLeft:
	move.b  #$0D,obAnim(a0)          ; id_Stop
	bclr    #0,obStatus(a0)
	move.w  #sfx_Skid,d0
	jsr     (QueueSound2).l
	bsr.w   Scourge_StartBrakingDust
	rts

Scourge_BrakeRight:
	move.b  #$0D,obAnim(a0)          ; id_Stop
	bset    #0,obStatus(a0)
	move.w  #sfx_Skid,d0
	jsr     (QueueSound2).l
	bsr.w   Scourge_StartBrakingDust
	rts

Scourge_StartBrakingDust:
	move.l  a0,-(sp)
	lea     (v_dustobj).l,a1
	; Do not restart the same puff every movement frame while the stop
	; animation remains active; allow the short effect to finish first.
	tst.b   obTimeFrame(a1)
	bne.s   .done
	move.w  obX(a0),obX(a1)
	btst    #0,obStatus(a0)
	beq.s   .travel_right
	addi.w  #$20,obX(a1)
	bra.s   .x_done
.travel_right:
	subi.w  #$20,obX(a1)
.x_done:
	move.w  obY(a0),obY(a1)
	move.l  #Scourge_BrakeDustMap,obMap(a1)
	move.w  #Scourge_DustTile,obGfx(a1)
	move.b  obRender(a0),d0
	andi.b  #$07,d0
	move.b  d0,obRender(a1)
	move.b  #1,obPriority(a1)
	move.b  #$20,obActWid(a1)
	move.b  #0,obFrame(a1)
	move.b  #$FF,obAniFrame(a1)
	; Mark the bank dirty; the display path uploads it before queuing.
	move.b  #$FF,objoff_DustKind(a1)
	move.b  #Scourge_BrakeDustDuration,obTimeFrame(a1)
.done:
	movea.l (sp)+,a0
	rts

Scourge_BrakingDustDisplay:
	; Spin Dash uses the same temporary VRAM bank and has priority while its
	; charge object is active. Do not let an old braking timer overwrite it.
	tst.b   objoff_2D(a0)
	bne.s   .done
	lea     (v_dustobj).l,a1
	tst.b   obTimeFrame(a1)
	beq.s   .done
	cmpi.b  #1,objoff_DustKind(a1)
	beq.s   .art_ready
	move.b  #1,objoff_DustKind(a1)
	move.l  a1,-(sp)
	bsr.w   Scourge_LoadBrakeDustArt
	movea.l (sp)+,a1
.art_ready:
	move.l  a0,-(sp)
	movea.l a1,a0
	jsr     (DisplaySprite).l
	movea.l (sp)+,a0
	subq.b  #1,obTimeFrame(a1)
.done:
	rts

; ---------------------------------------------------------------------------
; Draw the short Insta-Shield flash from the same static queue slot used by
; Spin Dash dust.  Frames 0-5 are the visible Sonic 3 attack; 6-7 are blank.
; The visual timer is independent from the prototype's invincibility timer so
; the effect can be one-use-per-jump without changing normal pickups.
; ---------------------------------------------------------------------------
Scourge_InstaShieldDisplay:
	 tst.b   objoff_InstaTimer(a0)
	beq.w   .done
	; The prototype does not clear every unused player byte on level entry.
	; Reject stale RAM instead of turning it into an invalid map-frame index.
	cmpi.b  #8,objoff_InstaTimer(a0)
	bls.s   .timer_valid
	clr.b   objoff_InstaTimer(a0)
	bra.s   .done
.timer_valid:
	move.l  a0,-(sp)
	lea     (v_instaobj).l,a1
	move.w  obX(a0),obX(a1)
	move.w  obY(a0),obY(a1)
	move.l  #Scourge_InstaShieldMap,obMap(a1)
	move.w  #Scourge_DustTile,obGfx(a1)
	move.b  obRender(a0),d0
	andi.b  #$07,d0
	move.b  d0,obRender(a1)
	move.b  #1,obPriority(a1)
	move.b  #$18,obActWid(a1)

	moveq   #0,d1
	move.b  objoff_InstaTimer(a0),d1
	moveq   #8,d0
	sub.b   d1,d0
	move.b  d0,obFrame(a1)

	; The first three animation frames share one loaded art bank; frame 3
	; switches to the second bank. Blank frames 6-7 need no upload.
	moveq   #0,d2
	cmpi.b  #3,d0
	bcs.s   .bank_ready
	moveq   #3,d2
.bank_ready:
	cmp.b   obAniFrame(a1),d2
	beq.s   .art_ready
	move.b  d2,obAniFrame(a1)
	move.l  a1,-(sp)
	move.w  d2,d0
	bsr.w   Scourge_LoadInstaShieldFrame
	movea.l (sp)+,a1
.art_ready:
	movea.l a1,a0
	jsr     (DisplaySprite).l
	movea.l (sp)+,a0
	subq.b  #1,objoff_InstaTimer(a0)
.done:
	rts

; ---------------------------------------------------------------------------
; Scourge_SonicAnimate
; Use SFACTOR's six dedicated Spin Dash frames, not the ordinary rolling
; frames. Every accepted rev restarts a short six-frame charge animation.
; ---------------------------------------------------------------------------
Scourge_SonicAnimate:
	cmpa.w  #(v_player&$FFFF),a0
	bne.w   Scourge_SonicAnimate_Normal
	tst.b   objoff_2D(a0)
	beq.w   Scourge_SonicAnimate_Normal

	; Select the relocated S Factor Scourge sheet explicitly.  The base ROM
	; also points the normal player object here, but writing the map pointer in
	; the charge path prevents a stale stock-Sonic map from winning after a
	; level/object reset.
	move.l  #Scourge_SFactor_Map,obMap(a0)

	; Keep the rolling collision identity while charging so badniks pop open.
	move.b  #2,obAnim(a0)
	move.b  #2,obNextAni(a0)

	; Preserve the direction held when the charge began. Sonic_Move runs
	; after the jump hook and can otherwise change the facing bit mid-charge.
	moveq   #0,d0
	move.b  objoff_SpinDir(a0),d0
	andi.b  #1,d0
	andi.b  #$FC,obRender(a0)
	or.b    d0,obRender(a0)

	; Play the six dedicated frames in order. The phase is reset on every
	; accepted rev, so each jump-button tap visibly plays the charge motion.
	moveq   #0,d0
	move.b  objoff_SpinPhase(a0),d0
	lsr.b   #1,d0
	cmpi.b  #5,d0
	bls.s   .phase_valid
	moveq   #5,d0
.phase_valid:
	lea     (Scourge_SFactor_SpinDashFrames).l,a1
	move.b  (a1,d0.w),d0
	move.b  d0,obFrame(a0)

	; Keep the charge animation moving for as long as Down is held. Two game
	; frames per pose keeps the motion readable, and wrapping instead of
	; saturating prevents the animation from freezing between revs.
	moveq   #0,d1
	move.b  objoff_SpinPhase(a0),d1
	addq.b  #1,d1
	cmpi.b  #12,d1
	blo.s   .phase_store
	moveq   #0,d1
.phase_store:
	move.b  d1,objoff_SpinPhase(a0)
	rts

Scourge_SFactor_SpinDashFrames:
	dc.b    Scourge_SFactor_SpinDash1,Scourge_SFactor_SpinDash2
	dc.b    Scourge_SFactor_SpinDash3,Scourge_SFactor_SpinDash4
	dc.b    Scourge_SFactor_SpinDash5,Scourge_SFactor_SpinDash6
	even

; ---------------------------------------------------------------------------
; Scourge_SpinDashDust
; Display Sonic 2's actual Spin Dash dust art from a static object. The art
; is copied once per charge into the unused VRAM gap between the HUD and the
; player sheet, so the effect does not depend on Moto Bug art being loaded in
; the current zone.
; ---------------------------------------------------------------------------
Scourge_SpinDashDust:
	move.l  a0,-(sp)
	lea     (v_dustobj).l,a1
	move.w  obX(a0),obX(a1)
	; Place the dust explicitly behind the locked facing direction.  The
	; Scourge sheet has a different anchor from Sonic's, so relying on the
	; mapping X-flip alone leaves the puff under his body.
	moveq   #0,d0
	move.b  objoff_SpinDir(a0),d0
	andi.b  #1,d0
	beq.s   .dust_behind_left
	; The S Factor ball mapping is already anchored at its side, so keep the
	; dust object on Scourge's X coordinate instead of adding a second gap.
	addi.w  #$00,obX(a1)
	bra.s   .dust_x_done
.dust_behind_left:
	subi.w  #$00,obX(a1)
.dust_x_done:
	move.w  obY(a0),obY(a1)
	; Scourge's charge frame already places his feet above the ground anchor.
	; Do not push the dust down by the stock Sonic offset.
	addi.w  #0,obY(a1)

	; Mirror the dust with Scourge. The prototype's sprite renderer uses the
	; same X-flip bit for mapping pieces and their art, so this moves the puff
	; to the correct trailing side when Scourge faces left.
	move.l  #Scourge_DustMap,obMap(a1)
	move.w  #Scourge_DustTile,obGfx(a1)
	move.b  obRender(a0),d0
	andi.b  #$07,d0
	move.b  d0,obRender(a1)
	move.b  #1,obPriority(a1)
	move.b  #32/2,obActWid(a1)

	; Start with the rising poses instead of the three ground-only setup
	; frames. This keeps the puff visibly behind Scourge from the first charge
	; frame and matches the reference effect's silhouette.
	moveq   #0,d0
	move.b  objoff_SpinPhase(a0),d0
	lsr.b   #1,d0
	andi.w  #$0007,d0
	lea     (Scourge_DustFrameOrder).l,a2
	move.b  (a2,d0.w),d0
	move.b  d0,obFrame(a1)
	cmpi.b  #0,objoff_DustKind(a1)
	bne.s   .dust_load
	cmp.b   obAniFrame(a1),d0
	beq.s   .dust_art_ready
.dust_load:
	move.b  #0,objoff_DustKind(a1)
	move.b  d0,obAniFrame(a1)
	move.l  a1,-(sp)
	if Scourge_DustDMAEnabled
	bsr.w   Scourge_LoadDustFrame
	endif
	movea.l (sp)+,a1
.dust_art_ready:

	movea.l a1,a0
	jsr     (DisplaySprite).l
	movea.l (sp)+,a0
	rts

; ---------------------------------------------------------------------------
; Load one remapped Insta-Shield art bank with FIFO-paced VRAM writes.  The
; source art comes from Sonic 3's Insta-Shield, whose palette indices are
; remapped to Scourge's white/grey palette before each word is written.
; This avoids another asynchronous DMA source while keeping the existing
; Spin Dash dust upload path unchanged.
; ---------------------------------------------------------------------------
Scourge_LoadInstaShieldFrame:
	movem.l d0-d7/a2-a5,-(sp)
	move.w  #23*16-1,d1
	lea     (Scourge_InstaShieldArt).l,a2
	cmpi.w  #3,d0
	bcs.s   .source_ready
	adda.w  #(23*tile_size),a2
	move.w  #29*16-1,d1
.source_ready:
	lea     (Scourge_InstaPaletteMap).l,a3
	lea     (vdp_control_port).l,a5
	move.w  #$8F02,(a5)
	locVRAM (Scourge_DustTile*tile_size)

.word_loop:
	; Transform the high byte.
	moveq   #0,d2
	move.b  (a2)+,d2
	moveq   #0,d3
	move.b  d2,d3
	andi.w  #$000F,d3
	move.b  (a3,d3.w),d3
	andi.w  #$00F0,d2
	lsr.w   #4,d2
	move.b  (a3,d2.w),d2
	lsl.w  #4,d2
	or.b    d3,d2

	; Transform the low byte.
	moveq   #0,d3
	move.b  (a2)+,d3
	moveq   #0,d4
	move.b  d3,d4
	andi.w  #$000F,d4
	move.b  (a3,d4.w),d4
	andi.w  #$00F0,d3
	lsr.w   #4,d3
	move.b  (a3,d3.w),d3
	lsl.w  #4,d3
	or.b    d4,d3

	lsl.w   #8,d2
	or.b    d3,d2
.wait_fifo:
	move.w  (a5),d4
	btst    #8,d4
	bne.s   .wait_fifo
	move.w  d2,(vdp_data_port).l
	dbf     d1,.word_loop

.wait_empty:
	move.w  (a5),d4
	btst    #9,d4
	beq.s   .wait_empty
	movem.l (sp)+,d0-d7/a2-a5
	rts

; ---------------------------------------------------------------------------
; Load one Spin Dash dust pose into the safe art region at VRAM $B800.
; Use the prototype's normal 68K-to-VRAM DMA command sequence, but build the
; source and length registers at runtime because this pose starts at a
; relocated ROM address above the original 1 MiB image.
; ---------------------------------------------------------------------------
Scourge_LoadDustFrame:
	movem.l d1-d5/a2/a5,-(sp)
	move.w  d0,d1
	add.w   d1,d1
	lea     (Scourge_DustSourceTiles).l,a2
	move.w  (a2,d1.w),d2
	lea     (Scourge_DustSourceCounts).l,a2
	move.w  (a2,d1.w),d3

	; Convert the selected source tile offset into a 68K word address.
	lea     (Scourge_DustArt).l,a2
	lsl.w   #5,d2
	adda.w  d2,a2

	; Do not overwrite a previous transfer. A pose is only requested when the
	; dust frame changes, but this also protects the VDP if a frame boundary
	; lands during an earlier DMA.
	lea     (vdp_control_port).l,a5
	.wait_dma:
		move.w  (a5),d5
		btst    #1,d5
		bne.s   .wait_dma

	; DMA length is the number of 16-bit words: tiles * 16 words.
	move.w  d3,d4
	lsl.w   #4,d4
	move.w  d4,d2
	lsr.w   #8,d2
	andi.w  #$00FF,d2
	ori.w   #$9400,d2
	move.w  d2,(a5)
	move.w  d4,d2
	andi.w  #$00FF,d2
	ori.w   #$9300,d2
	move.w  d2,(a5)

	; DMA source is a 23-bit 68K word address. The source pointer is in a2.
	; Register order matches the prototype writeVRAM macro: $96, $95, $97.
	move.l  a2,d5
	lsr.l   #8,d5
	lsr.l   #1,d5
	andi.w  #$00FF,d5
	ori.w   #$9600,d5
	move.w  d5,(a5)
	move.l  a2,d5
	lsr.l   #1,d5
	andi.w  #$00FF,d5
	ori.w   #$9500,d5
	move.w  d5,(a5)
	move.l  a2,d5
	swap    d5
	lsr.w   #1,d5
	andi.w  #$007F,d5
	ori.w   #$9700,d5
	move.w  d5,(a5)

	; Set VRAM destination $B800 (tile $5C0). $82 is the upper VRAM
	; address word and starts the DMA when written to the control port.
	move.w  #$7800,(a5)
	move.w  #$82,(a5)
	movem.l (sp)+,d1-d5/a2/a5
	rts

; ---------------------------------------------------------------------------
; Load the complete 24-tile supplied braking puff into the same temporary
; VRAM region used by the prototype's other short-lived effect graphics.
; ---------------------------------------------------------------------------
Scourge_LoadBrakeDustArt:
	movem.l d0-d5/a2/a5,-(sp)
	lea     (Scourge_BrakeDustArt).l,a2
	move.w  #24*16,d4

	lea     (vdp_control_port).l,a5
.wait_dma:
	move.w  (a5),d5
	btst    #1,d5
	bne.s   .wait_dma

	move.w  d4,d2
	lsr.w   #8,d2
	andi.w  #$00FF,d2
	ori.w   #$9400,d2
	move.w  d2,(a5)
	move.w  d4,d2
	andi.w  #$00FF,d2
	ori.w  #$9300,d2
	move.w  d2,(a5)

	; DMA source is the 23-bit 68K word address held in a2.
	move.l  a2,d5
	lsr.l   #8,d5
	lsr.l   #1,d5
	andi.w  #$00FF,d5
	ori.w   #$9600,d5
	move.w  d5,(a5)
	move.l  a2,d5
	lsr.l   #1,d5
	andi.w  #$00FF,d5
	ori.w   #$9500,d5
	move.w  d5,(a5)
	move.l  a2,d5
	swap    d5
	lsr.w   #1,d5
	andi.w  #$007F,d5
	ori.w   #$9700,d5
	move.w  d5,(a5)

	; Tile $5C0 is the established short-lived effect allocation ($B800).
	move.w  #$7800,(a5)
	move.w  #$82,(a5)
	movem.l (sp)+,d0-d5/a2/a5
	rts

; Sonic 2's raw dust art, beginning at its first Spin Dash tile ($70) and
; ending after the final seven-frame pose. This is 0x4A tiles / 1480 bytes.
Scourge_DustArt:
	binclude "REDACTED_LOCAL_PATH",$E00,$940
Scourge_DustArt_end:

Scourge_BrakeDustArt:
	binclude "proto_smoke_puff_art.bin"
Scourge_BrakeDustArt_end:

; ---------------------------------------------------------------------------
; Sonic 3 Insta-Shield art.  Its source uses only colour indices 0, 1, C,
; and D; the lookup below maps those to transparent, white, and Scourge's
; light greys in palette line 1.
; ---------------------------------------------------------------------------
Scourge_InstaShieldArt:
	binclude "REDACTED_LOCAL_PATH"
Scourge_InstaShieldArt_end:

Scourge_InstaPaletteMap:
	dc.b    $0,$6,$2,$3,$4,$5,$6,$7,$8,$9,$A,$B,$8,$9,$E,$F
	even

; S3K's six visible maps translated to the prototype's version-1 mappings.
; Frames 6 and 7 are the blank tail of the attack.
Scourge_InstaShieldMap: mappingsTable
	mappingsTableEntry.w Scourge_InstaShieldMap_0
	mappingsTableEntry.w Scourge_InstaShieldMap_1
	mappingsTableEntry.w Scourge_InstaShieldMap_2
	mappingsTableEntry.w Scourge_InstaShieldMap_3
	mappingsTableEntry.w Scourge_InstaShieldMap_4
	mappingsTableEntry.w Scourge_InstaShieldMap_5
	mappingsTableEntry.w Scourge_InstaShieldMap_6
	mappingsTableEntry.w Scourge_InstaShieldMap_7

Scourge_InstaShieldMap_0: spriteHeader
	spritePiece -$10, -$18, 4, 2, $00, 0, 0, 0, 0
	spritePiece -$08, -$10, 2, 2, $03, 0, 0, 0, 0
	spritePiece   $00, -$08, 1, 1, $05, 0, 0, 0, 0
Scourge_InstaShieldMap_0_End

Scourge_InstaShieldMap_1: spriteHeader
	spritePiece   $08, -$10, 2, 2, $06, 0, 0, 0, 0
	spritePiece   $00, -$08, 4, 2, $08, 0, 0, 0, 0
	spritePiece   $00,   $00, 2, 2, $0B, 0, 0, 0, 0
Scourge_InstaShieldMap_1_End

Scourge_InstaShieldMap_2: spriteHeader
	spritePiece   $00,   $00, 3, 2, $0D, 0, 0, 0, 0
	spritePiece -$08,  $10, 4, 1, $13, 0, 0, 0, 0
Scourge_InstaShieldMap_2_End

Scourge_InstaShieldMap_3: spriteHeader
	spritePiece -$18, -$10, 4, 1, $00, 0, 0, 0, 0
	spritePiece -$18, -$08, 4, 2, $04, 0, 0, 0, 0
	spritePiece -$18,   $00, 2, 3, $07, 0, 0, 0, 0
Scourge_InstaShieldMap_3_End

Scourge_InstaShieldMap_4: spriteHeader
	spritePiece -$10, -$18, 2, 2, $0D, 0, 0, 0, 0
	spritePiece   $00, -$18, 3, 4, $0F, 0, 0, 0, 0
	spritePiece   $08,  $08, 2, 2, $1B, 0, 0, 0, 0
Scourge_InstaShieldMap_4_End

Scourge_InstaShieldMap_5: spriteHeader
	spritePiece -$18, -$10, 2, 2, $1B, 1, 1, 0, 0
	spritePiece -$18, -$08, 3, 4, $0F, 1, 1, 0, 0
	spritePiece   $00,  $10, 2, 2, $0D, 1, 1, 0, 0
Scourge_InstaShieldMap_5_End

Scourge_InstaShieldMap_6: spriteHeader
Scourge_InstaShieldMap_6_End

Scourge_InstaShieldMap_7: spriteHeader
Scourge_InstaShieldMap_7_End

	even

Scourge_DustSourceTiles:
	dc.w    0,8,16,24,34,46,60
Scourge_DustSourceCounts:
	dc.w    8,8,8,10,12,14,14

Scourge_DustFrameOrder:
	dc.b    3,4,5,6,5,4,3,4
	even

Scourge_DustMap: mappingsTable
	mappingsTableEntry.w Scourge_DustMap_0
	mappingsTableEntry.w Scourge_DustMap_1
	mappingsTableEntry.w Scourge_DustMap_2
	mappingsTableEntry.w Scourge_DustMap_3
	mappingsTableEntry.w Scourge_DustMap_4
	mappingsTableEntry.w Scourge_DustMap_5
	mappingsTableEntry.w Scourge_DustMap_6

Scourge_DustMap_0: spriteHeader
	spritePiece -$20, 4, 4, 2, 0, 0, 0, 0, 0
Scourge_DustMap_0_End

Scourge_DustMap_1: spriteHeader
	spritePiece -$20, 4, 4, 2, 0, 0, 0, 0, 0
Scourge_DustMap_1_End

Scourge_DustMap_2: spriteHeader
	spritePiece -$20, 4, 4, 2, 0, 0, 0, 0, 0
Scourge_DustMap_2_End

Scourge_DustMap_3: spriteHeader
	spritePiece -$18, -$C, 1, 2, 0, 0, 0, 0, 0
	spritePiece -$20, 4, 4, 2, 2, 0, 0, 0, 0
Scourge_DustMap_3_End

Scourge_DustMap_4: spriteHeader
	spritePiece -$18, -$C, 2, 2, 0, 0, 0, 0, 0
	spritePiece -$20, 4, 4, 2, 4, 0, 0, 0, 0
Scourge_DustMap_4_End

Scourge_DustMap_5: spriteHeader
	spritePiece -$20, -$C, 3, 2, 0, 0, 0, 0, 0
	spritePiece -$20, 4, 4, 2, 6, 0, 0, 0, 0
Scourge_DustMap_5_End

Scourge_DustMap_6: spriteHeader
	spritePiece -$20, -$C, 3, 2, 0, 0, 0, 0, 0
	spritePiece -$20, 4, 4, 2, 6, 0, 0, 0, 0
Scourge_DustMap_6_End

Scourge_BrakeDustMap: mappingsTable
	mappingsTableEntry.w Scourge_BrakeDustMap_0

Scourge_BrakeDustMap_0: spriteHeader
	spritePiece -$20, 0, 4, 3, 0, 0, 0, 0, 0
	spritePiece 0, 0, 4, 3, 12, 0, 0, 0, 0
Scourge_BrakeDustMap_0_End

	even

Scourge_SonicAnimate_Normal:
	; Recreate the six bytes overwritten at F492, then enter the untouched
	; prototype animator at its next instruction.
	lea     (Ani_Sonic).l,a1
	jmp     Sonic_Animate_Return

; ---------------------------------------------------------------------------
; Airborne direction control without the stock walk-speed cap or roll-jump
; lock. The original routine clamps to v_sonspeedmax ($500 in this build) and
; exits immediately when status bit 4 is set. That discards Spin Dash speed
; on the first airborne frame. Keep normal steering, but use Scourge's
; $1FFF rolling ceiling instead.
; ---------------------------------------------------------------------------
Scourge_SonicJumpDirection:
	move.w  #$1FFF,d6
	move.w  (v_sonspeedacc).w,d5
	asl.w   #1,d5
	move.w  obVelX(a0),d0

	btst    #bitL,(v_jpadhold1).w
	beq.s   .check_right
	bset    #0,obStatus(a0)
	sub.w   d5,d0
	move.w  d6,d1
	neg.w   d1
	cmp.w   d1,d0
	bgt.s   .check_right
	move.w  d1,d0

.check_right:
	btst    #bitR,(v_jpadhold1).w
	beq.s   .store
	bclr    #0,obStatus(a0)
	add.w   d5,d0
	cmp.w   d6,d0
	blt.s   .store
	move.w  d6,d0

.store:
	move.w  d0,obVelX(a0)
	jmp     $ED88

; ---------------------------------------------------------------------------
; Airborne movement hooks for the prototype's two jump modes.  They preserve
; the normal jump-height/steering logic and only add C-only Insta-Shield input.
; ---------------------------------------------------------------------------
Scourge_SonicAir:
	jsr     (Sonic_JumpHeight).l
	jsr     (Scourge_SonicJumpDirection).l
	bsr.w   Scourge_TryInstaShield
	jmp     $E996

Scourge_SonicAir2:
	jsr     (Sonic_JumpHeight).l
	jsr     (Scourge_SonicJumpDirection).l
	bsr.w   Scourge_TryInstaShield
	jmp     $E9CE

; ---------------------------------------------------------------------------
; Start one temporary Insta-Shield attack when C is pressed in the air.
; The prototype's ReactToItem routine already treats v_invinc as both a
; defensive and offensive collision state, so no fragile collision rewrite is
; needed here.  The latch prevents repeated activation during one jump.
; ---------------------------------------------------------------------------
Scourge_TryInstaShield:
	tst.b   objoff_InstaUsed(a0)
	bne.s   .done
	tst.b   jumping(a0)
	beq.s   .done                           ; rolling off a platform is not a jump
	move.b  (v_jpadpress2).w,d0
	andi.b  #$20,d0                         ; C only; A/B remain normal input
	beq.s   .done
	tst.b   (v_invinc).w
	bne.s   .done                           ; do not stack with real invincibility
	tst.b   (v_shield).w
	bne.s   .done                           ; match Sonic 3 shield restrictions
	move.b  #1,objoff_InstaUsed(a0)
	move.b  #8,objoff_InstaTimer(a0)
	bset    #1,objoff_InstaUsed(a0)
	; Force frame 0 to upload its slash bank even if the static object slot
	; still contains a cache value from a previous level/effect.
	move.b  #$FF,(v_instaobj+obAniFrame).l
	move.b  #1,(v_invinc).w
	move.w  #2,invtime(a0)
	move.w  #sfx_Shield,d0
	jsr     (QueueSound2).l
.done:
	rts

; ---------------------------------------------------------------------------
; Scourge_SonicJump
; Spin Dash gets first refusal on jump input so the original jump routine
; cannot turn a Down + A/B/C press into a normal jump.
; ---------------------------------------------------------------------------
Scourge_SonicJump:
	; A landing ends the current jump's permission window.  Only clear the
	; global invincibility bytes if our temporary Insta-Shield is still active;
	; a normal invincibility pickup must survive a grounded frame.
	tst.b   objoff_InstaTimer(a0)
	beq.s   .clear_insta_latch
	clr.b   objoff_InstaTimer(a0)
	bclr    #1,objoff_InstaUsed(a0)
	clr.b   (v_invinc).w
	clr.w   invtime(a0)
.clear_insta_latch:
	bclr    #1,objoff_InstaUsed(a0)
	clr.b   objoff_InstaUsed(a0)

	; Once charging has started, this entire jump call belongs to the Spin
	; Dash state.  Consume it whether we are still charging or launching so
	; the prototype's normal jump code cannot add another vertical impulse.
	tst.b   objoff_2D(a0)
	bne.s   .spin_dash_call

	; On the first Down + A/B/C press, start charging before Sonic_Jump sees it.
	bsr.w   Scourge_SpinDash
	tst.b   d0
	bne.s   .return
	bra.s   .jump_input

.spin_dash_call:
	bsr.w   Scourge_SpinDash
	bra.s   .return

	; Recreate the original input test.  The six-byte hook overwrites the
	; first word of the original ANDI instruction, so EEB2 is not an
	; instruction boundary.  Enter the untouched jump body at EEB8 instead.
.jump_input:
	move.b  (v_jpadpress2).w,d0
	andi.b  #btnABC,d0
	beq.s   .return
	jmp     $EEB8

.return:
	rts

; ---------------------------------------------------------------------------
; Scourge_SpinDash
; Returns d0=1 while Down is held during a charge, otherwise d0=0.
; ---------------------------------------------------------------------------
Scourge_SpinDash:
	tst.b   objoff_2D(a0)
	beq.w   .not_active

	; Restore the facing captured at charge start before any release or
	; animation work. Left/right input during the charge cannot redirect it.
	moveq   #0,d0
	move.b  objoff_SpinDir(a0),d0
	andi.b  #1,d0
	andi.b  #$FE,obStatus(a0)
	or.b    d0,obStatus(a0)

	; A charge is grounded and remains in the normal mode until launch.  This
	; prevents the ordinary roll-mode jump handler from consuming pump taps.
	btst    #1,obStatus(a0)
	bne.w   .abort
	btst    #bitDn,(v_jpadhold2).w
	beq.w   .release

	; Bonus taps become deliberately stricter after pump 8.
	tst.b   objoff_2F(a0)
	beq.s   .window_done
	subq.b  #1,objoff_2F(a0)
.window_done:

	moveq   #0,d0
	move.b  (v_jpadpress2).w,d0
	andi.b  #btnABC,d0
	beq.s   .hold

	moveq   #0,d1
	move.b  objoff_2E(a0),d1
	cmpi.b  #8,d1
	bcs.s   .normal_pump
	beq.s   .pump_eight
	cmpi.b  #9,d1
	beq.s   .pump_nine
	bra.s   .hold

.normal_pump:
	addq.b  #1,objoff_2E(a0)
	cmpi.b  #8,objoff_2E(a0)
	bne.s   .pump_sound
	; Reaching pump 8 arms the first precision window.
	move.b  #6,objoff_2F(a0)
	bra.s   .pump_sound

.pump_eight:
	tst.b   objoff_2F(a0)
	beq.s   .prime_eight
	addq.b  #1,objoff_2E(a0)       ; pump 9
	move.b  #4,objoff_2F(a0)       ; tighter window for pump 10
	bra.s   .pump_sound

.prime_eight:
	; A late tap does not lose the charge; it must prime the window again.
	move.b  #6,objoff_2F(a0)
	bra.s   .hold

.pump_nine:
	tst.b   objoff_2F(a0)
	beq.s   .prime_nine
	addq.b  #1,objoff_2E(a0)       ; pump 10
	clr.b   objoff_2F(a0)
	bra.s   .pump_sound

.prime_nine:
	move.b  #4,objoff_2F(a0)
	bra.s   .hold

.pump_sound:
	move.w  #sfx_Roll,d0
	jsr     (QueueSound2).l
	; Restart the visible charge animation for every accepted rev.
	clr.b   objoff_SpinPhase(a0)

.hold:
	; Keep Scourge crouched in place while charging.
	clr.w   obInertia(a0)
	clr.w   obVelX(a0)
	clr.w   obVelY(a0)
	bclr    #2,obStatus(a0)
	move.b  #$0E,obHeight(a0)
	move.b  #7,obWidth(a0)
	move.b  #2,obAnim(a0)
	if Scourge_DustEnabled
	bsr.w   Scourge_SpinDashDust
	endif
	moveq   #1,d0
	rts

.release:
	; Convert the 1-10 pump count into fixed-point launch inertia.
	moveq   #0,d0
	move.b  objoff_2E(a0),d0
	add.w   d0,d0
	lea     Scourge_SpinSpeeds(pc),a1
	move.w  (a1,d0.w),d1
	btst    #0,obStatus(a0)
	beq.s   .launch_right
	neg.w   d1
.launch_right:
	clr.b   objoff_2D(a0)
	clr.b   objoff_2E(a0)
	clr.b   objoff_2F(a0)
	move.w  d1,obInertia(a0)
	move.w  d1,obVelX(a0)
	clr.w   obVelY(a0)
	; Use the locked direction and explicitly invalidate the cached charge
	; animation so the next Sonic_Animate call enters the real roll script.
	moveq   #0,d2
	move.b  objoff_SpinDir(a0),d2
	andi.b  #1,d2
	andi.b  #$FE,obStatus(a0)
	or.b    d2,obStatus(a0)
	bset    #2,obStatus(a0)
	move.b  #2,obAnim(a0)
	move.b  #0,obNextAni(a0)
	clr.b   obAniFrame(a0)
	clr.b   obTimeFrame(a0)
	move.b  #Scourge_SFactor_Roll1,obFrame(a0)
	move.b  #$FF,(v_sonframenum).w
	clr.b   objoff_SpinPhase(a0)
	clr.b   objoff_SpinDir(a0)
	moveq   #0,d0
	rts

.abort:
	; Defensive cleanup if a spring or other routine interrupts charging.
	clr.b   objoff_2D(a0)
	clr.b   objoff_2E(a0)
	clr.b   objoff_2F(a0)
	move.b  #$13,obHeight(a0)
	move.b  #9,obWidth(a0)
	moveq   #0,d0
	rts

.not_active:
	; Only start from the ground, with no horizontal direction held, and at
	; low speed.  Holding Down while already running remains ordinary rolling.
	btst    #1,obStatus(a0)
	bne.w   .inactive
	btst    #bitDn,(v_jpadhold2).w
	beq.w   .inactive
	move.b  (v_jpadhold2).w,d0
	andi.b  #btnL+btnR,d0
	bne.w   .inactive
	move.w  obInertia(a0),d0
	bpl.s   .speed_positive
	neg.w   d0
.speed_positive:
	cmpi.w  #$80,d0
	bhi.s   .inactive
	move.b  (v_jpadpress2).w,d0
	andi.b  #btnABC,d0
	beq.s   .inactive

	; First accepted tap is pump 1.
	move.b  #1,objoff_2D(a0)
	move.b  #1,objoff_2E(a0)
	clr.b   objoff_2F(a0)
	clr.b   objoff_SpinPhase(a0)
	moveq   #0,d1
	move.b  obStatus(a0),d1
	andi.b  #1,d1
	move.b  d1,objoff_SpinDir(a0)
	move.l  #Scourge_SFactor_Map,obMap(a0)
	; Force the S Factor DPLC loader to refresh the first charge frame even
	; if the previous animation happened to leave the same frame number cached.
	move.b  #$FF,(v_sonframenum).w
	clr.w   obInertia(a0)
	clr.w   obVelX(a0)
	clr.w   obVelY(a0)
	move.b  #$0E,obHeight(a0)
	move.b  #7,obWidth(a0)
	move.b  #2,obAnim(a0)
	addq.w  #5,obY(a0)
	move.b  #$FF,(v_dustobj+obAniFrame).l
	clr.b   (v_dustobj+obTimeFrame).l
	move.w  #sfx_Roll,d0
	jsr     (QueueSound2).l
	moveq   #1,d0
	rts

.inactive:
	moveq   #0,d0
	rts

	; Stronger than stock rolling speed.  Pumps 9 and 10 are the two
	; Scourge-only bonus speeds and are intentionally separated from the
	; normal progression.
Scourge_SpinSpeeds:
	dc.w    $0300,$0380,$0400,$0480,$0500,$0580,$0600,$0680,$0800,$0A00,$0C00

	end
