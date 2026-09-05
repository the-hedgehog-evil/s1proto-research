; Scourge moveset patch for the supplied 1 MiB prototype build.
; The title screen is replaced with a static black/green Scourge placeholder.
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
v_jpadpress1:   equ $FFFFF605
v_vint_routine: equ $FFFFF62A
v_plc_buffer:   equ $FFFFF680
v_levselitem:   equ $FFFFF668
v_gamemode:     equ $FFFFF600
v_player:       equ $FFFFD000
v_zone:         equ $FFFFFE10
id_SZ:          equ 4
v_lvlobjspace:  equ $FFFFD800
v_shield:       equ $FFFFFE2C
v_invinc:       equ $FFFFFE2D
QueueSound2:    equ $000011AA
ClearScreen:    equ $000010A6
sfx_Roll:       equ $00BE
sfx_Shield:     equ $00AF
sfx_Skid:       equ $00A4
; C0 is the prototype's Basaran/bat flying SFX.  Keep Insta-Shield on the
; regular SFX queue, but do not reuse the monitor shield sound/music path.
sfx_InstaShield: equ $00C0
Ani_Sonic:      equ $0000F616
Sonic_Animate_Return: equ $0000F498
Sonic_JumpHeight: equ $0000EF58
v_framecount:   equ $FFFFFE04
v_sonframenum:  equ $FFFFF766
v_sgfx_buffer:  equ $FFFFC800
f_sonframechg:  equ $FFFFF767
v_sonspeedacc:  equ $FFFFF762
v_opl_routine:  equ $FFFFF76C
v_opl_screen:   equ $FFFFF76E
v_opl_data:     equ $FFFFF770
v_objstate:     equ $FFFFFC00
v_ScourgeSpeedPhase: equ $FFFFF748 ; 0 walk, 1 sprint, 2 uncapped/figure-eight
; The title-base prototype reserves $FFFFF784-$FFFFF78F as unused level RAM.
; Keep the new action state in the player object, and reserve this block for
; Peel Out/run timers instead of borrowing camera, ring, or effect RAM.
; The charge timer is a word because 120 frames does not fit in a byte.
v_ScourgePeelTimer: equ $FFFFF784       ; word: 0..120 frames of charge
v_ScourgeRunTimer:  equ $FFFFF786       ; byte: initial launch-direction lock
; Cross-reset RAM survives the prototype's special-stage scratch clear.
; Retail Sonic 1 keeps a count plus an individual emerald list; this build
; expands that model to eight stages with one count byte and one bit per stage.
v_ScourgeEmeraldCount: equ $FFFFFE13    ; 0..8 Chaos Emeralds collected
v_ScourgeEmeraldFlags: equ $FFFFFE14    ; bit 0..7 = S1..S8 collected
v_ScourgeSpecialStage: equ $FFFFFE16    ; selected S1..S8 index, zero-based
v_ScourgeDeathEgg: equ $FFFFFE17        ; SS1 normal-level bridge is active
; Prototype GHZ deformation RAM. Rev 01 animates its cloud bands by moving
; these three fixed-point scroll accumulators, then feeding them into the
; first 64 lines of the H-scroll table. Keep the prototype's own addresses
; so the VDP uploader and other zone deformation code remain unchanged.
v_bgscroll_buffer: equ $FFFFA800
v_hscrolltablebuffer: equ $FFFFCC00
v_scrposx:       equ $FFFFF700
v_scrposy:       equ $FFFFF704
v_bgscrposx:     equ $FFFFF708
v_bgscrposy:     equ $FFFFF70C
v_bg2scrposx:    equ $FFFFF710
v_bg2scrposy:    equ $FFFFF714
v_bg3scrposx:    equ $FFFFF718
v_bg3scrposy:    equ $FFFFF71C
v_256x256:       equ $FFFF0000
v_lvllayout:     equ $FFFFA400
v_16x16:         equ $FFFFB000
v_scrshiftx:     equ $FFFFF73A
v_bgscrposy_vdp: equ $FFFFF61C
v_limitleft1:   equ $FFFFF720
v_limitright1:  equ $FFFFF722
v_limittop1:    equ $FFFFF724
v_limitbtm1:    equ $FFFFF726
v_limitleft2:   equ $FFFFF728
v_limitright2:  equ $FFFFF72A
v_limittop2:    equ $FFFFF72C
v_limitbtm2:    equ $FFFFF72E
v_limitleft3:   equ $FFFFF732
v_lookshift:    equ $FFFFF73E
v_palette_line_2: equ $FFFFFB20
v_palette_fading_line_2: equ $FFFFFBA0
ArtTile_Level:  equ $0300
; Death Egg import bridge. SS1 keeps its menu identity, but enters the
; prototype's normal level renderer because the supplied Sonic 2 Death Egg
; layout is a 128x128-chunk side-scrolling level, not a rotating SS grid.
Scourge_LevelSizeLoad: equ $00003AAE
Scourge_DeformLayers:  equ $00003DF6
Scourge_LoadTilesFromStart: equ $0000478A
Scourge_ConvertCollision:  equ $0001043C
Scourge_KosDec:        equ $00001692
Scourge_NemDec:        equ $00001236
Scourge_ColCWZ:        equ $0006A9DC
; Prototype slot 7 ($FFFFD1C0) is v_vanishsonic, so it cannot be reused for
; effect objects. Slots 4 and 5 overlap the prototype's title-card Act/oval
; slots, so the temporary objects below must keep obID clear. That prevents
; ExecuteObjects from running a stale title-card routine over their queued
; sprite data. Keep the real shield object at slot 6 untouched.
v_dustobj:      equ $FFFFD140
v_instaobj:     equ $FFFFD100
vdp_data_port:  equ $C00000
vdp_control_port: equ $C00004
v_vdp_buffer1:  equ $FFFFF60C
v_vdp_buffer2:  equ $FFFFF644
v_generictimer: equ $FFFFF614
v_collindex:    equ $FFFFF796
v_palette:      equ $FFFFFB00
v_palette_end:  equ $FFFFFB80
tile_size:      equ 32
btnUp:          equ $01
btnDn:          equ $02
btnL:           equ $04
btnR:           equ $08
btnStart:       equ $80
bitStart:       equ 7
btnABC:         equ $70
; Stable S1 backport baseline: keep Spin Dash and Insta-Shield, but leave
; Super Peel Out disabled until the Rev 01 assets/routines are ported.
Scourge_EnablePeelOut:   equ 0
Scourge_InstaButtonMask: equ btnABC
; Keep the Scourge presentation layer active while canonical level assets are
; being imported.  SS1 changes only its selected route; it must not remove the
; Scourge title or the multi-page level-select menu.
Scourge_CustomPresentation: equ 1
Scourge_BootSparkZone:      equ 0
Scourge_GHZCloudsEnabled:   equ 1
; Relocated copy of the prototype debug lists, expanded by the build step.
Scourge_DebugListsBackport: equ $103000
ReadJoypads:    equ $00000FB0
bitDn:          equ 1
bitUp:          equ 0
bitL:           equ 2
bitR:           equ 3
bitA:           equ 6
WaitForVInt:    equ $0000201C
RunPLC:         equ $000013E2
PlayLevel:      equ $000027AA
LevSel_ChgLine: equ $000029CC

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
objoff_30:      equ $30       ; special-stage item type
objoff_32:      equ $32       ; special-stage item cell pointer
objoff_InstaTimer: equ $2B    ; Insta-Shield visual/invulnerability timer
objoff_InstaUsed:  equ $2C    ; one Insta-Shield allowed per jump
jumping:        equ $3C       ; prototype flag set only by a real jump
invtime:        equ $32       ; prototype's invincibility timer word
locktime:       equ $3E       ; prototype's temporary input-lock timer
objoff_ScourgeAction: equ $39 ; 0 normal, 2 Peel Out charge, 6 launch
objoff_ScourgeActionCounter: equ $3A ; Peel Out charge / launch timer
; $30 is the prototype's flashtime field, so it must not be reused here.
; These two prototype object bytes are not read by Sonic's normal logic.
objoff_SpinPhase: equ $29    ; Spin Dash rev animation phase
objoff_SpinDir:   equ $2A    ; locked Spin Dash direction
objoff_DustKind:  equ $1F    ; static dust-slot art bank: 0=spin, 1=brake
Scourge_BrakeDustDuration: equ 6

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
; Keep the two transient effects in separate portions of that gap.  This is
; important in the prototype because its level DMA can still be finishing
; while a new effect is requested.
Scourge_DustTile:        equ $05C0
Scourge_InstaTile:       equ $05E0
; Sparkling Zone's prototype sign uses map16 blocks 377-379.  Its eight
; text tiles are contiguous in the level-art bank at $32D-$334; the border
; tiles remain untouched so the existing green sign palette is preserved.
Scourge_SparklingSignTile: equ $032D
DisplaySprite:          equ $0000874C
; Diagnostic switch: keep the dust code assembled, but allow a clean
; no-dust run to isolate the VDP upload/queue path from player animation.
Scourge_DustEnabled:    equ 1
Scourge_DustDMAEnabled: equ 1

	org 0
		; Preserve the prototype's first two level-select palettes.  The stock
		; selected-cell attribute is $C680, which selects palette 2 at $1C7C.
	binclude "scourge_title_base_v1.bin",$0,$1C5C

	if Scourge_CustomPresentation
		; Palette 1 is the availability color for entries with a playable
		; prototype route.  The normal level-select palette uses cyan here;
		; keep the same visible font indices but make them Genesis green.
		binclude "scourge_title_base_v1.bin",$1C5C,$1C5E-$1C5C
		dc.w    $00E0
		binclude "scourge_title_base_v1.bin",$1C60,$1C68-$1C60
		dc.w    $00E0
		binclude "scourge_title_base_v1.bin",$1C6A,$1C7C-$1C6A
	else
		binclude "scourge_title_base_v1.bin",$1C5C,$1C7C-$1C5C
	endif

	if Scourge_CustomPresentation
		; Palette 2 was blank in the prototype, so its selected text rendered
		; black.  The font uses palette indices 1 and 6 for visible glyph pixels;
		; make only those entries yellow for the active cell.
		org $1C7C
		dc.w    $0000,$00EE,$0000,$0000,$0000,$0000,$00EE,$0000
		dc.w    $0000,$0000,$0000,$0000,$0000,$0000,$0000,$0000
	else
		binclude "scourge_title_base_v1.bin",$1C7C,$1C9C-$1C7C
	endif
	org $1C9C
	binclude "scourge_title_base_v1.bin",$1C9C,$254C-$1C9C

	if Scourge_CustomPresentation
		; Replace the prototype's animated title entry. The six-byte jump skips
		; the broken Sonic/logo object setup completely.
		org $254C
		jmp (Scourge_Title).l
	else
		binclude "scourge_title_base_v1.bin",$254C,$25FE-$254C
	endif

	if Scourge_CustomPresentation
		org $2552
		binclude "scourge_title_base_v1.bin",$2552,$25FE-$2552
	endif

	org $25FE

	if Scourge_BootSparkZone
		; Start the normal game in Sparkling Zone Act 1.  v_zone is a packed
		; (zone, act) word, so Sparkling/Act 1 is $0400, not $0004.
		move.w  #$0400,(v_zone).w
	else
		binclude "scourge_title_base_v1.bin",$25FE,$2604-$25FE
	endif

	org $2604
	binclude "scourge_title_base_v1.bin",$2604,$2724-$2604

	if Scourge_CustomPresentation
		; The prototype's level-select entry only clears Plane B.  ClearScreen
		; also clears Plane A and the title sprite buffer, removing the title
		; foreground and Sonic that otherwise remain visible behind the menu.
		org $2724
		jsr (Scourge_LevelSelectClear).l
		nop
		nop
	else
		binclude "scourge_title_base_v1.bin",$2724,$273C-$2724
	endif
	if Scourge_CustomPresentation
		org $272E
		binclude "scourge_title_base_v1.bin",$272E,$273C-$272E
	endif

	if Scourge_CustomPresentation
		; Replace the stock 20-row level-select loop with the two-column menu
		; below. The original title setup still calls this through the main game
		; mode dispatcher, so the replacement returns normally after a choice.
		org $273C
		jmp (Scourge_LevelSelect).l
	else
		binclude "scourge_title_base_v1.bin",$273C,$27CE-$273C
	endif
	if Scourge_CustomPresentation
		org $2742
		binclude "scourge_title_base_v1.bin",$2742,$27CE-$2742
	endif

	if Scourge_CustomPresentation
		; Preserve the complete prototype level-select order.  Sparkling remains
		; the normal boot zone above, but the level select must still retain GHZ1
		; in its first slot so every zone remains reachable.
		dc.b    0,0					; first level-select entry: Green Hill 1
	else
		binclude "scourge_title_base_v1.bin",$27CE,$27D0-$27CE
	endif

	; Copy the original stream up to the level-art-load hook.  The custom
	; presentation profile enables the prototype-disabled third Scrap Brain /
	; Clock Work act; the clean profile leaves the canonical prototype bytes.
	org $27D0
	if Scourge_CustomPresentation
		binclude "scourge_title_base_v1.bin",$27D0,$27F0-$27D0
		dc.b    5,2					; SBZ/CWZ3: enable Act 3 (zero-based act 2)
	else
		binclude "scourge_title_base_v1.bin",$27D0,$292C-$27D0
	endif
	if Scourge_CustomPresentation
		org $27F2
		binclude "scourge_title_base_v1.bin",$27F2,$292C-$27F2
	endif

	if Scourge_CustomPresentation
		; The initial title-screen setup calls LevSelTextLoad once. Redirect it to
		; the two-column renderer; the renderer returns to the original caller.
		org $292C
		jmp (Scourge_LevelSelectDraw).l
	else
		binclude "scourge_title_base_v1.bin",$292C,$2CC8-$292C
		; Keep the replacement JSR inside the original byte range. The bytes
		; between its return address and $2CDC are still preserved from base.
		org $2CC8
		jsr (Scourge_LevelSetup).l
		binclude "scourge_title_base_v1.bin",$2CCE,$2CDC-$2CCE
	endif
	if Scourge_CustomPresentation
		org $2932
		binclude "scourge_title_base_v1.bin",$2932,$297A-$2932

		; Use the same tile attributes for every row so the selector is plain
		; white instead of changing the selected row's palette/flip attributes.
		org $297A
		move.w  #$E680,d3
		org $297E
		binclude "scourge_title_base_v1.bin",$297E,$2992-$297E
		org $2992
		move.w  #$E680,d3
		org $2996
		binclude "scourge_title_base_v1.bin",$2996,$29E8-$2996

		; Two-column 24-character rows. The first nine rows contain all 18 zone
		; acts, and the last five rows contain S1-S8 plus the selectable F entry.
		; The final six rows are blanked by the renderer, leaving the screen clean.
		org $29E8
	charset ' ', $FF
	charset '0','9',$00
	charset '$', $0A
	charset '-', $0B
	charset '=', $0C
	charset '>', $0D
	charset 'Y','Z',$0F
	charset 'A','X',$11

	dc.b "Z1 A1       ","Z4 A1       "
	dc.b "Z1 A2       ","Z4 A2       "
	dc.b "Z1 A3       ","Z4 A3       "
	dc.b "Z2 A1       ","Z5 A1       "
	dc.b "Z2 A2       ","Z5 A2       "
	dc.b "Z2 A3       ","Z5 A3       "
	dc.b "Z3 A1       ","Z6 A1       "
	dc.b "Z3 A2       ","Z6 A2       "
	dc.b "Z3 A3       ","Z6 A3       "
	dc.b "S1          ","S6          "
	dc.b "S2          ","S7          "
	dc.b "S3          ","S8          "
	dc.b "S4          ","F           "
	dc.b "S5          ","            "
	dc.b "            ","            "
	dc.b "            ","            "
	dc.b "            ","            "
	dc.b "            ","            "
	dc.b "            ","            "
	dc.b "            ","            "
		charset
	endif
	if Scourge_CustomPresentation
		org $2BC8
		binclude "scourge_title_base_v1.bin",$2BC8,$2CC8-$2BC8
		org $2CC8
		jsr (Scourge_LevelSetup).l
		binclude "scourge_title_base_v1.bin",$2CCE,$2CDC-$2CCE
	endif

	if Scourge_CustomPresentation
		; LoadTilesFromStart has just finished loading Sparkling's level art at
		; this point in the prototype.  Replace only the sign's eight text tiles
		; before the original (unused) collision conversion call runs.
		org $2CDC
		jsr (Scourge_PatchSparklingSign).l
	else
		binclude "scourge_title_base_v1.bin",$2CDC,$2CE2-$2CDC
	endif

	org $2CE2
	if Scourge_GHZCloudsEnabled
		binclude "scourge_title_base_v1.bin",$2CE2,$3E58-$2CE2
		; Replace only the prototype GHZ deformation entry. The replacement
		; below keeps the prototype's foreground, hill, and water helpers but adds
		; the three Rev 01 cloud scroll bands at the top of the H-scroll table.
		org $3E58
		jmp (Scourge_Deform_GHZ).l
		binclude "scourge_title_base_v1.bin",$3E5E,$87BE-$3E5E
	else
		binclude "scourge_title_base_v1.bin",$2CE2,$87BE-$2CE2
	endif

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
	binclude "scourge_title_base_v1.bin",$87CA,$89EE-$87CA

	; ObjPosLoad normally reads Clock Work's object stream after the bridge
	; aliases SS1 to the normal level engine. Suppress those objects for the
	; first visual import; the Sonic 2 object ABI is not the prototype ABI.
	org $89EE
	jmp (Scourge_ObjPosLoad).l
	binclude "scourge_title_base_v1.bin",$89F4,$E8D6-$89F4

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

	; Redirect both prototype DebugMode table lookups to the expanded table
	; emitted by the build script. The original table remains untouched.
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
	binclude "scourge_title_base_v1.bin",$FB52,$10B70-$FB52

	; Extend the special-stage item path without disturbing the stock level
	; loader. The prototype's $13 cells are emeralds, but its object routine
	; only handles rings, bumpers, goals, and direction blocks.
	org $10B70
	jmp (Scourge_SS_Load).l
	org $10B76
	binclude "scourge_title_base_v1.bin",$10B76,$110DE-$10B76
	org $110DE
	jmp (Scourge_SSCheckItems).l
	org $110E4
	binclude "scourge_title_base_v1.bin",$110E4,$11E8E-$110E4

	; Redirect both prototype DebugMode table lookups to the expanded table
	; emitted by the build script. The original table remains untouched.
	org $11E8E
	lea (Scourge_DebugListsBackport).l,a2
	org $11EBE
	lea (Scourge_DebugListsBackport).l,a2
	org $11EC4
	binclude "scourge_title_base_v1.bin",$11EC4,$100000-$11EC4

