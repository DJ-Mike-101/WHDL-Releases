***************************************************************************
*             /                                                           *
*       _____.__ _                                         .___.          *
*      /    /_____________.  _________.__________.________ |   |________  *
*  ___/____      /    ____|_/         |         /|        \|   ._      /  *
*  \     \/      \    \     \    /    |    :___/¯|    \    \   |/     /   *
*   \_____________\___/_____/___/_____|____|     |____|\_____________/    *
*     -========================/===========|______\================-      *
*                                                                         *
*   .---.----(*(         BLASTAR WHDLOAD SLAVE              )*)---.---.   *
*   `-./                                                           \.-'   *
*                                                                         *
*                    (c)oded by StingRay & DJ Mike                        *
*                         --------------------                            *
*                           April 2021-2026                               *
*                                                                         *
*                                                                         *
***************************************************************************

***********************************
*** History			***
***********************************

; 13-Dec-2026 by DJ Mike:
; - Uses real files instead of disk images
; - Memory reduced to 512k+512k (bug fixed that needed extra expansion memory)
; - Intro can be skipped with fire button at any time
; - Intro decruncher relocated to fast memory
; - Sound effects setting is remembered on returning to title screen
; - Game options now saved to disk so it starts with them each time
; - Replaced keyboard handler (fixes bug with multiple key presses)
; - Quit key now works at all times
; - Fixed game bug that trashed interrupts
; - Fully fixed glitchy scrolling on emulators/fast setups
;   (Redraw expects to take >1 frame and breaks if it is too fast)
; - Broken sfx file fixed (thanks Hexaae for replacement audio)
; - Delay added after fading screen out - fixes brief gfx corruption
; - Many blitter waits replaced for better compatibility
; - Fixed cheat Help Screen glitching on fast setups and included source
; - Music player access fault fixed in intro
; - Missing terminator fixed in splash screen options

; 01-May-2021	- end sequence problem fixed by turning off all DMA before
;		  running the end sequence
;		- default quitkey changed to F9 as F10 is used in the game
;		  to enable the shield
;		- keyboard interrupt and all related code removed as this
;		  approach doesn't work with NOVBRMOVE (and hence not
;		  on 68000 either) due to the WHDLF_NoKbd flag, all parts
;		  adapted to check the quitkey without a level 2 interrupt
;		- Propack decruncher in end sequence relocated
;		- this is the final 3.0 version of the Blastar patch!

; 26-Apr-2021	- tried to fix the end sequence problem (it doesn't work
;		  properly for some reason), no success yet

; 25-Apr-2021	- invulnerability trainer option added
;		- access fault in weapon menu fixed
;		- keyboard interrupt in main menu used now, during game
;		  it is disabled

; 24-Apr-2021	- more in-game keys added (weapon selection, level skip)
;		- yet another access fault detected (weapon menu, selecting
;		  weapon), not yet fixed

; 23-Apr-2021	- code for the option handling improvements optimised a bit

; 22-Apr-2021	- help screen added
;		- option handling improved, when returning to the main
;		  menu after playing a game, the options which have been
;		  set before are restored (difficulty, one/two button joy,
;		  normal/advanced joy). originally, these options are reset
;		  to default values after playing a game.

; 21-Apr-2021	- more in-game keys added

; 20-Apr-2021	- in-game keys added

; 19-Apr-2021	- some tests to perform the graphics bugs fix without
;		  slowing down the game on 68000, not satisfied with the
;		  results yet

; 18-Apr-2021	- blitter waits added
;		- access fault in level 5 (Lavice Island, Stage 2) fixed,
;		  level map data is exactly 64k in size, loaded to $70000
;		  and decrunched to the same area which results in memory
;		  outside the 512k chip memory area being accessed. Fixd
;		  by loading and decrunching the data to $6cd00 (MFM buffer
;		  area) and then copying it to the correct destination.
;		- version bumped to 3.0 as this is completely different
;		  to any of the previous versions of the patch
;		- end sequence patched

; 17-Apr-2021	- delay for the level info screens added
;		- trainer options added

; 16-Apr-2021	- WHDLF_NoKbd flag used now, level 2 interrupt patch for
;		  main game removed
;		- fixed the graphics problems on fast machines, not entirely
;		  happy with the fix approch yet though

; 15-Apr-2021	- work restarted from scratch


		INCLUDE	whdload.i
		INCLUDE	whdmacros.i	

FLAGS = WHDLF_NoError|WHDLF_ClearMem|WHDLF_EmulTrap|WHDLF_NoKbd
QUITKEY = $58						; F9 (F10 is used in the game)
;DEBUG

; Trainer bits
TRB_LIVES = 0						; unlimited lives
TRB_BOMBS = 1						; unlimited bombs 
TRB_ENERGY = 2						; unlimited energy
TRB_MONEY = 3						; start with max. money
TRB_INVULNERABLE = 4					; invulnerability
TRB_KEYS = 5						; in-game keys


;TEST_ENDSEQUENCE	; uncomment to run end sequence instead of game

; absolute skip
PL_SA		macro
		PL_S	\1,\2-(\1)
		endm

; jsr+absolute skip
PL_PSA		macro
		PL_PS	\1,\2				; could use PSS here but it fills memory
		PL_S	\1+6,\3-(\1+6)			; with NOPS so we use standard skip
		endm


HEADER		SLAVE_HEADER				; ws_security + ws_ID
		dc.w	17				; ws_version
		dc.w	FLAGS				; flags
		dc.l	524288				; ws_BaseMemSize
		dc.l	0				; ws_ExecInstall
		dc.w	Patch-HEADER			; ws_GameLoader
		dc.w	_data-HEADER			; ws_CurrentDir
		dc.w	0				; ws_DontCache
_keydebug	dc.b	0				;ws_keydebug
_keyexit	dc.b	$58				;ws_keyexit = F9
_expmem		dc.l	$80000				; ws_ExpMem
		dc.w	.name-HEADER			; ws_name
		dc.w	.copy-HEADER			; ws_copy
		dc.w	.info-HEADER			; ws_info

; v16
		dc.w	0				; ws_kickname
		dc.l	0				; ws_kicksize
		dc.w	0				; ws_kickcrc

; v17
		dc.w	.config-HEADER			; ws_config


.config		dc.b	"C1:B:Skip Intro;"

		dc.b	"C2:X:Unlimited Lives:",TRB_LIVES+"0",";"
		dc.b	"C2:X:Unlimited Bombs:",TRB_BOMBS+"0",";"
		dc.b	"C2:X:Unlimited Energy:",TRB_ENERGY+"0",";"
		dc.b	"C2:X:Invulnerability:",TRB_INVULNERABLE+"0",";"
		dc.b	"C2:X:Start with max. Money:",TRB_MONEY+"0",";"
		dc.b	"C2:X:In-Game Keys (Press HELP during game):",TRB_KEYS+"0",";"

		dc.b	"C3:B:Disable Graphics Fix;"
		dc.b	0
		even

.name		dc.b	"Blastar",0
.copy		dc.b	"1993 Core Design",0
.info		dc.b	"Installed by StingRay & JOTD & DJ Mike",10
		ifd	DEBUG
		dc.b	"DEBUG!!! "
		endc
		dc.b	"Version 4.0 "
		dc.b	"("
		INCBIN	"T:date"
		dc.b	")"
		dc.b	0
		even


_resload	dc.l	0
_keycode	dc.b	0
_data		dc.b	"data",0
		even

		INCLUDE	Helpscreen.i

Patch		lea	_resload(pc),a1
		move.l	a0,(a1)
		move.l	a0,a2

		; install keyboard interrupt to replace game vbl one (more reliable)
		bsr	_SetupKeyboard

		ifd	TEST_ENDSEQUENCE
		lea	$1000.w,a0
		move.l	#$461,d1
		move.l	#$153,d2
		moveq	#3-1,d0
		bsr	Loader
		;jsr	resload_DiskLoad(a2)

		lea	$dff000,a6
		bsr	SetCop_End
		lea	$1000.w,a0
		move.l	a0,a1
		bsr	PatchEnd
		bra.w	QUIT
		endc


; load boot
		; move.l	#$2c00,d0
		; move.l	#$4e00,d1
		moveq	#0,d0
		moveq	#$16,d1
		lea	$7a000,a0
		move.l	a0,a5
		;jsr	resload_DiskLoad(a2)
		bsr	Loader
		move.l	a5,a0
		move.l	#$4e00,d0
		jsr	resload_CRC16(a2)
		cmp.w	#$d17d,d0			; SPS 2814
		bne	WRONGVER

; patch
		lea	PLBOOT(pc),a0
		move.l	a5,a1
		jsr	resload_Patch(a2)

; set ext. memory
		move.l	_expmem(pc),d0
		move.l	d0,$4baa(a5)

		; install keyboard interrupt to quit properly in intro
		bsr	_SetupKeyboard

		jmp	(a5)


; Scans for blits in the form:
; 	move.w	X,($58,a0)	[... $0058]
; .w	btst	#6,(2,a6)	[$082e 0006 0002]
;	bne	.w		[$66f8]
; This blitwait is flawed because on certain setups the blit has not started
; by the time the test is performed.
; Replaces the test with a call to _BlitWait.
; a0 = start addr
; a1 = end addr
;COUNTBLITS
_BlitScanner	lea	_BlitWait(pc),a2
		IFD	COUNTBLITS
		moveq	#0,d0
		ENDC
.next		cmp.l	a1,a0
		bge	.done
		cmp.w	#$0058,(a0)+
		bne	.next
		cmp.l	#$082e0006,(a0)
		bne	.next
		cmp.l	#$000266f8,(4,a0)
		bne	.next
		; found match - replace with "nop; jsr _BlitWait"
		move.l	#$4e714eb9,(a0)+
		move.l	a2,(a0)+
		IFD	COUNTBLITS
		addq	#1,d0
		ENDC
		bra	.next
.done		IFD	COUNTBLITS
		illegal
		ENDC
		rts

_BlitWait	BLITWAIT
		rts

; ---------------------------------------------------------------------------

PLBOOT		PL_START
		PL_SA	$6,$e				; skip write to FMODE
		PL_R	$4ade				; disable ext. memory detection
		PL_P	$4362,Loader
		PL_P	$4bb0,Decrunch			; relocate Propack decruncher

		PL_PS	$76,.PatchIntro
		PL_PSA	$a4,.LoadGame,$ce
		PL_PS	$4b8a,.PatchGame
		PL_END

.PatchIntro
		; Replace problematic blitwaits x9
		lea	$1000,a0
		lea	($5400,a0),a1
		bsr	_BlitScanner
		lea	PLINTRO(pc),a0
		lea	$1000.w,a1
		move.l	_resload(pc),a2
		jsr	resload_Patch(a2)
		move.l	_expmem(pc),d0
		rts

; Game is loaded and decrunched to same address, but with old RNC1 this causes
; problems as memory before start is overwritten.
; Solve this by loading slightly higher in memory
.LoadGame	move.l	_expmem(pc),a0
		move.l	a0,a1
		add.l	#$100,a0
		bsr	Loader
		bsr	Decrunch
		rts

.PatchGame
		bsr	_LoadOptions
		; Replace problematic blitwaits x77
		move.l	_expmem(pc),a0
		move.l	a0,a1
		add.l	#$48000,a1
		bsr	_BlitScanner
		lea	PLGAME(pc),a0
		move.l	_expmem(pc),a1
		add.l	#$1c,a1
		move.l	_resload(pc),a2
		jsr	resload_Patch(a2)

		move.l	_expmem(pc),a0
; fix copperlists
		move.l	a0,a1

; Chip data is copied to $800.w in the relocation routine.
; It starts at offset $725c8 in the binary.
		lea	$800+($72f44-$725c8).w,a1
		move.w	#($76918-$72f44)/4-1,d7

.loop		cmp.w	#$0100,(a1)
		bne.b	.noBplcon0
		or.w	#1<<9,2(a1)			; set Bplcon0 color bit
.noBplcon0
		addq.w	#4,a1
		dbf	d7,.loop
		rts

; ---------------------------------------------------------------------------
PLINTRO		PL_START
		PL_P	$19670,AckLev6
		PL_P	$196b6,AckLev6
		PL_PS	$6ab2,.AckInt
		PL_ORW	$1f0fe+2,1<<9			; set Bplcon0 color bit
		PL_ORW	$ee2+2,INTF_PORTS		; enable keyb int
		PL_P	$19418,FixNoisePacker		; fix access fault in NoisePacker replayer
		PL_P	$f10,.BothFireSkip		; immediate skip intro on fire
		PL_P	$6994,.SetIntroStarted
		PL_PS	$19272,.SetIntroEnded
		PL_P	$5a0,Decrunch			; relocate decruncher
		; don't run intro if CUSTOM1 is set
		PL_IFC1
		PL_R	0
		PL_ENDIF
		PL_END

; Checks if fire is pressed in lev3 interrupt and immediately ends intro,
; by jumping straight back to bootstrap.
; NOTE: This is a bit hacky because it kills the intro inside interrupt,
; but this is much simpler than rewriting every main subroutine to exit.
; For safety, only allow the skip if return address on stack is inside intro,
; to avoid interrupting a WHDLoad function by accident.
.BothFireSkip	move.b	.AllowSkip(pc),d0
		movem.l	(sp)+,d0-d7/a0-a6
		beq	.done
		btst	#6,$bfe001			; check joy1 fire
		beq	.skip
		btst	#7,$bfe001			; original joy0 test
		bne	.done
.skip		; If exception return address is outside intro, disallow skip
		; (in case we are inside WHDLoad!)
		move.l	(2,sp),d0
		cmp.l	#$20000,d0
		bhi	.done
		; call intro teardown
		jsr	$10fe
		; stop interrupts+DMA, set background col to black, reset SR
		move.w	#$2700,sr
		move.w	#0,$dff180
		move.w	#$7fff,$dff096
		move.w	#$7fff,$dff09a
		move.w	#$7fff,$dff09c
		move.w	#$2000,sr
		; go back to bootstrap, after intro
		jmp	$7a080
.done		; original code
		move.w	#$10,$dff09c
		move.w	#$10,$dff09c
		rte
; Allow intro skip once setup has finished.
.SetIntroStarted
		lea	.AllowSkip(pc),a0
		st	(a0)
		; original code
		move.w	#8,$dff096
		rts
; Stop allowing intro skip after intro has ended.
.SetIntroEnded	
		lea	.AllowSkip(pc),a0
		sf	(a0)
		; original code
		lea	$dff000,a5
		rts
.AllowSkip	dc.w	0


.AckInt		move.w	d0,$dff09c
		move.w	d0,$dff09c
		rts

; ---------------------------------------------------------------------------
; NOTE: Propack decruncher not relocated for game, as it is already in fast mem if possible!
PLGAME		PL_START
;	PL_SA	$95d6,$95e0			; enable game's own cheat keys
		PL_SA	$c,$14				; skip write to FMODE
		PL_PSS	$8a6,AckCOP_R,2
		PL_PSS	$834,AckVBI_R,2
		PL_PSA	$2b5d8,DiskRequest,$2b698	; replace disk request/change (retain copylock call)
		PL_P	$2d5b6,Loader
		PL_P	$2684e,Decrunch			; use WHDL decruncher
		PL_PS	$2b698,.Copylock		; disable protection check
		PL_SA	$198,$1a2			; don't modify interrupt vectors
		PL_ORW	$1d4+2,INTF_PORTS		; enable keyb interrupt
		PL_SA	$94ec,$94f8			; skip keyb check in vbl
		PL_NOPS	$94f8,3				; nop key fetch (gets replaced by trainer keys)
		PL_PS	$94fe,.GetKeyCode		; replace keycode fetch
		PL_SA	$9508,$9544			; remove old keyb code
; Fix glitchy scrolling on very fast setups.
; Happens because game relies on level redraw taking >1 frame (so 25fps).
; If it finishes sooner, the remainder of the main draw code sees the wrong scroll values
; (which normally get updated twice by the Copper interrupt).
		PL_IFC3
		; don't install fix if CUSTOM3 is set.
		PL_ELSE
		PL_PS	$2c4,.RedrawWaitFix8Way		; 8-way scrolling levels
		PL_PS	$326,.RedrawWaitFixSideA	; side scrolling levels (caverns)
		PL_PS	$37e,.RedrawWaitFixSideB	; side scrolling levels (lava)
		PL_PS	$3d4,.RedrawWaitFixSideC	; side scrolling levels (asteroids)
		PL_PS	$446,.RedrawWaitFixVert		; vertical scrolling levels
		PL_ENDIF
; Fix gfx data struct clear:
; Game incorrectly assumes a ptr field is set and does an indirect clear with it,
; but this sometimes overwrites vector $68 as a result!
		PL_PSS	$1209a,.FixGfxStruct,6
		PL_PSS	$121a6,.FixGfxStruct,6
		PL_PSS	$12350,.FixGfxStruct,6
		PL_PSS	$12490,.FixGfxStruct,6
		PL_PSS	$12588,.FixGfxStruct,6
		PL_PSS	$126de,.FixGfxStruct,6
		PL_PSS	$12a1a,.FixGfxStruct2,2
		PL_PSS	$12bc4,.FixGfxStruct2,2
; add delays for the level info/mission objective screens
; level info is displayed while game loads and decrunches data
; that means the level info will only be shown for a short time
; when loading from HD and/or the Amiga is a fast one
		PL_PS	$2b9c4,.WaitBeforeFadeDown
		PL_PS	$2baaa,.WaitBeforeFadeDown
		PL_PS	$2bbd8,.WaitBeforeFadeDown
		PL_PS	$2bdf2,.WaitBeforeFadeDown
		PL_PS	$2bf2c,.WaitBeforeFadeDown
		PL_PS	$2c326,.WaitBeforeFadeDown
		PL_PS	$2c568,.WaitBeforeFadeDown
		PL_PS	$2ca34,.WaitBeforeFadeDown
		PL_PS	$2cb44,.WaitBeforeFadeDown
		PL_PS	$2cd98,.WaitBeforeFadeDown
		PL_PS	$2cfa4,.WaitBeforeFadeDown
		PL_PS	$2d1be,.WaitBeforeFadeDown
		PL_PS	$2d482,.WaitBeforeFadeDown
; fix overflow bug that causes ship to disappear for a frame in shop opening animation
		PL_W	$47dba,$d081			; add.w d1,d0 -> add.l d1,d0
; unlimited lives
		PL_IFC2X TRB_LIVES
		PL_B	$c32a,$4a			; subq.b #1,Lives(a5) -> tst.b Lives(a5)
		PL_ENDIF
; unlimited bombs
		PL_IFC2X TRB_BOMBS
		PL_B	$9a4e,$4a			; subq.b #1,Bombs(a5) -> tst.b Bombs(a5)
		PL_B	$9a8c,$4a			; subq.b #1,Bombs(a5) -> tst.b Bombs(a5)
		PL_ENDIF
; unlimited energy
		PL_IFC2X TRB_ENERGY
		PL_R	$20352
		PL_R	$203e0
		PL_R	$2046a
		PL_R	$205dc
		PL_B	$210fe,$4a			; addq.w #2,Energy(a5) -> tst.w Energy(a5)
		PL_B	$21108,$4a			; addq.w #2,Energy(a5) -> tst.w Energy(a5)
		PL_B	$2134a,$4a			; addq.w #4,Energy(a5) -> tst.w Energy(a5)
		PL_B	$2134e,$4a			; addq.w #2,Energy(a5) -> tst.w Energy(a5)
		PL_B	$21358,$4a			; addq.w #2,Energy(a5) -> tst.w Energy(a5)
		PL_B	$214b2,$4a			; addq.w #2,Energy(a5) -> tst.w Energy(a5)
		PL_B	$214bc,$4a			; addq.w #2,Energy(a5) -> tst.w Energy(a5)
		PL_B	$216e4,$4a			; addq.w #1,Energy(a5) -> tst.w Energy(a5)
		PL_B	$216ee,$4a			; addq.w #1,Energy(a5) -> tst.w Energy(a5)
		PL_ENDIF
; invulnerability
		PL_IFC2X TRB_INVULNERABLE
		PL_B	$b558,$60
		PL_B	$1ff5e,$60
		PL_B	$210ea,$60
		PL_B	$2132c,$60
		PL_B	$214a4,$60
		PL_B	$216d4,$60
		PL_ENDIF
; in-game keys
		PL_IFC2X TRB_KEYS
		PL_PS	$94f8,.HandleTrainerKeys
		PL_ENDIF
		PL_IFC2X TRB_MONEY
		PL_PSS	$1022e,.SetMoney,2
		PL_ENDIF

;PL_L	$95dc,$4e714e71	; enable in-game keys
;PL_W	$2786a,$4e71	; enable "auto add money in shop" feature
; --------------------------------------------------------

		PL_PSS	$125ae,.wblit1,2
		PL_PSS	$18298,.wblit1,2
		PL_PSS	$187ce,.wblit1,2

; --------------------------------------------------------
; Access fault fix for level 5 (Lavice Island, Stage 2)
	
		PL_L	$2bee2+2,$6cd00			; load data to $6cd00 instead of $70000
		PL_PSA	$2bf34,.FixFault,$2bf44		; decrunch and copy to destination

; Cybernetic Station
		PL_L	$2c51e+2,$6cd00			; load data to $6cd00 instead of $70000
		PL_PSA	$2c570,.FixFault,$2c580		; decrunch and copy to destination


; --------------------------------------------------------

		PL_PSS	$2d32e,SetCop_End,2
		PL_P	$2d388,PatchEnd

; --------------------------------------------------------
; Fix option handling
		PL_PSA	$25d20,.SetOptions,$25d2c
		PL_P	$10676,.SetNormalJoy
		PL_P	$106a0,.SetAdvancedJoy

		PL_P	$106c4,.SetOneButtonJoy
		PL_P	$106ea,.SetTwoButtonJoy

		PL_P	$105d4,.SetNormalDifficulty
		PL_P	$10604,.SetHardDifficulty

		PL_P	$10628,.SetMusicSound
		PL_P	$1064e,.SetSfxSound

		PL_PS	$78c,.WriteCorrectOptions
	
		PL_PSS	$104e6,.SaveOptions,2
; --------------------------------------------------------
; Fix access fault in weapon menu
	
		PL_B	$283ca,$6d			; ble -> blt

		PL_END
; --------------------------------------------------------

.GetKeyCode	moveq	#0,d0
		move.b	_keycode(pc),d0
		rts

.FixGfxStruct	move.l	($2e,a0),d0
		beq	.done
		move.l	d0,a1
		clr.l	($2e,a0)
		clr.w	($6a,a1)
.done		rts

.FixGfxStruct2	move.l	($2e,a0),d0
		beq	.done2
		move.l	d0,a1
		clr.w	($6a,a1)
.done2		rts

; On fast machines, the level redraw, that happens early on in each level's main logic,
; can finish too quickly and cause camera jump glitches.
; Buffers are swapped at end of main logic, and the field ($30ab,a5).b sets how often
; frames are expected to redraw. The interrupt uses frame count/redraw rate to determine
; when it needs to adjust camera positioning for front buffer.
; On an A500 the level redraw is always long enough that it achieves the expected rate.
; On fast machines the redraw finishes a frame early, and the interrupt goes wrong.
; The simplest fix is to always delay after redraw this until the Copper interrupt has
; counted up to redraw rate - field ($30aa,a5).b.
; Unfortunately it is not sufficient to wait add the point the buffers are swapped, because
; the early finish of level redraw ALSO affects drawing objects in the rest of the logic!
; Therefore the wait is added mid-logic, after the redraw of the level but before objects.
; We simply test if interrupt frame count == 0, because this ticks up as long as the logic
; code is flagged active: ($30ad,a5).b != 0.
REDRAW_WAIT_FIX	MACRO
		move.l	_expmem(pc),a0
		add.l	#(\1)+$1c,a0
		jsr	(a0)				; level redraw
.wait\@		tst.b	($30aa,a5)
		beq	.wait\@
		rts
		ENDM

.RedrawWaitFix8Way
		REDRAW_WAIT_FIX $1ddae

.RedrawWaitFixSideA
		REDRAW_WAIT_FIX $1e3ce

.RedrawWaitFixSideB
		REDRAW_WAIT_FIX $1e75a

.RedrawWaitFixSideC
		REDRAW_WAIT_FIX $1eb2c

.RedrawWaitFixVert
		REDRAW_WAIT_FIX $1e524

; ---------------------------------------------------------------------------
; Fixes/improvements for the option handling.

.SetNormalJoy
		lea	_AdvancedJoy(pc),a1
		clr.w	(a1)
.WriteOption
		; original code
		move.l	_expmem(pc),a1
		add.l	#$10a44+$1c,a1			; write options text
		jmp	(a1)

.SetAdvancedJoy
		lea	_AdvancedJoy(pc),a1
		move.w	#-1,(a1)
		bra.b	.WriteOption


.SetNormalDifficulty
		lea	_Difficulty(pc),a1
		clr.w	(a1)
		bra.b	.WriteOption

.SetHardDifficulty
		lea	_Difficulty(pc),a1
		move.w	#-1,(a1)
		bra.b	.WriteOption

.SetMusicSound
		lea	_Sound(pc),a1
		clr.w	(a1)
		bra	.WriteOption

.SetSfxSound
		lea	_Sound(pc),a1
		move.w	#-1,(a1)
		bra	.WriteOption

.SetOneButtonJoy
		lea	_TwoButtonJoy(pc),a1
		clr.w	(a1)
		bra.b	.WriteOption

.SetTwoButtonJoy
		lea	_TwoButtonJoy(pc),a1
		move.w	#-1,(a1)
		bra.b	.WriteOption


.SetOptions
		move.w	_Difficulty(pc),$26a4(a5)
		move.w	_Sound(pc),$30a0(a5)
		move.w	_AdvancedJoy(pc),$26a8(a5)
		move.w	_TwoButtonJoy(pc),$26a2(a5)
		rts

.WriteCorrectOptions
		move.l	_expmem(pc),a0
		add.l	#$10942+$1c,a0
		jsr	(a0)				; write menu
; Menu is always written using the default options.
; We need to write the currently used options.
		moveq	#OPTIONS_COUNT-1,d7
		lea	.Offsets(pc),a1			; offsets to "Write Option" text
		lea	_CurrentOptions(pc),a2
.write_options_loop
		move.l	(a1)+,d0
		move.l	_expmem(pc),a0
		tst.w	(a2)+
		beq.b	.standard_option_set
		movem.l	d0-a6,-(a7)
		jsr	(a0,d0.l)
		movem.l	(a7)+,d0-a6
.standard_option_set
		dbf	d7,.write_options_loop
		rts

; Save options to disk when user exits menu.
.SaveOptions	movem.l	d0-d1/a0-a2,-(sp)
		lea	_OptionsFile(pc),a0
		lea	_CurrentOptions(pc),a1
		moveq	#OPTIONS_SIZE,d0
		move.l	_resload(pc),a2
		jsr	resload_SaveFile(a2)
		movem.l	(sp)+,_MOVEMREGS
		; original code
		move.l	#$2240,($80,a6)
		rts

.Offsets	dc.l	$105da+$1c			; hard difficulty
		dc.l	$1062e+$1c			; sfx
		dc.l	$1067c+$1c			; advanced joy
		dc.l	$106ca+$1c			; two button joy


; ---------------------------------------------------------------------------
; Fixes for the graphics problems on fast machines.


.Call_VBI_Routines
		move.l	_expmem(pc),a0
		move.l	#$1eeae+$1c,d0
		jsr	(a0,d0.l)

; In the following routine, the screens are swapped and the
; Bplcon1 values are updated.
		move.l	_expmem(pc),a0
		move.l	#$9ee8+$1c,d0
		jsr	(a0,d0.l)

; Waiting for a certain raster line fixes the bug.
; This is merely a workaround than a proper fix but does the job
; for now.
.wait1							;move.w	d0,$dff180
		move.l	$dff004,d0
		and.l	#$1ff00,d0
		cmp.l	#15<<8,d0
		bne.b	.wait1

		move.l	_expmem(pc),a0
		move.l	#$25266+$1c,d0
		jsr	(a0,d0.l)
		rts



; ---------------------------------------------------------------------------
; Trainer stuff.


.SetMoney
		move.l	#$99999,$3c(a5)
		clr.w	$26ae(a5)
		rts


; ---------------------------------------------------------------------------
; Access fault fixes.

.FixFault
		lea	$6cd00,a0
		move.l	a0,a1
		move.l	_resload(pc),a2
		jsr	resload_Decrunch(a2)

; copy data backwards (as source and destination overlap)
; to correct destination
		lea	$6cd00,a0
		lea	$70000,a1
		add.l	#65536,a0			; end source area
		add.l	#65536,a1			; end of destination area
		move.w	#65536/4-1,d7
.copy		move.l	-(a0),-(a1)
		dbf	d7,.copy
		rts



; ---------------------------------------------------------------------------
; Blitter waits.

.wblit1		bsr.b	.WaitBlit
		move.l	#$ffff0000,$44(a6)
		rts


.WaitBlit
		tst.b	$02(a6)
.wblit		btst	#6,$02(a6)
		bne.b	.wblit
		rts

; ---------------------------------------------------------------------------
; Keyboard routines.


.HandleTrainerKeys
		movem.l	d0-a6,-(a7)
		moveq	#0,d0
		move.b	_keycode(pc),d0
		beq	.exit

		lea	.Tab(pc),a0
.loop		movem.w	(a0)+,d1/d2
		cmp.w	d0,d1
		beq.b	.key_found
		tst.w	(a0)
		bne.b	.loop

; check weapon keys
		cmp.b	#$01,d0
		blt.b	.noWeaponKey
		cmp.b	#$0a,d0
		bgt.b	.noWeaponKey


		move.l	_expmem(pc),a0
		add.w	#$1c,a0
		lea	$8cc(a0),a1

		move.l	a0,a2
		add.l	#$155a8,a2			; offset to weapon table

		subq.b	#1,d0
		mulu.w	#$1565c-$155a8,d0		; add offset to selected weapon
		add.w	d0,a2
		move.l	a2,(a1)+
		move.l	a2,(a1)
.noWeaponKey
		bra.b	.exit


.key_found
		jsr	.Tab(pc,d2.w)

.exit
		movem.l	(a7)+,d0-a6
		rts

.Tab		dc.w	$12,.RefreshEnergy-.Tab		; E
		dc.w	$35,.GetMaxBombs-.Tab		; B
		dc.w	$37,.GetMaxMoney-.Tab		; M
		dc.w	$11,.GetMaxWeaponPower-.Tab	; W
		dc.w	$21,.GetMaxSpeed-.Tab		; S
		dc.w	$22,.GetShield-.Tab		; D
		dc.w	$28,.GetMaxLives-.Tab		; L
		dc.w	$25,.GetHomingMissiles-.Tab	; H
		dc.w	$5f,.ShowHelp-.Tab		; Help
		dc.w	$36,.SkipLevel-.Tab		; N
		dc.w	$32,.ShowEnd-.Tab		; X
		dc.w	0				; end of table


.RefreshEnergy
		clr.w	$25ba(a5)
		rts

.GetMaxBombs
		move.b	#9,$30be(a5)
		rts

.GetMaxMoney
		move.l	#$99999,$3c(a5)
		rts

.GetMaxWeaponPower
		move.w	#6,$26ae(a5)
		rts

.GetMaxSpeed
		move.l	_expmem(pc),a0
		move.w	#24,$5af2+$1c(a0)
		rts

.GetShield
		move.w	#50*4,$1dae(a5)			; enable shield for 4 seconds
		rts

.GetMaxLives
		move.b	#9,$30bd(a5)
		rts

.GetHomingMissiles
		move.l	_expmem(pc),a0
		add.l	#$160d0+$1c,a0
		move.w	#-1,(a0)
		rts	

.SkipLevel
		move.l	_expmem(pc),a0
		add.l	#$1c+$25260,a0
		move.w	#$70,(a0)

; Next one is crucial, it stores the current
; speed in a backup variable. If this isn't done,
; ship movement will not work properly in next level.
; Took me (way too) long to find out.
		move.l	_expmem(pc),a0
		move.w	$5af2+$1c(a0),$5af4+$1c(a0)
		rts

.ShowEnd
		move.l	#$3f4,$d04(a5)	
		bra.b	.SkipLevel



; Routine displays a screen with the in-game keys.
; It is called if the "HELP" key is pressed during game.
; Stack space is used as Screen memory.

.ShowHelp
		lea	.Text(pc),a0
		bsr	HS_GetScreenHeight
		addq.w	#1,d0
		mulu.w	#640/8,d0
	
; use stack space as screen memory
; as SSP is in fast memory, USP needs to be used
		lea	.OldUSP(pc),a2

		move.l	usp,a1
		move.l	a1,(a2)

		sub.l	d0,a1
		move.l	a1,a2

; clear screen memory
		move.l	d0,d1
.cls		clr.b	(a1)+
		subq.l	#1,d1
		bne.b	.cls


		move.l	a2,a1
		bsr	ShowHelpScreen

		move.l	.OldUSP(pc),a0
		move.l	a0,usp
		rts

.OldUSP		dc.l	0


.Text		dc.b	"    Blastar In-Game Keys",10
		dc.b	10
		dc.b	"E: Refresh Energy     B: Get Bombs",10
		dc.b	"M: Get Money          W: Maximum Weapon Power",10
		dc.b	"S: Maximum Speed      D: Get Shield",10
		dc.b	"L: Get Lives          H: Get Homing Missiles",10
		dc.b	"N: Skip Level       1-0: Select Weapon",10
		dc.b	10
		dc.b	"Press left mouse button or fire to return to game.",10
		dc.b	0
		cnop	0,2


; ---------------------------------------------------------------------------
; Delay for the "Mission Objective" screen. Game originally shows these
; while loading and decrunching data from disk, which takes long enough that
; no delay is needed.
.WaitBeforeFadeDown
		movem.l	d0/a0,-(a7)
		moveq	#8*10,d0			; show screen for 8 seconds
		move.l	_resload(pc),a0
		jsr	resload_Delay(a0)

		move.w	#-1,$26aa(a5)			; original code, set "fade down" flag

		; Wait long enough for fade down (takes 16 steps).
		; Originally the game relies on the ProPack decrunch taking longer than
		; the fade, but on fast machines this can complete too quickly, resulting
		; in an incomplete fade, meaning the next time the copperlist is used,
		; the colours are >0 and the screen can briefly show the wrong thing
		; (corrupt graphics, previous screen, etc.).
		moveq	#20-1,d0
.wait		waitvb
		dbra	d0,.wait
		movem.l	(a7)+,d0/a0
		rts


; ---------------------------------------------------------------------------
; Proctection removal.
; The copylock code is copied to $800.w in the relocation routine.
; In the binary it's stored at offset $725c8.
.Copylock
		move.l	#$5ee0f501,d5			; Copylock key
		move.l	d5,$f4.w
		jmp	$800+($72e9c-$725c8).w
	

; ---------------------------------------------------------------------------
; Options loading
_LoadOptions	movem.l	d0-d1/a0-a2,-(sp)
		move.l	_resload(pc),a2
		lea	_OptionsFile(pc),a0
		jsr	resload_GetFileSize(a2)
		cmp.l	#OPTIONS_SIZE,d0
		bne	.done
		lea	_OptionsFile(pc),a0
		lea	_CurrentOptions(pc),a1
		jsr	resload_LoadFile(a2)
.done		movem.l	(sp)+,_MOVEMREGS
		rts
_OptionsFile	dc.b	"Blastar.options",0
		even
_CurrentOptions
_Difficulty	dc.w	0
_Sound		dc.w	0
_AdvancedJoy	dc.w	0
_TwoButtonJoy	dc.w	0
_OptionsEnd
OPTIONS_SIZE	EQU	(_OptionsEnd-_CurrentOptions)
OPTIONS_COUNT	EQU	OPTIONS_SIZE/2



; ---------------------------------------------------------------------------
; End sequence patches.

SetCop_End
; If DMA is not turned off, the end sequence will not work
; properly. In the game, the copperlist at $78000 is set at this
; point, but there is no valid copperlist at this address.
; However, as turning on copperlist DMA causes the end sequence
; not to work properly, all DMA will be disabled here so creating
; a valid copperist at $78000 is not required anymore.
	
		move.w	#$7ff,$dff096
		rts
	
;	lea	$78000,a0
;	move.l	#$01000200,(a0)+
;	move.l	#$01800000,(a0)+
;	move.l	#$ffdffffe,(a0)+
;	move.l	#$2001fffe,(a0)+
;	move.l	#$009c8010,(a0)+
;	move.l	#$fffffffe,(a0)

;	move.l	#$78000,$80(a6)
;	rts

PatchEnd
		bsr	Decrunch
		lea	PLEND(pc),a0
		lea	$1000.w,a1
		move.l	_resload(pc),a2
		jsr	resload_Patch(a2)

; copperlist at $78000 will be destroyed
; in the precalc routine hence we need to set the
; copperlist pointer to a copperlist from the
; end sequence
		move.l	#$1000+$9df4,$dff080

; and run the end sequence
		jmp	$1000.w

PLEND		PL_START
		; fix color bits in copperlists
		PL_ORW	$477c+2,1<<9
		PL_ORW	$5188+2,1<<9
		PL_ORW	$526c+2,1<<9
		PL_ORW	$536c+2,1<<9
		PL_ORW	$5400+2,1<<9
		PL_ORW	$9d1c+2,1<<9

		PL_P	$43da,AckLev6
		PL_P	$4430,AckLev6
		PL_ORW	$638+2,INTF_PORTS		; enable keyboard for quit
		PL_P	$450c,Decrunch			; relocate Propack decruncher

		PL_PSS	$6a8,FixDMAWait,2		; fix DMA wait in sample player
		PL_PSS	$6ea,FixDMAWait,2		; fix DMA wait in sample player
		PL_PSS	$844,FixDMAWait,2		; fix DMA wait in sample player
		PL_PSS	$886,FixDMAWait,2		; fix DMA wait in sample player

		PL_P	$4182,FixNoisePacker		; fix access fault in NoisePacker replayer
		PL_END

; ---------------------------------------------------------------------------

; Replaces game disk request.
; Drive number containing disk must be stored to ($26b4,a5).w (for use in loader).
; Just store ID-1 instead.
; d4 = disk ID ('TAR1','TAR2','TAR3')
; d0-d3/a0-a1 safe
DiskRequest	; LSByte contains ID 1/2/3
		moveq	#0,d0
		move.b	d4,d0
		sub.b	#'1',d0
		move.w	d0,($26b4,a5)
		rts

; d0.w: drive number (0-3)
; d1.w: sector
; d2.w: number of sectors to load
; d3.w: command
; a0.l: destination
; ----
; d0.w: error code (0: no error)
Loader		movem.l	d1-a6,-(a7)
		move.l	a0,a1			; a1 = addr
		lea	_LoadFilename(pc),a0
		add.b	#'1',d0
		move.b	d0,(4,a0)		; disk number to filename
		move.w	d1,d0
		bsr	_BytesToAscii		; sector to filename
		move.l	_resload(pc),a2
		move.l	a1,a3
		jsr	resload_LoadFile(a2)

		movem.l	(a7)+,d1-a6
		moveq	#0,d0
		rts

_BytesToAscii	;d0 = input bytes - same on return
		;a0 = filename pointer - has new name on return
		movem.l	d0/d5-d6,-(sp)
		moveq	#3,d5			;produce filename - add 2 per extra byte
.nl0		move.b	d0,d6			;get next 4 bits of value
		and.b	#$0f,d6
		add.b	#'0',d6
		cmp.b	#'9',d6			;check if greater than '9'
		ble	.ns0
		add.b	#('a'-'9'-1),d6		;use 'A'-'F' instead
.ns0		move.b	d6,(6,a0,d5)		;this assumes 'disk1_' start for filename
		lsr.l	#4,d0
		dbra	d5,.nl0
		movem.l	(sp)+,d0/d5-d6
		rts

_LoadFilename	dc.b	"disk1_0000",0
		even

; ---------------------------------------------------------------------------

Decrunch
		movem.l	d0-a6,-(a7)
		move.l	_resload(pc),a2
		jsr	resload_Decrunch(a2)
		movem.l	(a7)+,d0-a6
		rts

; ---------------------------------------------------------------------------


WRONGVER	pea	(TDREASON_WRONGVER).w
		bra	EXIT
QUIT		pea	(TDREASON_OK).w
EXIT		move.l	_resload(pc),a2
		bsr.b	KillSys
		jmp	resload_Abort(a2)


KillSys		move.w	#$7fff,$dff09a
		bsr.b	WaitRaster
		move.w	#$7ff,$dff096
		move.w	#$7fff,$dff09c
		rts


WaitRaster
.wait1		btst	#0,$dff005
		beq.b	.wait1
.wait2		btst	#0,$dff005
		bne.b	.wait2
		rts




AckCOP		move.w	#1<<4,$dff09c
		move.w	#1<<4,$dff09c
		rte

AckCOP_R
		move.w	#1<<4,$dff09c
		move.w	#1<<4,$dff09c
		rts

AckVBI		move.w	#1<<5,$dff09c
		move.w	#1<<5,$dff09c
		rte

AckVBI_R
		move.w	#1<<5,$dff09c
		move.w	#1<<5,$dff09c
		rts

AckLev6		move.w	#1<<13,$dff09c
		move.w	#1<<13,$dff09c
		rte

AckLev6_R
		move.w	#1<<13,$dff09c
		move.w	#1<<13,$dff09c
		rts

; Access fault can randomly occur in NoisePacker player if ptr is null.
; Search $b068fffc
FixNoisePacker	; borrow d0 to check if a0 is valid
		move.l	a0,d0
		beq	.skipCheck
		; a0 valid, so do full check
		move.w	(a6),d0
		cmp.w	(-4,a0),d0
		bne	.exit
		move.w	(-2,a0),(a6)
.exit		rts
.skipCheck	; original value copy, just in case
		move.w	(a6),d0
		rts


FixDMAWait
		movem.l	d0/d1,-(a7)
		moveq	#5-1,d0
.loop		move.b	$dff006,d1
.wait		cmp.b	$dff006,d1
		beq.b	.wait
		dbf	d0,.loop
		movem.l	(a7)+,d0/d1
		rts

		include	"whdload/keyboard.s"