; Keep the new code outside the original 1 MiB image.
	org $100000

; ---------------------------------------------------------------------------
; Static Scourge title screen
; ---------------------------------------------------------------------------
; The prototype's original title screen builds several animated Sonic/logo
; objects and streams their graphics through the title VInt.  Its animation
; data is not compatible with the current Scourge art, so this temporary title
; never enters that object path.  It uses the existing menu font, a black
; palette, and a single centered green line instead.
Scourge_Title:
	lea     (vdp_control_port).l,a6
	; Keep the prototype's VBlank-enable bit in VDP register 1.  $8114
	; leaves the title unable to return from WaitForVInt; normal setup is $8134.
	move.w  #$8134,(v_vdp_buffer1).w
	move.w  #$8134,(a6)
	move.w  #$8200+($C000>>10),(a6)
	move.w  #$8400+($E000>>13),(a6)
	move.w  #$9000+%0001,(a6)
	move.w  #$9200,(a6)
	move.w  #$8B00+%0011,(a6)
	move.w  #$8700,(a6)
	disable_display

	jsr     (ClearScreen).l
	fillVRAM 0, 0, tile_size

	; Clear CRAM, then make the two visible menu-font indices green.
	lea     (v_palette).w,a0
	moveq   #0,d0
	moveq   #64-1,d1
.clear_palette:
	move.w  d0,(a0)+
	dbf     d1,.clear_palette
	move.w  #$00E0,(v_palette+2).w
	move.w  #$00E0,(v_palette+$0C).w

	; Load the prototype's existing 41-tile menu font at VRAM tile $680.
	lea     (vdp_control_port).l,a6
	move.l  #$50000003,(a6)
	lea     $000005EA.l,a0
	lea     (vdp_data_port).l,a6
	move.w  #656-1,d0
.load_font:
	move.w  (a0)+,(a6)
	dbf     d0,.load_font

	; Center the 20-character title on row 13 of the 40-column plane.
	locVRAM $C694
	lea     (Scourge_TitleText).l,a0
	moveq   #20-1,d0
.draw_title:
	move.w  (a0)+,(a6)
	dbf     d0,.draw_title

	move.w  #720,(v_generictimer).w
	move.b  #$02,(v_vint_routine).w
	enable_display
	enable_ints

	.title_loop:
	move.b  #$02,(v_vint_routine).w
	jsr     (WaitForVInt).l
	jsr     (ReadJoypads).l
	move.b  (v_jpadhold1).w,d0
	; Do not let a held jump button skip the title. C is only a modifier;
	; Start is the actual confirm input for both normal play and level select.
	btst    #bitStart,d0
	bne.s   .start_game
	; The timer is only an idle fallback; it must not block a real Start press.
	tst.w   (v_generictimer).w
	bne.s   .title_loop
	bra.s   .play_game

.start_game:
	; Holding C while pressing Start opens the Scourge level-select menu.
	move.b  (v_jpadhold1).w,d1
	btst    #5,d1
	beq.s   .play_game
	andi.b  #btnStart,d1
	beq.s   .play_game
	bne.s   .level_select

.play_game:
	move.w  #$0400,(v_zone).w
	jmp     (PlayLevel).l

.level_select:
	; $2700 is the original level-select setup. The existing patch then
	; redirects its text draw and loop to the two-column Scourge menu.
	jmp     $00002700

Scourge_TitleText:
	dc.w    $06A3,$0693,$069F,$06A5,$06A2,$0697,$0695,$0000
	dc.w    $06A4,$0698,$0695,$0000,$0698,$0695,$0694,$0697
	dc.w    $0695,$0698,$069F,$0697
	even

; ---------------------------------------------------------------------------
; Sparkling Zone sign art patch.
; The prototype sign is a 48x16 tile arrangement whose border is already
; green in the Scourge palette.  Only its eight contiguous text tiles are
; rewritten, changing the original "GoGo" glyphs to blue "SEGA" glyphs.
; This runs after the level art load, so it cannot affect title, HUD, sprite,
; dust, or Insta-Shield graphics.
; ---------------------------------------------------------------------------
Scourge_LevelSelectClear:
	; Clear both nametables and the title sprite buffer first.
	jsr     (ClearScreen).l
	; Plane cells are filled with tile 0, but the prototype leaves Sega-screen
	; pixels in that tile. Zero it so the cleared level-select screen is solid
	; black instead of showing repeated colored flecks at the tile boundary.
	fillVRAM 0, 0, tile_size
	rts

; ---------------------------------------------------------------------------
; Two-column level-select menu
; ---------------------------------------------------------------------------
; Rows are arranged as:
;   Z1/Z4, Z1/Z4, Z1/Z4, Z2/Z5, Z2/Z5, Z2/Z5, Z3/Z6, Z3/Z6, Z3/Z6
;   S1/S6, S2/S7, S3/S8, S4/F, S5/blank
; Up/down moves by a row and left/right changes columns. This keeps every
; requested destination on one screen instead of hiding the last entries
; below the visible 224-pixel display.
Scourge_LevelSelect:
	move.w  #0,(v_levselitem).w
	jsr     (Scourge_LevelSelectDraw).l

.loop:
	move.b  #4,(v_vint_routine).w
	jsr     (WaitForVInt).l
	jsr     (Scourge_LevelSelectControls).l
	jsr     (RunPLC).l
	tst.l   (v_plc_buffer).w
	bne.s   .loop
	move.b  (v_jpadpress1).w,d0
	; C is the title-screen modifier for opening this menu. Do not treat the
	; held modifier as a selection confirmation; only a fresh Start confirms.
	andi.b  #btnStart,d0
	beq.s   .loop

	moveq   #0,d0
	move.w  (v_levselitem).w,d0
	add.w   d0,d0
	lea     (Scourge_LevelSelectRoutes).l,a1
	move.w  (a1,d0.w),d0
	move.w  d0,d1
	lsr.w   #8,d1
	cmpi.b  #$07,d1
	bne.s   .normal_level

	; Special stages use a stable DemoDataPtr-compatible zone value. The
	; selected S1-S8 number is kept separately for emerald bit assignment.
	move.b  d0,(v_ScourgeSpecialStage).w
	tst.b   d0
	bne.s   .rotating_special_stage
	; SS1 is the imported Sonic 2 Death Egg Zone. The prototype's rotating
	; special-stage loader cannot consume a normal 128x128 level layout, so
	; this one menu slot intentionally enters the normal-level renderer while
	; retaining SS1 as the user-facing stage code.
	move.b  #1,(v_ScourgeDeathEgg).w
	move.w  #$0500,(v_zone).w          ; internal CWZ/Zone 5 engine alias
	move.b  #$0C,(v_gamemode).w        ; id_Level
	jmp     (PlayLevel).l

.rotating_special_stage:
	clr.b   (v_ScourgeDeathEgg).w
	move.w  #$0600,(v_zone).w
	move.b  #$10,(v_gamemode).w
	rts

.normal_level:
	clr.b   (v_ScourgeDeathEgg).w
	move.w  d0,(v_zone).w
	jmp     (PlayLevel).l

Scourge_LevelSelectControls:
	move.b  (v_jpadpress1).w,d1
	andi.b  #btnUp+btnDn+btnL+btnR,d1
	beq.s   .done
	move.w  (v_levselitem).w,d0

	btst    #bitUp,d1
	beq.s   .check_down
	move.w  d0,d2
	subq.w  #2,d2
	bhs.s   .store
	moveq   #24,d2
	btst    #0,d0
	beq.s   .store
	addq.w  #1,d2
	bra.s   .store

.check_down:
	btst    #bitDn,d1
	beq.s   .check_left
	move.w  d0,d2
	addq.w  #2,d2
	cmpi.w  #27,d2
	blo.s   .store
	moveq   #0,d2
	btst    #0,d0
	beq.s   .store
	addq.w  #1,d2
	bra.s   .store

.check_left:
	btst    #bitL,d1
	beq.s   .check_right
	btst    #0,d0
	beq.s   .done
	move.w  d0,d2
	subq.w  #1,d2
	bra.s   .store

.check_right:
	btst    #bitR,d1
	beq.s   .done
	btst    #0,d0
	bne.s   .done
	move.w  d0,d2
	addq.w  #1,d2
	cmpi.w  #27,d2
	bhs.s   .done

.store:
	cmp.w   d0,d2
	beq.s   .done
	move.w  d2,(v_levselitem).w
	jsr     (Scourge_LevelSelectDraw).l
.done:
	rts

Scourge_LevelSelectDraw:
	movem.l d0-d7/a0-a6,-(sp)
	lea     (vdp_data_port).l,a6
	lea     $000029E8.l,a1
	lea     (Scourge_LevelSelectPlayable).l,a0
	move.l  #$62100003,d4             ; VRAM $E210, first visible row
	moveq   #0,d6
	moveq   #20-1,d7

.draw_row:
	; Draw each 12-character cell independently. The old renderer colored the
	; complete 24-character row, which made the unrelated opposite-column
	; entry look selected too.
	move.l  d4,4(a6)
	move.w  #$E680,d3
	moveq   #0,d5
	move.w  d6,d5
	add.w   d5,d5
	tst.b   (a0,d5.w)
	beq.s   .left_status_done
	move.w  #$A680,d3                 ; green: playable prototype route
.left_status_done:
	move.w  (v_levselitem).w,d0
	move.w  d0,d5
	lsr.w   #1,d5
	cmp.w   d6,d5
	bne.s   .left_normal
	btst    #0,d0
	bne.s   .left_normal
	move.w  #$C680,d3
	.left_normal:
	jsr     (Scourge_LevelSelectDrawCell).l

	move.l  d4,d5
	addi.l  #$180000,d5                ; 12 tile columns to the right
	move.l  d5,4(a6)
	move.w  #$E680,d3
	moveq   #0,d5
	move.w  d6,d5
	add.w   d5,d5
	addq.w  #1,d5
	tst.b   (a0,d5.w)
	beq.s   .right_status_done
	move.w  #$A680,d3                 ; green: playable prototype route
.right_status_done:
	move.w  (v_levselitem).w,d0
	move.w  d0,d5
	lsr.w   #1,d5
	cmp.w   d6,d5
	bne.s   .right_normal
	btst    #0,d0
	beq.s   .right_normal
	move.w  #$C680,d3
	.right_normal:
	jsr     (Scourge_LevelSelectDrawCell).l

	addi.l  #$800000,d4
	addq.w  #1,d6
	dbf     d7,.draw_row
	movem.l (sp)+,d0-d7/a0-a6
	rts

Scourge_LevelSelectDrawCell:
	moveq   #12-1,d2
.cell_loop:
	moveq   #0,d0
	move.b  (a1)+,d0
	bpl.s   .cell_char
	move.w  #0,(a6)
	dbf     d2,.cell_loop
	rts
.cell_char:
	add.w   d3,d0
	move.w  d0,(a6)
	dbf     d2,.cell_loop
	rts

; Zone/act words are packed as (zone, zero-based act). Special entries use
; zone $07 as a private selector and are converted to v_zone=$0600 above.
; F deliberately aliases the existing playable CWZ3 data ($0502) because
; the prototype has no valid Zone 6 headers, object positions, or collision.
Scourge_LevelSelectRoutes:
	dc.w    $0000,$0300,$0001,$0301,$0002,$0302
	dc.w    $0100,$0400,$0101,$0401,$0102,$0402
	dc.w    $0200,$0500,$0201,$0501,$0202,$0502
	dc.w    $0700,$0705,$0701,$0706,$0702,$0707
	dc.w    $0703,$0502,$0704

; One byte per visible menu cell: 1 means the route has a playable
; prototype surface, 0 means reserved/planning-only.  The selected cell is
; still yellow; green is shown when a playable entry is not selected.
Scourge_LevelSelectPlayable:
	dc.b    1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1
	dc.b    1,1,1,1,1,1,1,1,1,1
	even

; ---------------------------------------------------------------------------
; Special-stage emerald collection
; ---------------------------------------------------------------------------
; SS_1 is the only physical layout in this prototype, so all eight menu
; slots currently share it. The stage selector still gives each slot its own
; persistent emerald bit and can later be paired with eight custom layouts.
Scourge_SS_Load:
	; Execute the original SS_Load body after its six-byte entry hook.
	jmp     $00010B76

Scourge_SSCheckItems:
	move.b  objoff_30(a0),d0
	beq.s   .timers
	cmpi.b  #$13,d0                         ; emerald cell in the layout
	bne.s   .stock_item
	movea.l objoff_32(a0),a1
	clr.b   (a1)                            ; remove collected emerald cell
	clr.b   objoff_30(a0)
	jsr     (Scourge_AwardEmerald).l
	move.w  #sfx_Roll,d0
	jsr     (QueueSound2).l
	rts

.stock_item:
	; Original nonzero path branches to Obj09_ChkBumper.
	jmp     $000110FE
.timers:
	; Original zero path starts with the two timer decrements.
	jmp     $000110E4

Scourge_AwardEmerald:
	moveq   #0,d0
	move.b  (v_ScourgeSpecialStage).w,d0
	cmpi.b  #8,d0
	bhs.s   .done
	btst    d0,(v_ScourgeEmeraldFlags).w
	bne.s   .done
	bset    d0,(v_ScourgeEmeraldFlags).w
	cmpi.b  #8,(v_ScourgeEmeraldCount).w
	bhs.s   .done
	addq.b  #1,(v_ScourgeEmeraldCount).w
.done:
	rts

Scourge_PatchSparklingSign:
	cmpi.b  #id_SZ,(v_zone).w
	bne.s   .collision
	bsr.w   Scourge_WriteSparklingSign
.collision:
	; The hook replaced the original six-byte JSR at $2CDC.
	jmp     $0001043C

Scourge_WriteSparklingSign:
	movem.l d0-d3/a0-a1,-(sp)
	lea     (Scourge_SegaSignArt).l,a0
	lea     (vdp_control_port).l,a1
	move.w  #$8F02,(a1)
	locVRAM (Scourge_SparklingSignTile*tile_size)
	move.w  #((8*tile_size)/2)-1,d0
.word_loop:
	; Wait for one FIFO slot.  The sign is written as a small synchronous
	; transfer instead of using DMA, avoiding the prototype's level DMA state.
	move.w  (a1),d1
	btst    #8,d1
	bne.s   .word_loop
	move.w  (a0)+,(vdp_data_port).l
	dbf     d0,.word_loop
.wait_empty:
	move.w  (a1),d1
	btst    #9,d1
	beq.s   .wait_empty

	; The Good Luck sign is the nine-tile panel immediately after SEGA.
	lea     (Scourge_ChaosGoodLuckArt).l,a0
	locVRAM (($0335)*tile_size)
	move.w  #((9*tile_size)/2)-1,d0
.goodluck_word_loop:
	move.w  (a1),d1
	btst    #8,d1
	bne.s   .goodluck_word_loop
	move.w  (a0)+,(vdp_data_port).l
	dbf     d0,.goodluck_word_loop
.goodluck_wait_empty:
	move.w  (a1),d1
	btst    #9,d1
	beq.s   .goodluck_wait_empty

	; The reading sign is the earlier 13-tile vertical panel.  Its source art
	; is uploaded separately so the actual SEGA sign remains untouched.
	lea     (Scourge_ScourgeSignArt).l,a0
	locVRAM (($0320)*tile_size)
	move.w  #((13*tile_size)/2)-1,d0
.reading_word_loop:
	move.w  (a1),d1
	btst    #8,d1
	bne.s   .reading_word_loop
	move.w  (a0)+,(vdp_data_port).l
	dbf     d0,.reading_word_loop
.reading_wait_empty:
	move.w  (a1),d1
	btst    #9,d1
	beq.s   .reading_wait_empty
	movem.l (sp)+,d0-d3/a0-a1
	rts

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
	; Keep the one-use latch set until Scourge lands.  A monitor or projectile
	; may cancel the flash, but it must not give the same jump a second use.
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
	; Only the grounded charge is a non-roll action. After release, normal
	; rolling remains available during the high-speed run.
	cmpi.b  #2,objoff_ScourgeAction(a0)
	beq.s   .charging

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
	bne.w   .other_display
	tst.b   objoff_2D(a0)
	bne.s   .lock_charge_facing
	cmpi.b  #2,objoff_ScourgeAction(a0)
	beq.s   .lock_charge_facing
	bra.s   .player_display
.lock_charge_facing:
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
	; The temporary Insta-Shield borrows the normal invincibility flag only
	; for collision compatibility.  Clear that borrowed state as soon as the
	; visual timer expires, before the prototype's normal Sonic_Display tail
	; can interpret invtime == 0 as "restart the zone music".
	tst.b   objoff_InstaTimer(a0)
	bne.s   .insta_state_live
	btst    #1,objoff_InstaUsed(a0)
	beq.s   .check_insta_landing
	clr.b   (v_invinc).w
	clr.w   invtime(a0)
.check_insta_landing:
	; The latch is a per-jump permission, not a per-animation permission.
	; Only a grounded frame may make C usable again.
	btst    #1,obStatus(a0)
	bne.s   .insta_state_live
	btst    #1,objoff_InstaUsed(a0)
	beq.s   .insta_state_live
	clr.b   objoff_InstaUsed(a0)
	clr.b   objoff_InstaTimer(a0)
	clr.b   (v_invinc).w
	clr.w   invtime(a0)
.insta_state_live:
	jmp     $E8E8

.other_display:
	jmp     $E8DC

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
	; This is a directly queued render-only object, not an executable object.
	; Slot 4 is reused by the prototype title card, so never let its stale ID
	; move the shield after it has been queued.
	clr.b   obID(a1)
	move.w  obX(a0),obX(a1)
	move.w  obY(a0),obY(a1)
	move.l  #Scourge_InstaShieldMap,obMap(a1)
	move.w  #Scourge_InstaTile,obGfx(a1)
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
; frames. Normal movement stays on the prototype animation/map path until
; the separate Peel Out runner sheet is wired without mixing map formats.
; ---------------------------------------------------------------------------
Scourge_SonicAnimate:
	cmpa.w  #(v_player&$FFFF),a0
	bne.w   Scourge_SonicAnimate_PrototypeNormal
	tst.b   objoff_2D(a0)
	bne.w   Scourge_SonicAnimate_SpinDash

	; Ordinary walking/running/jumping uses the prototype's original map and
	; animation table. Do not select the special S Factor map here: its frame
	; range is intentionally limited to Scourge's roll/Spin Dash sheet.
	jmp     Scourge_SonicAnimate_PrototypeNormal

Scourge_SonicAnimate_SpinDash:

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
	; Slot 5 is also shared with the prototype title-card oval. Dust is a
	; render-only queue entry and must not execute whatever stale object ID is
	; left there during the title-card-to-level transition.
	clr.b   obID(a1)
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
	; Spin Dash and braking dust share one temporary VRAM bank. If a braking
	; puff owned the slot, force the spin-dash art upload before displaying it.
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
	; Dust uses a 68K-to-VRAM DMA transfer.  Do not touch the VDP FIFO or
	; change its address while that transfer is still active; doing so can
	; redirect writes into unrelated art such as rings and explosions.
.wait_dma:
	move.w  (a5),d4
	btst    #1,d4
	bne.s   .wait_dma
	move.w  #$8F02,(a5)
	locVRAM (Scourge_InstaTile*tile_size)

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
; This intentionally uses the same FIFO-paced path as the Insta-Shield.
; The prototype's VInt can start a sprite/palette transfer while the main
; loop is still running; an asynchronous dust DMA then changes the VDP
; address underneath that transfer and makes rings, explosions, and level
; tiles appear corrupted.  A synchronous upload is slower but deterministic.
; ---------------------------------------------------------------------------
Scourge_LoadDustFrame:
	movem.l d1-d6/a2-a5,-(sp)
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

	lea     (vdp_control_port).l,a5
	move.w  #$8F02,(a5)
	locVRAM (Scourge_DustTile*tile_size)
	move.w  d3,d6
	lsl.w   #4,d6
	subq.w  #1,d6
.word_loop:
	move.w  (a2)+,d2
.wait_fifo:
	move.w  (a5),d4
	btst    #8,d4
	bne.s   .wait_fifo
	move.w  d2,(vdp_data_port).l
	dbf     d6,.word_loop
.wait_empty:
	move.w  (a5),d4
	btst    #9,d4
	beq.s   .wait_empty
	movem.l (sp)+,d1-d6/a2-a5
	rts

; ---------------------------------------------------------------------------
; Scourge braking dust
; ---------------------------------------------------------------------------
; The prototype's two stop branches remain responsible for the normal stop
; animation and skid sound. These hooks add only a render-only puff in the
; shared dust slot, with a separate art bank so the existing Sonic 2 Spin
; Dash dust can continue to use its own mappings.
Scourge_BrakeLeft:
	move.b  #$0D,obAnim(a0)
	bclr    #0,obStatus(a0)
	move.w  #sfx_Skid,d0
	jsr     (QueueSound2).l
	bsr.w   Scourge_StartBrakingDust
	rts

Scourge_BrakeRight:
	move.b  #$0D,obAnim(a0)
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
	move.b  #$FF,objoff_DustKind(a1)
	move.b  #Scourge_BrakeDustDuration,obTimeFrame(a1)
.done:
	movea.l (sp)+,a0
	rts

Scourge_BrakingDustDisplay:
	; Spin Dash owns the shared slot while charging.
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

; Upload the 24-tile braking puff synchronously to the same temporary VRAM
; bank used by Spin Dash dust. Waiting for an earlier DMA protects the VDP
; address and keeps level/HUD transfers from being redirected.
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
	ori.w   #$9300,d2
	move.w  d2,(a5)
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

; The upper-right Sparkling panel is the prototype's SEGA sign.  Keep its
; original lettering; CHAOS belongs on the separate Good Luck panel below.
Scourge_SegaSignArt:
	; $32D: S upper
	dc.b	$77,$77,$77,$77,$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC
	dc.b	$99,$EE,$EE,$99,$CE,$EC,$CC,$CC,$EE,$AA,$AA,$AA,$CE,$EE,$EC,$CC
	; $32E: S lower
	dc.b	$CC,$CC,$CE,$EC,$AA,$AA,$AA,$EE,$EE,$CC,$CE,$EC,$9E,$EE,$EE,$99
	dc.b	$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC,$77,$77,$77,$77
	; $32F: E upper
	dc.b	$77,$77,$77,$77,$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC
	dc.b	$9E,$EE,$EE,$E9,$EE,$CC,$CC,$CC,$EE,$AA,$AA,$AA,$EE,$EE,$EE,$CC
	; $330: G upper
	dc.b	$77,$77,$77,$77,$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC
	dc.b	$99,$EE,$EE,$99,$CE,$EC,$CC,$CC,$EE,$AA,$AA,$AA,$EE,$CE,$EE,$EC
	; $331: E lower
	dc.b	$EE,$CC,$CC,$CC,$EE,$AA,$AA,$AA,$EE,$CC,$CC,$CC,$9E,$EE,$EE,$E9
	dc.b	$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC,$77,$77,$77,$77
	; $332: G lower
	dc.b	$EE,$CC,$CE,$EC,$EE,$AA,$AE,$EA,$CE,$EC,$CE,$EC,$99,$EE,$EE,$99
	dc.b	$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC,$77,$77,$77,$77
	; $333: A upper
	dc.b	$77,$77,$77,$77,$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC
	dc.b	$99,$9E,$E9,$99,$CC,$EE,$EE,$CC,$AE,$EA,$AE,$EA,$EE,$CC,$CC,$EE
	; $334: A lower
	dc.b	$EE,$CC,$CC,$EE,$EE,$EE,$EE,$EE,$EE,$CC,$CC,$EE,$EE,$99,$99,$EE
	dc.b	$CC,$CC,$CC,$CC,$88,$88,$88,$88,$CC,$CC,$CC,$CC,$77,$77,$77,$77
	even

; The horizontal prototype sign is a 4x2 tile panel.  Use a compact
; five-letter font so it can say CHAOS without widening the existing map16
; block.  This data is uploaded at $335 for the Good Luck panel; its tile
; order follows that panel's existing map16 lettering order.
Scourge_ChaosGoodLuckArt:
	; $335: top-left
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	dc.b	$77,$EE,$E7,$7E
	dc.b	$8E,$88,$88,$8E
	dc.b	$CE,$CC,$CC,$CE
	dc.b	$8E,$88,$88,$8E
	; $32E: bottom-left
	dc.b	$7E,$77,$77,$7E
	dc.b	$8E,$88,$88,$8E
	dc.b	$CC,$EE,$EC,$CE
	dc.b	$88,$88,$88,$88
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	; $32F: second top tile
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	dc.b	$77,$7E,$77,$EE
	dc.b	$88,$8E,$8E,$88
	dc.b	$CC,$CE,$CE,$CC
	dc.b	$EE,$EE,$8E,$EE
	; $330: third top tile
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	dc.b	$E7,$77,$EE,$E7
	dc.b	$8E,$8E,$88,$8E
	dc.b	$CE,$CE,$CC,$CE
	dc.b	$EE,$8E,$88,$8E
	; $331: second bottom tile
	dc.b	$77,$7E,$7E,$77
	dc.b	$88,$8E,$8E,$88
	dc.b	$CC,$CE,$CE,$CC
	dc.b	$88,$88,$88,$88
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	; $332: third bottom tile
	dc.b	$7E,$7E,$77,$7E
	dc.b	$8E,$8E,$88,$8E
	dc.b	$CE,$CC,$EE,$EC
	dc.b	$88,$88,$88,$88
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	; $333: rightmost top tile
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	dc.b	$77,$EE,$EE,$77
	dc.b	$8E,$88,$88,$88
	dc.b	$CE,$CC,$CC,$CC
	dc.b	$88,$EE,$E8,$88
	; $334: rightmost bottom tile
	dc.b	$77,$77,$7E,$77
	dc.b	$88,$88,$8E,$88
	dc.b	$CE,$EE,$EC,$CC
	dc.b	$88,$88,$88,$88
	dc.b	$77,$77,$77,$77
	dc.b	$88,$88,$88,$88
	dc.b	$CC,$CC,$CC,$CC
	dc.b	$88,$88,$88,$88
	; $33C: panel fill / separator
	dc.b	$77,$77,$77,$77
	dc.b	$77,$77,$77,$77
	dc.b	$77,$77,$77,$77
	dc.b	$77,$77,$77,$77
	dc.b	$77,$77,$77,$77
	dc.b	$77,$77,$77,$77
	dc.b	$77,$77,$77,$77
	dc.b	$77,$77,$77,$77
	even

; The vertical reading sign uses the earlier 13-tile bank.  The first seven
; are the letters of SCOURGE in pink/green sign colours; the remaining tiles
; are clean fill for the surrounding panel variants.
Scourge_ScourgeSignArt:
	; $320 S
	dc.b	$78,$EE,$EE,$C8,$7E,$C8,$78,$C8,$7E,$C8,$78,$C8,$78,$EE,$E8,$C8
	dc.b	$78,$C8,$7E,$C8,$78,$C8,$7E,$C8,$7E,$EE,$E8,$C8,$77,$77,$77,$77
	; $321 C
	dc.b	$78,$EE,$E8,$C8,$7E,$C8,$7E,$C8,$7E,$C8,$78,$C8,$7E,$C8,$78,$C8
	dc.b	$7E,$C8,$7E,$C8,$78,$EE,$E8,$C8,$77,$77,$77,$77,$77,$77,$77,$77
	; $322 O
	dc.b	$78,$EE,$E8,$C8,$7E,$C8,$7E,$C8,$7E,$C8,$7E,$C8,$7E,$C8,$7E,$C8
	dc.b	$7E,$C8,$7E,$C8,$78,$EE,$E8,$C8,$77,$77,$77,$77,$77,$77,$77,$77
	; $323 U
	dc.b	$7E,$C8,$7E,$C8,$7E,$C8,$7E,$C8,$7E,$C8,$7E,$C8,$78,$EE,$E8,$C8
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	; $324 R
	dc.b	$7E,$EE,$E8,$C8,$7E,$C8,$7E,$C8,$7E,$EE,$E8,$C8,$7E,$CE,$78,$C8
	dc.b	$7E,$C8,$E8,$C8,$7E,$C8,$7E,$C8,$77,$77,$77,$77,$77,$77,$77,$77
	; $325 G
	dc.b	$78,$EE,$E8,$C8,$7E,$C8,$7E,$C8,$7E,$CE,$EE,$C8,$7E,$C8,$7E,$C8
	dc.b	$78,$EE,$E8,$C8,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	; $326 E
	dc.b	$7E,$EE,$EE,$C8,$7E,$C8,$78,$C8,$7E,$EE,$E8,$C8,$7E,$C8,$78,$C8
	dc.b	$7E,$EE,$EE,$C8,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	; $327-$32C fill
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
	dc.b	$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77,$77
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

Scourge_SonicAnimate_PrototypeNormal:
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
	; This entry is installed as a JMP hook at $ED3E, so it must tail-jump
	; into the prototype's continuation instead of returning to a caller.
	bsr.w   Scourge_SonicJumpDirectionCore
	jmp     $ED88

; Returnable version used by the airborne wrappers below.  Keeping the hook
; tail and the callable logic separate prevents a stale JSR return address
; from remaining on the stack and eventually corrupting VDP accesses.
Scourge_SonicJumpDirectionCore:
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
	rts

; ---------------------------------------------------------------------------
; Airborne movement hooks for the prototype's two jump modes.  They preserve
; the normal jump-height/steering logic and add A/B/C Insta-Shield input.
; ---------------------------------------------------------------------------
Scourge_SonicAir:
	jsr     (Sonic_JumpHeight).l
	jsr     (Scourge_SonicJumpDirectionCore).l
	bsr.w   Scourge_TryInstaShield
	jmp     $E996

Scourge_SonicAir2:
	jsr     (Sonic_JumpHeight).l
	jsr     (Scourge_SonicJumpDirectionCore).l
	bsr.w   Scourge_TryInstaShield
	jmp     $E9CE

; ---------------------------------------------------------------------------
; Start one temporary Insta-Shield attack when A, B, or C is pressed in the air.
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
	andi.b  #Scourge_InstaButtonMask,d0    ; A/B/C all activate Insta-Shield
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
	move.w  #sfx_InstaShield,d0
	jsr     (QueueSound2).l
.done:
	rts

; ---------------------------------------------------------------------------
; Scourge_SonicJump
; Spin Dash gets first refusal on jump input so the original jump routine
; cannot turn a Down + A/B/C press into a normal jump.
; ---------------------------------------------------------------------------
Scourge_SonicJump:
	; Once charging has started, this entire jump call belongs to the Spin
	; Dash state.  Consume it whether we are still charging or launching so
	; the prototype's normal jump code cannot add another vertical impulse.
	tst.b   objoff_2D(a0)
	bne.s   .spin_dash_call

	if Scourge_EnablePeelOut
		; Peel Out gets first refusal before the normal jump path only when
		; this optional action is enabled.
		tst.b   objoff_ScourgeAction(a0)
		bne.s   .peel_out_call
		bsr.w   Scourge_PeelOut
		tst.b   d0
		bne.s   .return
	endif

	; On the first Down + A/B/C press, start charging before Sonic_Jump sees it.
	bsr.w   Scourge_SpinDash
	tst.b   d0
	bne.s   .return
	bra.s   .jump_input

.spin_dash_call:
	bsr.w   Scourge_SpinDash
	bra.s   .return

	if Scourge_EnablePeelOut
.peel_out_call:
		bsr.w   Scourge_PeelOut
		; Action 2 owns the grounded charge and consumes the jump call. Action 6
		; is only the brief launch-direction lock; after that normal jump input
		; must be allowed to reach the original jump routine.
		cmpi.b  #2,objoff_ScourgeAction(a0)
		beq.s   .return
		bra.s   .jump_input
	endif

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
	clr.b   objoff_ScourgeAction(a0)
	clr.w   objoff_ScourgeActionCounter(a0)
	moveq   #0,d0
	rts

.abort:
	; Defensive cleanup if a spring or other routine interrupts charging.
	clr.b   objoff_2D(a0)
	clr.b   objoff_2E(a0)
	clr.b   objoff_2F(a0)
	clr.b   objoff_ScourgeAction(a0)
	clr.w   objoff_ScourgeActionCounter(a0)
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
	clr.b   objoff_ScourgeAction(a0)
	clr.w   objoff_ScourgeActionCounter(a0)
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

	; Reserve a distinct ROM block for the new grounded action logic.  Keeping
	; it away from the existing Spin Dash, dust, and Insta-Shield routines makes
	; later moves easier to extend without changing their branch distances.
	org     $102600

; ---------------------------------------------------------------------------
; Scourge_PeelOut
; Super Peel Out controls:
;   Hold Up and tap A/B/C to begin charging.
;   Hold the charge for 120 frames (two seconds) before releasing Up.
;   The full-speed launch uses the direction captured at charge start.
;   After a brief launch lock, SFACTOR's three running phases take over;
;   phase 3 uses the figure-eight animation when the cap is removed.
; ---------------------------------------------------------------------------
; Object $39 is the action byte already used by the relocated SFACTOR
; animation wrapper.  Object $3A is reserved for its charge/launch counter.
; The unused global words/bytes at $F784-$F786 are reserved alongside this
; code for the charge and launch timers and are deliberately not shared with
; effects.
Scourge_PeelOut:
	moveq   #0,d0
	move.b  objoff_ScourgeAction(a0),d0
	beq.w   .not_active
	cmpi.b  #2,d0
	beq.w   .charge
	cmpi.b  #6,d0
	beq.w   .launch
	moveq   #0,d0
	rts

.charge:
	; A spring, slope transition, or other airborne transition cancels the
	; grounded charge instead of allowing it to survive into the air.
	btst    #1,obStatus(a0)
	bne.w   .cancel

	; Restore the direction captured at the first tap before Sonic_Move and
	; Sonic_Display can observe controller input. Left/right cannot redirect a
	; charging Peel Out.
	moveq   #0,d0
	move.b  objoff_SpinDir(a0),d0
	andi.b  #1,d0
	andi.b  #$FE,obStatus(a0)
	or.b    d0,obStatus(a0)

	btst    #bitUp,(v_jpadhold2).w
	beq.w   .release
	move.w  #1,locktime(a0)
	clr.w   obInertia(a0)
	clr.w   obVelX(a0)
	clr.w   obVelY(a0)
	move.b  #$0C,obAnim(a0)
	; A full Super Peel Out is time-gated. The counter still accepts rev taps
	; for feedback, but reaching two seconds guarantees the maximum launch.
	cmpi.w  #120,(v_ScourgePeelTimer).w
	bhs.s   .charge_time_capped
	addq.w  #1,(v_ScourgePeelTimer).w
.charge_time_capped:

	move.b  (v_jpadpress2).w,d0
	andi.b  #btnABC,d0
	beq.s   .hold
	move.w  objoff_ScourgeActionCounter(a0),d1
	addi.w  #$0200,d1
	cmpi.w  #$0C00,d1
	blo.s   .store_charge
	move.w  #$0C00,d1
.store_charge:
	move.w  d1,objoff_ScourgeActionCounter(a0)

.hold:
	moveq   #1,d0
	rts

.release:
	; Releasing Up early cancels the charge. The player must hold the pose for
	; the complete two-second window before a full Super Peel Out is released.
	cmpi.w  #120,(v_ScourgePeelTimer).w
	blo.w   .cancel
	; Time, rather than the number of pump taps, guarantees the full launch.
	; $0C00 base + $0400 charge = $1000: clearly faster than normal running
	; without making the prototype disappear across the screen in one frame.
	move.w  #$0400,objoff_ScourgeActionCounter(a0)
	; Launch with the tuned full-run speed.
	move.w  objoff_ScourgeActionCounter(a0),d1
	addi.w  #$0C00,d1
	move.w  d1,obInertia(a0)
	move.w  d1,obVelX(a0)
	clr.w   obVelY(a0)
	moveq   #0,d0
	move.b  objoff_SpinDir(a0),d0
	andi.b  #1,d0
	beq.s   .launch_right
	neg.w   d1
	move.w  d1,obInertia(a0)
	move.w  d1,obVelX(a0)
.launch_right:
	move.b  #6,objoff_ScourgeAction(a0)
	clr.w   objoff_ScourgeActionCounter(a0)
	move.w  #4,locktime(a0)
	move.b  #4,(v_ScourgeRunTimer).w
	move.b  #$0C,obAnim(a0)
	move.b  #$FF,obNextAni(a0)
	clr.b   obAniFrame(a0)
	clr.b   obTimeFrame(a0)
	move.w  #120,(v_ScourgePeelTimer).w
	move.b  #$FF,(v_sonframenum).w
	moveq   #1,d0
	rts

.launch:
	; Action 6 is only a short launch-direction lock. After it expires, the
	; ordinary movement, jumping, rolling, and three-phase runner animation
	; all return to the prototype.
	tst.b   (v_ScourgeRunTimer).w
	beq.s   .finish_launch
	subq.b  #1,(v_ScourgeRunTimer).w
	bne.s   .launch_active
	clr.w   locktime(a0)
	; fall through and clear the action when the lock expires
.finish_launch:
	clr.b   objoff_ScourgeAction(a0)
	clr.w   objoff_ScourgeActionCounter(a0)
	clr.w   locktime(a0)
	clr.w   (v_ScourgePeelTimer).w
	clr.b   (v_ScourgeRunTimer).w
	moveq   #0,d0
	rts

.launch_active:
	moveq   #0,d0
	rts

.cancel:
	clr.b   objoff_ScourgeAction(a0)
	clr.w   objoff_ScourgeActionCounter(a0)
	clr.w   locktime(a0)
	clr.w   (v_ScourgePeelTimer).w
	clr.b   (v_ScourgeRunTimer).w
	moveq   #0,d0
	rts

.not_active:
	; Start only from a grounded near-standstill.  This keeps an ordinary
	; running jump from becoming a Peel Out merely because Up is held.
	btst    #1,obStatus(a0)
	bne.w   .inactive
	btst    #bitUp,(v_jpadhold2).w
	beq.s   .inactive
	move.b  (v_jpadhold2).w,d0
	andi.b  #btnL+btnR,d0
	bne.s   .inactive
	move.w  obInertia(a0),d0
	bpl.s   .speed_positive
	neg.w   d0
.speed_positive:
	cmpi.w  #$0080,d0
	bhi.s   .inactive
	move.b  (v_jpadpress2).w,d0
	andi.b  #btnABC,d0
	beq.s   .inactive

	move.b  #2,objoff_ScourgeAction(a0)
	clr.w   objoff_ScourgeActionCounter(a0)
	moveq   #0,d1
	move.b  obStatus(a0),d1
	andi.b  #1,d1
	move.b  d1,objoff_SpinDir(a0)
	move.l  #Scourge_SFactor_Map,obMap(a0)
	clr.w   obInertia(a0)
	clr.w   obVelX(a0)
	clr.w   obVelY(a0)
	move.w  #1,locktime(a0)
	move.b  #$0C,obAnim(a0)
	move.b  #$FF,obNextAni(a0)
	clr.b   obAniFrame(a0)
	clr.b   obTimeFrame(a0)
	clr.w   (v_ScourgePeelTimer).w
	clr.b   (v_ScourgeRunTimer).w
	move.b  #$FF,(v_sonframenum).w
	moveq   #1,d0
	rts

.inactive:
	moveq   #0,d0
	rts

	; Keep the cloud routine in a separate overlay block. This leaves the
	; action/effect code above stable while the GHZ background is tuned.
	org     $104000

; ---------------------------------------------------------------------------
; Prototype-compatible GHZ cloud deformation
; ---------------------------------------------------------------------------
; Rev 01 does not animate the cloud tiles themselves. It advances three
; fixed-point horizontal offsets and writes separate H-scroll bands for the
; upper, middle, and lower clouds. The prototype uses the same RAM buffer
; and H-scroll table, but its helper names and Y constants differ, so this
; routine is translated rather than copied wholesale.
Scourge_Deform_GHZ:
	move.w  (v_scrshiftx).w,d4
	ext.l   d4
	asl.l   #5,d4
	move.l  d4,d1
	asl.l   #1,d4
	add.l   d1,d4
	moveq   #0,d5
	jsr     ($00004298).l             ; prototype ScrollBlock1
	jsr     ($00004374).l             ; prototype ScrollBlock4

	lea     (v_hscrolltablebuffer).w,a1
	move.w  (v_scrposy).w,d0
	andi.w  #$07FF,d0
	lsr.w   #5,d0
	neg.w   d0
	addi.w  #$26,d0                    ; retain prototype GHZ Y placement
	move.w  d0,(v_bg2scrposy).w
	move.w  d0,d4
	jsr     ($00004344).l             ; prototype ScrollBlock3
	move.w  (v_bgscrposy).w,(v_bgscrposy_vdp).w
	; The prototype places the GHZ horizon six scanlines below Rev 01
	; ($26 versus $20). Normalize only the cloud/water line budget; keep d4
	; untouched for the prototype's original vertical placement.
	move.w  d4,d6
	subi.w  #6,d6

	; Every H-scroll entry is a longword: Plane A/foreground in the upper
	; word and Plane B/background in the lower word.  The cloud bands below
	; replace only the lower word, so rebuild the prototype foreground value
	; first instead of inheriting the stale Y/camera value left in d0.
	move.w  (v_scrposx).w,d0
	neg.w   d0
	swap    d0

	; Rev 01 cloud auto-scroll rates: 1, 3/4, and 1/2 pixel per frame
	; expressed in the same 16.16 fixed-point format as the prototype.
	lea     (v_bgscroll_buffer).w,a2
	addi.l  #$00010000,(a2)+
	addi.l  #$0000C000,(a2)+
	addi.l  #$00008000,(a2)+

	; Keep the prototype's original first H-scroll band length. Only its
	; Plane B values are split into animated cloud rows; the remaining rows
	; retain the prototype GHZ background offset.
	move.w  #$6F,d7
	sub.w   d4,d7

	; Upper cloud band: 32 scanlines, shortened when the camera is lowered.
	move.w  (v_bgscroll_buffer).w,d0
	add.w   (v_bg3scrposx).w,d0
	neg.w   d0
	move.w  #$1F,d1
	sub.w   d6,d1
	bcs.s   .cloud_band_2
.cloud_band_1_loop:
	move.l  d0,(a1)+
	dbf     d1,.cloud_band_1_loop

.cloud_band_2:
	move.w  (v_bgscroll_buffer+4).w,d0
	add.w   (v_bg3scrposx).w,d0
	neg.w   d0
	move.w  #$0F,d1
.cloud_band_2_loop:
	move.l  d0,(a1)+
	dbf     d1,.cloud_band_2_loop

	; Lower cloud band: 16 scanlines.
	move.w  (v_bgscroll_buffer+8).w,d0
	add.w   (v_bg3scrposx).w,d0
	neg.w   d0
	move.w  #$0F,d1
.cloud_band_3_loop:
	move.l  d0,(a1)+
	dbf     d1,.cloud_band_3_loop

	; Fill the remainder of the prototype's original first band with BG1.
	; At the normal camera position the cloud portions leave 42 lines; when
	; the upper cloud is shortened, the remainder grows by the same amount.
	move.w  #$29,d1
	add.w   d6,d1
	move.w  (v_bgscrposx).w,d0
	neg.w   d0
.sky_remainder_loop:
	move.l  d0,(a1)+
	dbf     d1,.sky_remainder_loop

	move.w  #$27,d1
	move.w  #$27,d1
	move.w  (v_bg2scrposx).w,d0
	neg.w   d0
.hill_loop:
	move.l  d0,(a1)+
	dbf     d1,.hill_loop

	; Preserve the prototype water interpolation and original line count.
	move.w  (v_bg2scrposx).w,d0
	move.w  (v_scrposx).w,d2
	addi.w  #-$200,d2
	sub.w   d0,d2
	ext.l   d2
	asl.l   #8,d2
	divs.w  #$68,d2
	ext.l   d2
	asl.l   #8,d2
	moveq   #0,d3
	move.w  d0,d3
	move.w  #$47,d1
	add.w   d4,d1
.water_loop:
	move.w  d3,d0
	neg.w   d0
	move.l  d0,(a1)+
	swap    d3
	add.l   d2,d3
	swap    d3
	dbf     d1,.water_loop
	rts

; ---------------------------------------------------------------------------
; SS1 Death Egg Zone import bridge
; ---------------------------------------------------------------------------
; The level-select entry remains S1/SS1, but the imported Sonic 2 Death Egg
; data is rendered by the prototype's normal level path. This is deliberate:
; the prototype special-stage renderer consumes a rotating 64x64-cell format,
; while Death Egg is a normal side-scrolling 128x128-chunk level.
Scourge_LevelSetup:
	tst.b   (v_ScourgeDeathEgg).w
	bne.s   .death_egg

	; The replacement JSR at $2CC8 returns at $2CCE. Resume the untouched
	; normal path at $2CD4 after doing the three original setup calls here.
	move.l  (sp),d0
	addi.l  #6,d0
	move.l  d0,(sp)
	jsr     (Scourge_LevelSizeLoad).l
	jsr     (Scourge_DeformLayers).l
	jsr     $0000480A
	rts

.death_egg:
	; Skip the original animated-block, initial-tile, and collision calls;
	; those would use Clock Work's data after v_zone is temporarily aliased.
	move.l  (sp),d0
	addi.l  #$14,d0
	move.l  d0,(sp)
	jsr     (Scourge_LevelSizeLoad).l

	; The converted slice is 32 chunks wide by 4 chunks high. Keep the
	; prototype's conservative screen-safe vertical range while allowing the
	; full imported horizontal slice to scroll.
	move.w  #$0000,(v_limitleft1).w
	move.w  #$1FFF,(v_limitright1).w
	move.w  #$0000,(v_limittop1).w
	move.w  #$07FF,(v_limitbtm1).w
	move.w  #$0000,(v_limitleft2).w
	move.w  #$1FFF,(v_limitright2).w
	move.w  #$0000,(v_limittop2).w
	move.w  #$07FF,(v_limitbtm2).w
	move.w  #$0240,(v_limitleft3).w
	move.w  #$0060,(v_lookshift).w

	; DEZ_1.bin's start position is x=$0060, y=$012D. The camera begins one
	; screen-height above the player, matching the normal level convention.
	move.w  #$0060,(v_player+obX).w
	move.w  #$012D,(v_player+obY).w
	clr.l   (v_scrposx).w
	move.w  #$00CD,(v_scrposy).w
	clr.l   (v_bgscrposx).w
	move.w  #$00CD,(v_bgscrposy).w
	clr.l   (v_bg2scrposx).w
	move.w  #$00CD,(v_bg2scrposy).w
	clr.l   (v_bg3scrposx).w
	move.w  #$00CD,(v_bg3scrposy).w

	jsr     (Scourge_DeformLayers).l
	jsr     (Scourge_DEZ_LoadMap16).l
	lea     (Scourge_DEZ_Map256).l,a0
	lea     (v_256x256).l,a1
	jsr     (Scourge_KosDec).l
	jsr     (Scourge_DEZ_LoadLayout).l
	jsr     (Scourge_DEZ_LoadPalette).l
	jsr     (Scourge_DEZ_LoadArt).l
	jsr     (Scourge_LoadTilesFromStart).l
	jsr     (Scourge_ConvertCollision).l
	move.l  #Scourge_ColCWZ,(v_collindex).w
	rts

; Initialize the translated Sonic 2 DEZ stream through the prototype's native
; object loader. The stream has the same six-byte placement record shape, but
; its IDs were translated by build_object_imports.py to handlers that exist
; in this S1 prototype. Native S1 routes continue to use the original index.
Scourge_ObjPosLoad:
	tst.b   (v_ScourgeDeathEgg).w
	beq.s   .normal
	tst.b   (v_opl_routine).w
	bne.s   .next
	move.b  #2,(v_opl_routine).w
	lea     (Scourge_DEZ_ObjectStream).l,a0
	move.l  a0,(v_opl_data).w
	move.l  a0,(v_opl_data+4).w
	lea     (Scourge_DEZ_ObjectEnd).l,a1
	move.l  a1,(v_opl_data+4).w
	move.l  a1,(v_opl_data+8).w
	move.l  a1,(v_opl_data+$C).w
	lea     (v_objstate).w,a2
	move.w  #$101,(a2)+
	moveq   #46,d0
.clear_state:
	clr.l   (a2)+
	dbf     d0,.clear_state
	clr.w   (a2)
	move.w  #-1,(v_opl_screen).w
.next:
	jmp     $00008A44                  ; original OPL_Next
.normal:
	; The six-byte hook replaced the prototype's moveq/move.b setup at
	; $89EE-$89F3. Dispatch directly to the two original routine targets
	; instead of jumping into $89F4 with an uninitialized d0.
	tst.b   (v_opl_routine).w
	beq.s   .main
	jmp     $00008A44                  ; original OPL_Next
.main:
	jmp     $00008A00                  ; original OPL_Main

Scourge_DEZ_LoadMap16:
	lea     (Scourge_DEZ_Map16).l,a0
	lea     (v_16x16).w,a1
	move.w  #($1800/4)-1,d0
.copy:
	move.l  (a0)+,(a1)+
	dbf     d0,.copy
	rts

Scourge_DEZ_LoadLayout:
	lea     (v_lvllayout).w,a1
	moveq   #0,d0
	move.w  #($400/4)-1,d1
.clear:
	move.l  d0,(a1)+
	dbf     d1,.clear

	; The clear loop leaves a1 at the end of v_lvllayout. Rewind it before
	; writing the imported foreground rows; otherwise the first layout copy
	; starts in the adjacent scroll RAM and corrupts runtime state.
	lea     (v_lvllayout).w,a1
	lea     (Scourge_DEZ_Layout).l,a0
	moveq   #0,d5
	move.b  (a0)+,d5                 ; width-1: 31
	moveq   #0,d6
	move.b  (a0)+,d6                 ; height-1: 3
.row:
	movea.l a1,a3                    ; foreground row destination
	adda.w  #$40,a3                  ; matching background row destination
	movea.l a0,a2                    ; duplicate the row into both planes
	move.w  d5,d2
.copy_row:
	move.b  (a0)+,(a1)+
	move.b  (a2)+,(a3)+
	dbf     d2,.copy_row
	adda.w  #$60,a1                  ; next row: $80-byte row stride
	dbf     d6,.row
	rts

Scourge_DEZ_LoadPalette:
	lea     (Scourge_DEZ_Palette).l,a0
	lea     (v_palette_line_2).w,a1
	move.w  #24-1,d0
.main:
	move.l  (a0)+,(a1)+
	dbf     d0,.main
	lea     (Scourge_DEZ_Palette).l,a0
	lea     (v_palette_fading_line_2).w,a1
	move.w  #24-1,d0
.fade:
	move.l  (a0)+,(a1)+
	dbf     d0,.fade
	rts

Scourge_DEZ_LoadArt:
	lea     (vdp_control_port).l,a6
	locVRAM ArtTile_Level*tile_size
	lea     (Scourge_DEZ_Art).l,a0
	jsr     (Scourge_NemDec).l
	rts

	; Keep the generated assets well clear of the code overlay and of the
	; prototype's original 1 MiB image. The build script regenerates these
	; files from the local Sonic 2 reference disassembly before every build.
	org $120000
Scourge_DEZ_Map16:
	binclude "REDACTED_LOCAL_PATH"
	even
Scourge_DEZ_Map256:
	binclude "REDACTED_LOCAL_PATH"
	even
Scourge_DEZ_Layout:
	binclude "REDACTED_LOCAL_PATH"
	even
Scourge_DEZ_Palette:
	binclude "REDACTED_LOCAL_PATH"
	even
Scourge_DEZ_Art:
	binclude "REDACTED_LOCAL_PATH"
	even

	; The translated DEZ object stream is kept after the generated visual
	; package. Its terminal null record gives the native object loader a safe
	; end pointer for both forward and backward screen scans.
	org $132000
Scourge_DEZ_ObjectStream:
	binclude "REDACTED_LOCAL_PATH"
Scourge_DEZ_ObjectEnd:
	even

	end
