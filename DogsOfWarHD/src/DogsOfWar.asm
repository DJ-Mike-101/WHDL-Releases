;*---------------------------------------------------------------------------
; Program:	DogsOfWar.asm
; Contents:	Slave for "Dogs of War" (c) 1989 Elite Systems
; Author:	DJ Mike
; Supplier:	Carlo Pirri
; History:	
; Version 3.0 (2026-12-17)
; - Real files used instead of disk images (reinstall needed)
; - Joypad support updated to use WHDLoad ReadJoyPort
; - Highscore crash fixed (Mantis issue #6950)
; - Fixed invincibility cheat to be on from start (Mantis issue #5914)
; Version 2.0 (2021-07-27)
; - Disk imager adjusted to read missing tracks (NOTE: Requires reinstall from any prior version)
; - Stray protection track reading code removed 
;   (fixes missing weapon screen on very fast CPU machines / WinUAE due to overwriting game data)
; - Merged trainer settings into single CUSTOM1 bitmask to free up other flags
; - Splash screen shows trainer options + enhanced controls mode
; - Enhanced controls for CD32 joypads and 2/3-button joysticks (enable with CUSTOM2=1)
;   - Blue/button 2 switches weapon
;   - Green/button 3 switches manual/automatic fire
;   - Pause button pauses and unpauses the game (CD32 pads only)
;   - Yellow+shoulder buttons quits the game (CD32 pads only)
; - Fast memory now completely optional for 512k chip machines
; - More stack pointers moved to fastmem if available
; - Delay+button wait added to initial splash screen on startup
; - Highscores now wait for fire button so they don't immediately disappear
; - Can skip highscore name entry with fire button (game automatically fills in a random name)
; - Screen showing number of players selected has a delay so it doesn't flash by
; - Game over screen has an extra wait so the music finishes properly
; - Fixed bug with corrupted highscores when save file was missing
; - Updated to use latest WHDLoad features
; - Source code included
; Version 1.3 (2006-01-08)
; - Freezing bug in WinUAE fixed
; - Start a 1 or 2 player game using the fire button on each controller respectively
; Version 1.2
; - Disk image optimised to save space and skip unused tracks with bad data
; Version 1.1
; - Supports original release
; - Protec protection removed
; Version 1.0 (2002-08-04)
; - Game loads entirely from HD
; - Supports Budget version
; - Decompression moved to fastmem if available
; - Empty DBF Loops fixed (x6)
; - Blitter waits inserted (x22)
; - Fixed a bug in the game's Quit To Menu button (F1)
;   You could jump to the menu during the loading sequence
;   prematurely, which would screw up the graphics later :-)
; - Fixed two more bugs in game keyboard routine with "TIMBO" cheat active when you pressed TAB
; - Fixed the game's hidden debug mode to work in WHDLoad
; - Highscores loaded from and saved to HD (except when you cheat)
; - Trainer modes available:
;   * Invincibility - set CUSTOM1=1 and press F5 during game
;     (equivalent to game's "TIMBO" cheatmode)
;   * Infinite Lives - set CUSTOM1=2
;   * Infinite Ammo - set CUSTOM1=4
;   * Infinite Cash - set CUSTOM1=8
;   * Level Skip - set CUSTOM1=16 and press HELP during game
; - Quit to Workbench at any time (Default key: F10)
; - Rom/MagicWB/New/Color/Exoticons made by Captain HIT
; Requires:	WHDLoad 19+
; Copyright:	Public Domain
; Language:	68000 Assembler
; Translator:	vasm
;---------------------------------------------------------------------------*

		INCDIR	Work:Includes/
		INCLUDE	whdload.i
		INCLUDE	whdmacros.i

		IFD BARFLY
		OUTPUT	"DogsOfWar.slave"
		BOPT	O+			;enable optimizing
		BOPT	OG+			;enable optimizing
		BOPT	ODd-			;disable mul optimizing
		BOPT	ODe-			;disable mul optimizing
		BOPT	w4-			;disable 64k warnings
		BOPT	wo-			;disable warnings
		SUPER				;disable supervisor warnings
		ENDC

;======================================================================

_base		SLAVE_HEADER			;ws_Security + ws_ID
		dc.w	19			;ws_Version
		dc.w	WHDLF_NoError|WHDLF_EmulTrap	;ws_flags
		dc.l	$80000			;ws_BaseMemSize = 512K
		dc.l	0			;ws_ExecInstall
		dc.w	_Start-_base		;ws_GameLoader
		dc.w	_data-_base		;ws_CurrentDir
		dc.w	0			;ws_DontCache
_keydebug	dc.b	0			;ws_keydebug
_keyexit	dc.b	$59			;ws_keyexit = F10
_expmem		dc.l	-$2000			;ws_ExpMem = 8K (optional)
		dc.w	_name-_base		;ws_name
		dc.w	_copy-_base		;ws_copy
		dc.w	_info-_base		;ws_info
		dc.w	0                       ;ws_kickname
		dc.l	0                       ;ws_kicksize
		dc.w	0                       ;ws_kickcrc
		dc.w	_config-_base		;ws_config

;============================================================================

_name		dc.b	"Dogs of War",0
_copy		dc.b	"1989 Elite Systems",0
_info		dc.b	"Installed and fixed by DJ Mike",10
		dc.b	"Version 3.0 "
 		IFD	BARFLY
		dc.b	"("
		DOSCMD	"newdate2 noday cutcr sm >T:date"
		INCBIN	"T:date"
		dc.b	")"
		ELSE
		dc.b	"(29.11.2002)"
		ENDC
		dc.b	0
		EVEN
_data		dc.b	"data",0
_config
		dc.b    "C1:X:Invincibility (F5 to toggle):0;"
		dc.b	"C1:X:Infinite Lives:1;"
		dc.b	"C1:X:Infinite Ammo:2;"
		dc.b	"C1:X:Infinite Cash:3;"
		dc.b	"C1:X:Level Skip (press HELP):4;"
		dc.b	"C2:B:Enhanced CD32 controls;"
		dc.b	0
		even

C1_INVINCIBLE	equ	0
C1_INF_LIVES	equ	1
C1_INF_AMMO	equ	2
C1_INF_CASH	equ	3
C1_LEVEL_SKIP	equ	4

; NOTE: Game loads to $20000 initially, then relocates code from start+$1c to $2c00.
; Any conversion from exe offset to absolute mem is: $2be4+exe offset
MAIN_ADDR	equ	$20000
MAIN_RELOC_ADDR	equ	$2be4


;======================================================================
_Start	;	A0 = resident loader
;======================================================================


		lea	_resload(pc),a1
		move.l	a0,(a1)			;save for later use

_restart	
		sub.l	a5,a5			;Needed for game's a5 data structure

		bsr	_SetupKeyboard		;Setup WHDL's own keyb routine

		move.w	#0,$1e6(a5)
		move.w	#1,$1E8(a5)
		move.w	#12,$2FC(a5)
		move.l	#MAIN_ADDR,$1EC(a5)
		bsr	_DOWLoader		;Load main code

		move.l	_expmem(pc),d0
		beq	.NoFast
		move.l	d0,a0

		;Change SSP to use fastmem in several places
		add.l	#$2000,a0
		move.l	a0,MAIN_ADDR+$36+2
		move.l	a0,MAIN_ADDR+$d24+2
		move.l	a0,MAIN_ADDR+$d40+2
		move.l	a0,MAIN_ADDR+$e8a+2
		move.l	a0,MAIN_ADDR+$4a44+2
		move.l	a0,MAIN_ADDR+$4b60+2

		;Copy decruncher to fast mem
		lea	MAIN_ADDR+$cb38,a0
		move.l	_expmem(pc),a1
		move.l	#(($cc34-$cb38)/2)-1,d0
		bsr	_CopyMem
		; Patch original routine to use fastmem one
		move.w	#$4ef9,MAIN_ADDR+$cb38
		move.l	_expmem(pc),MAIN_ADDR+$cb38+2
		
.NoFast
		lea	_tags(pc),a0
		move.l	_resload(pc),a2
		jsr	resload_Control(a2)	;Initialise tags

		lea	_CheatsUsed(pc),a0
		lea	_Custom1(pc),a1
		; If any cheat is used, mark _CheatsUsed so highscores are disabled
		tst.b	(a1)
		beq	.noCheats
		move.w	#1,(a0)
.noCheats
		lea	MAIN_ADDR+$1e4c,a0
		lea	MAIN_ADDR+$844c,a1
		bsr	_BlitScanner		;Fixes 21 BlitWaits

		lea	_PL_Main(pc),a0
		lea	MAIN_ADDR,a1
		move.l	_resload(pc),a2
		jsr	resload_Patch(a2)	;Patch main loader

		jmp	$2001c

; NOTES
; Game keys: F8 = pause, F9 = unpause
; TIMBO mode enabled:
; F5 = toggle invulnerability
; SPACE = jump ahead (vertical level parts only)

; a5 = pointer to game data structure (actually set to $0)
; ($2d8,a5).w	-1 = TIMBO cheat/debug mode enabled; 0 = disabled
; ($2da,a5).w	$ff00 = invulnerability active; 0 = no cheat; (also enables SPACE jump ahead)
; ($28a,a5).w	-1 = Level complete; 0 = level failed (if player dies)
; ($300,a5).w	Player number (0/1 = pl 1/2) (used for accessing player data at $360/3fc)
; ($360,a5)..($3fc,a5) - player 1 data
; ($368,a5).l	Player 1 score
; ($36e,a5).b	Joy1 (player 1) right
; ($36f,a5).b	Joy1 (player 1) left
; ($370,a5).b	Joy1 (player 1) up
; ($371,a5).b	Joy1 (player 1) down
; ($372,a5).b	Joy1 (player 1) fire
; ($3fc,a5)..($498,a5) - player 2 data
; ($404,a5).l	Player 2 score
; ($40a,a5).b	Joy0 (player 2) right
; ($40b,a5).b	Joy0 (player 2) left
; ($40c,a5).b	Joy0 (player 2) up
; ($40d,a5).b	Joy0 (player 2) down
; ($40e,a5).b	Joy0 (player 2) fire

; ($1e18,a5).b	Last key pressed

; ROUTINES:
; $7ed2 = music player (called from lev2 interrupt)
; --> ($26c,a5).w controls whether music player is enabled (possible music on/off option?)
; $7eb8 = start music track, d0=track ID
; - track IDs:
;	0 = title, 1 = level/weapon select, 2 = UNUSED jingle, 3 = level complete,
;	4 = UNUSED jingle, 5 = high score, 6 = loading screen jingle, 7 = game over

; $2dd0 - show highscores

; $95aa - read keyboard for weapon switch & auto/manual switch for P1+P2
; Keycode is offset into a lookup table at $9c84
; Each table value is a byte between 0-3
; 0 = switch P1 weapon
; 1 = switch P2 weapon
; 2 = switch P1 auto/manual
; 3 = switch P2 auto/manual

;_ScoreTest	move.l	#12340,($368,a5)
;		rts
		
_PL_Main	PL_START
		;PL_PSS	$e6c,_ScoreTest,$f26-$e6c-6	;Uncomment to go straight to highscores on title screen with score entry
		; Infinite lives if custom1 bit set
		PL_IFC1X C1_INF_LIVES
		PL_NOP	$7e8a,2			;subq.w #1,(a4) -> nop
		PL_ENDIF
		; Infinite ammo if custom1 bit set
		PL_IFC1X C1_INF_AMMO
		PL_NOP	$8214,6			;subi.w #1,(a3,d0.w) -> nop
		PL_ENDIF
		; Infinite cash if custom1 bit set
		PL_IFC1X C1_INF_CASH
		PL_NOP	$80be,4			;weapon purchase: sub.l d6,$58(a4) -> nop
		PL_NOP	$ac5a,4			;ammo purchase: sub.l d6,$58(a4) -> nop
		PL_ENDIF
		;PL_R	$52ee			; Disables music player
		PL_PS	$c31e,_TitleWait	; Brief wait on loading splash screen
		PL_PS	$f2e,_HighsButWait	; Button wait on high scores
		PL_PSS	$4bfa,_RestartFix,2	; Fix F1 to restart to avoid crash
		PL_NOP	$546a,8			; NOP a second F1 check we don't need
		PL_P	$4ddc,_DOWLoader	; Patch game's loader
		PL_R	$4eee			; Disable disk access routines
		PL_S	$4f30,$4F58-$4F30	; |
		PL_R	$5018			; |
		PL_S	$4f7c,$4FB4-$4F7C	; *
		PL_PS	$4be6,_KeybPatch	; Patch game's keyb routine
		PL_P	$182,_LoadHighs		; Better place to load Highscores (v1.1)
		PL_PSS	$c50,_SaveHighs,2	; Patch to Save Highscores
		PL_L	$545e,$4e714e71		; NOP two keychecks that crash
		PL_L	$5466,$4e714e71		; with TIMBO cheat mode when TAB pressed
		PL_P	$549c,_patchdebug	; Patch the game's F7 debug routine
		PL_PS	$4c40,_DBFDelay100 	; Empty DBF Loop fixes
		PL_PSS	$50fe,_DBFDelay1280,2	; |
		PL_PSS	$5144,_DBFDelay1280,2	; |
		PL_PSS	$51a2,_DBFDelay1280,2	; |
		PL_PSS	$51e8,_DBFDelay1280,2	; *
		PL_PSS	$4836,_Blit_6432_58,2 	; Manual BlitWait fix
		PL_R	$e00			; Disable read of Protec track
		PL_P	$2076,_ProtecFix	; Patch Protec check
		PL_P	$cc9e,_SelPatch		; Patch to allow fire button to start 1/2 player game
		PL_PS	$9822,_NumPlayerScrWait	; Patch num players splash screen to wait briefly
		PL_PS	$7da2,_GameOverScrWait	; Patch game over screen to wait briefly
		PL_PS	$60a,_ScoreEntry	; Patch highscore entry to allow fire to skip
		; Enable CD32 control enhancements if custom2 set
		PL_IFC2
		PL_PSS	$4c8a,_VblJoypad,$4d0a-$4c90	; Replace game joystick read with ReadJoypad
		PL_PSS	$69c6,_JoypadExtra,$69d2-$69cc	; Extra buttons switch weapon+autofire
		PL_P	$539c,_PauseCheck	; Enhanced version of pause game routine
		PL_ENDIF
		PL_END

; Game resets to title screen if F1 is pressed.
; However if pressed before initial load has finished, it crashes!
; Luckily we're now remembering if title screen has been seen for first time buttonwait,
; so just reuse that.
_RestartFix	bsr	_HasSeenTitle
		beq	.end
		cmp.b	#$50,d0			; Check for F1
		bne	.end
		jmp	MAIN_RELOC_ADDR+$d1e	; Resets game back to title screen
.end		rts

; Text screen showing number of players selected instantly flashes by due to
; disk load being instantaneous - so add a short pause so it can still be seen
; (since it is useful to know if 1 or 2 players was selected
_NumPlayerScrWait
		movem.l	d0,-(sp)
		; Pause for 1 second
		move.l	#50-1,d0
.vbloop		waitvb
		dbf	d0,.vbloop
		movem.l	(sp)+,d0
		; Game code
		move.w	#$a0,($270,a5)
		rts

; Game over screen finishes a bit too quickly due to disk load being instantaneous.
; Add a short pause so music track finishes fully.
_GameOverScrWait
		movem.l	d0,-(sp)
		; Pause for 3.5 seconds (just long enough to finish the track)
		move.l	#175-1,d0
.vbloop		waitvb
		dbf	d0,.vbloop
		movem.l	(sp)+,d0
		; Game code
		move.l	#$e7ef0,d7
		rts
		
; Game normally pauses with F8 and unpauses with F9 or either joystick fire button.
; This enhances it with CD32 Pause button
_PauseCheck	movem.l	d0,-(sp)
		cmpi.b	#$57,($1e18,a5)		; F8 to pause
		beq	.doPause
		move.l	_JoyPort0Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doPause
		move.l	_JoyPort1Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doPause
		bra	.end
.doPause	; Wait for all buttons + F8 to be released
		cmpi.b	#$57,($1e18,a5)
		beq	.doPause
		move.l	_JoyPort0Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doPause
		move.l	_JoyPort1Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doPause
.buttonWait	; Wait for F8 or F9 or Play or Red buttons to be pressed
		cmpi.b	#$57,($1e18,a5)
		beq	.doUnpause
		cmpi.b	#$58,($1e18,a5)
		beq	.doUnpause
		tst.b	($372,a5)
		bne	.doUnpause
		tst.b	($40e,a5)
		bne	.doUnpause
		move.l	_JoyPort0Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doUnpause
		move.l	_JoyPort1Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doUnpause
		bra	.buttonWait
.doUnpause	; And again wait for all buttons + F8 + F9 to be released
		cmpi.b	#$57,($1e18,a5)
		beq	.doUnpause
		cmpi.b	#$58,($1e18,a5)
		beq	.doUnpause
		tst.b	($372,a5)
		bne	.doUnpause
		tst.b	($40e,a5)
		bne	.doUnpause
		move.l	_JoyPort0Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doUnpause
		move.l	_JoyPort1Held(pc),d0
		btst	#RJPB_PLAY,d0
		bne	.doUnpause
.end		movem.l	(sp)+,d0
		rts
		
; Replacement joystick/joypad reading routine for game's own.
; This uses ReadJoypad so we can grab extra buttons for switching weapons etc. plus quit combo		
_VblJoypad	move.l	d0,-(sp)
		; Read controls into joy0+joy1 
		bsr	_ReadJoyPort
		; Read joy0 (player 2) controls into game locations
		move.l	_JoyPort0Held(pc),d0
		btst	#RJPB_RIGHT,d0
		sne.b	($40a,a5)
		btst	#RJPB_LEFT,d0
		sne.b	($40b,a5)
		btst	#RJPB_UP,d0
		sne.b	($40c,a5)
		btst	#RJPB_DOWN,d0
		sne.b	($40d,a5)
		btst	#RJPB_RED,d0
		sne.b	($40e,a5)
		; Read joy1 (player 1) controls into game locations
		move.l	_JoyPort1Held(pc),d0
		btst	#RJPB_RIGHT,d0
		sne.b	($36e,a5)
		btst	#RJPB_LEFT,d0
		sne.b	($36f,a5)
		btst	#RJPB_UP,d0
		sne.b	($370,a5)
		btst	#RJPB_DOWN,d0
		sne.b	($371,a5)
		btst	#RJPB_RED,d0
		sne.b	($372,a5)
		; Allow quit if both shoulder buttons + yellow pressed on CD32 pad
		btst    #RJPB_REVERSE,d0
		beq.b   .noquit
		btst    #RJPB_FORWARD,d0
		beq.b   .noquit
		btst    #RJPB_YELLOW,d0
		bne 	_exit
.noquit
		move.l	(sp)+,d0
		rts
		
; Remember last joy0+1 bits so we can detect first pressed events
_LastJoy0	dc.l	0
_LastJoy1	dc.l	0

_JoypadExtra	; First do original keyboard check
		move.b	($1e18,a5),d1
		; Bad keycode - try joypad lookup
		bmi	.tryJoypad
		; Game keycode table lookup
		move.b	(a0,d1.w),d0
		; If code is #$ff, try joypad
		bmi	.tryJoypad
		; Pass keycode table lookup back to game
		rts
.tryJoypad	movem.l	a0/d2,-(sp)
		; Try joy1 (player 1) controls
.blueP1		lea	_LastJoy1(pc),a0
		move.l	(a0),d2
		move.l	_JoyPort1Held(pc),d1
		move.l	d1,(a0)
		; Only consider buttons newly pressed 
		not.l	d2
		and.l	d2,d1
		btst	#RJPB_BLUE,d1
		beq	.greenP1
		; Blue switches weapon
		move.b	#0,d0
		bra	.end
.greenP1	btst	#RJPB_GREEN,d1
		beq	.blueP2
		; Green switches autofire
		move.b	#2,d0
		bra	.end
		; Try joy1 (player 2) controls
.blueP2		lea	_LastJoy0(pc),a0
		move.l	(a0),d2
		move.l	_JoyPort0Held(pc),d1
		move.l	d1,(a0)
		; Only consider buttons newly pressed 
		not.l	d2
		and.l	d2,d1
		btst	#RJPB_BLUE,d1
		beq	.greenP2
		; Blue switches weapon
		move.b	#1,d0
		bra	.end
.greenP2	btst	#RJPB_GREEN,d1
		beq	.noMatch
		; Green switches autofire
		move.b	#3,d0
		bra	.end
.noMatch	; Nothing pressed - set d0 to #$ff as game uses this to skip control code
		move.b	#$ff,d0
.end		movem.l	(sp)+,a0/d2
		rts

; Patch score entry to allow fire to skip (game enters a random choice of name if nothing entered).
; If fire pressed, spoof pressing Enter key.
_ScoreEntry	; If buttons are already pressed, wait
		tst.b	($372,a5)
		bne	_ScoreEntry
		tst.b	($40e,a5)
		bne	_ScoreEntry
		; Test game's own fire buttons, so we can make this work even with CD32 controls off
		tst.b	($372,a5)
		bne	.spoofEnter
		tst.b	($40e,a5)
		bne	.spoofEnter
		move.b	($1e18,a5),d0		; Game code (reads keyboard key)
		beq	_ScoreEntry
		rts
.spoofEnter	; Wait for fire to be released
		tst.b	($372,a5)
		bne	.spoofEnter
		tst.b	($40e,a5)
		bne	.spoofEnter
		; Spoof enter key being pressed
		move.b	#$44,d0
		rts

_ProtecFix	; Game reads long Protec track, measures distance between $4454 sync markers,
		; subs $1a2c and stores the result in ($23a,a5).
		; Result must be positive for check to pass.
		move.l	#$100,d5
		move.l	d5,($23a,a5)
		rts

; Add a delay+button wait to loading text screen
_TitleWait	movem.l	d0/a0,-(sp)
		; Only do long delay + cheat checks on first time seeing title
		bsr	_HasSeenTitle
		beq	.firstDelay
		; Not first time - wait 0.5 seconds @ 50 Hz
		move.l	#25-1,d0
		bra	.vbloop
.firstDelay	; Mark title as seen - also used for F1 restart crash fix
		lea	_SeenTitle(pc),a0
		move.w	#1,(a0)
		; Also check if Invincibility cheat is enabled (i.e. TIMBO cheat)
		; and set the game flags to activate cheat + key toggles
		bsr	_InvincibleEna
		beq	.aftercheat
		st	($2d8,a5)			; enable TIMBO key checks
		not.w	($2da,a5)			; enable invincibility
.aftercheat		
		; Wait 3 seconds @ 50 Hz
		move.l	#150-1,d0
.vbloop		waitvb
		; Pressing fire skips screen
		tst.b	($372,a5)
		bne	.end
		tst.b	($40e,a5)
		bne	.end
		dbra	d0,.vbloop
.end		; Wait for fire buttons to release
		tst.b	($372,a5)
		bne	.end
		tst.b	($40e,a5)
		bne	.end
		movem.l	(sp)+,d0/a0
		; game code
		st	($322,a5)
		moveq	#6,d0
		rts

; Checks if user has seen title - zero if not seen, non-zero if seen
_HasSeenTitle	move.w	_SeenTitle(pc),-(sp)
		tst.w	(sp)+
		rts
	
; Add a buttonwait to the highscores	
_HighsButWait	bsr	_ButtonWait
		; game code
		move.l	#$895440,d7
		rts

; Routine to wait for fire button on either controller to be pressed.
; Will first wait for buttons to be released so whatever is calling to wait
; doesn't instantly skip.
_ButtonWait	; If buttons are already pressed, wait
		tst.b	($372,a5)
		bne	_ButtonWait
		tst.b	($40e,a5)
		bne	_ButtonWait
.doWait		; Now wait for fire buttons to be pressed 
		tst.b	($372,a5)
		bne	.end
		tst.b	($40e,a5)
		bne	.end
		bra	.doWait
.end		; And again wait for buttons to be released
		tst.b	($372,a5)
		bne	.end
		tst.b	($40e,a5)
		bne	.end
		rts
		
; Patch 1/2 player select screen to also allow fire buttons to start game.
; P1 fire starts 1-player game, P2 fire starts 2-player game
_SelPatch	; Check that fire buttons aren't already being held down otherwise it skips screen!
		tst.b	($372,a5)
		bne	_SelPatch
		tst.b	($40e,a5)
		bne	_SelPatch
		; Now wait for either keyboard or fire buttons to select number of players.
		; The key checks are from the game - we're just adding fire button checks.
.try1		cmpi.b	#$1d,$1e18(a5)	
		beq	.player1
		cmpi.b	#1,$1e18(a5)
		beq	.player1
		tst.b	($372,a5)
		beq	.try2
.player1	clr.w	$234(a5)
		bra	.end
.try2		cmpi.b	#$1e,$1e18(a5)
		beq	.player2
		cmpi.b	#2,$1e18(a5)
		beq	.player2
		tst.b	($40e,a5)
		beq	.try1
.player2	move.w	#-1,$234(a5)
.end		rts

; Scans for blitter writes and patches to add a wait
_BlitScanner	;A0 = Start, A1 = End
.blitNext	cmp.l	a0,a1
		bmi	.blitDone
		move.l	(a0),d0
.blitD7Check	cmp.l	#$33c700df,d0
		bne	.blitD6Check
		cmp.w	#$f058,(4,a0)
		bne	.blitNotFound
		move.w	#$4eb9,(a0)+
		pea	_Blit_d7_58(pc)
		move.l	(sp)+,(a0)+
		bra	.blitNext
.blitD6Check	cmp.l	#$33c600df,d0
		bne	.blitNotFound
		cmp.w	#$f058,(4,a0)
		bne	.blitNotFound
		move.w	#$4eb9,(a0)+
		pea	_Blit_d6_58(pc)
		move.l	(sp)+,(a0)+
		bra	.blitNext
.blitNotFound	add.l	#2,a0
		bra	.blitNext
.blitDone	rts

_WaitBlit	BLITWAIT
		rts

_Blit_d7_58	move.w	d7,$dff058
		bra	_WaitBlit

_Blit_d6_58	move.w	d6,$dff058
		bra	_WaitBlit

_Blit_6432_58	move.w	#$6432,$dff058
		bra	_WaitBlit

_DBFDelay100	movem.l	d0-d1,-(sp)
		moveq	#2,d1
		bra	_int2w1
_DBFDelay1280	movem.l	d0-d1,-(sp)
		moveq	#32,d1
		bra	_int2w1
_DBFDelay512	movem.l	d0-d1,-(sp)
		moveq	#12,d1
;		bra	_int2w1
_int2w1		move.b	(_custom+vhposr),d0
.int2w2		cmp.b	(_custom+vhposr),d0
		beq	.int2w2
		dbf	d1,_int2w1
		movem.l	(sp)+,d0-d1
		rts

_patchdebug	move.l	$c,$bc			;Game simulates an address error which
		trap	#15			;normally fails because WHDL moves VBR

_KeybPatch	move.b	$BFEC01,d0		;Ripped code

		movem.l	d0/a0,-(sp)
		not.b	d0
		lsr.b	#1,d0

		cmp.b	_keyexit(pc),d0		;Compare for exit
		beq	_exit

		cmp.b	#$59,d0
		bne	.levskip

.levskip	bsr	_LevSkipEna
		beq	.end
		cmp.b	#$5f,d0			;Check for HELP for Level Skip
		bne	.end
		not.w	$28a			;$28a = #$FFFF = Level complete

.end		movem.l	(sp)+,d0/a0
		rts

_InvincibleEna	move.b	_Custom1(pc),-(sp)
		btst.b	#C1_INVINCIBLE,(sp)+
		rts

_LevSkipEna	move.b	_Custom1(pc),-(sp)
		btst.b	#C1_LEVEL_SKIP,(sp)+
		rts
		
_CopyMem	move.w	(a0)+,(a1)+
		dbf	d0,_CopyMem
		rts

HIGHS_ADDR_A	equ	$1f0
HIGHS_LEN_A	equ	$24
HIGHS_ADDR_B	equ	$30cc
HIGHS_LEN_B	equ	$de
HIGHS_TOTAL_LEN	equ	(HIGHS_LEN_A+HIGHS_LEN_B)

HIGHS_PACK_ADDR	EQU	$7f000
;This routine cuts in when the game is initialising the scores during the load sequence
_LoadHighs	move.w	#$4f,($1e8,a5)		; original code

		bsr	_LoadHighsFile		
		; 0 if highs file couldn't be found
		beq	.end
		movem.l	d0/a0-a2,-(sp)
		lea	HIGHS_PACK_ADDR,a2
		lea	(0,a2),a0		;Source = first half of save
		lea	HIGHS_ADDR_A,a1		;Dest = game highscore addr A
		move.l	#(HIGHS_LEN_A/2)-1,d0
		bsr	_CopyMem
		lea	(HIGHS_LEN_A,a2),a0	;Source = second half of save
		lea	HIGHS_ADDR_B,a1		;Dest = game highscore addr B
		move.l	#(HIGHS_LEN_B/2)-1,d0
		bsr	_CopyMem
		movem.l	(sp)+,d0/a0-a2
.end		rts

_SaveHighs	move.w	#$4000,$dff024		;ripped code
						;This routine cuts in when the user
		movem.l	d0/a0-a2,-(sp)		;finishes entering his/her name
		lea	HIGHS_PACK_ADDR,a2
		lea	HIGHS_ADDR_A,a0		;Source = game highscore addr A
		lea	(0,a2),a1		;Dest = first half of save
		move.l	#((HIGHS_LEN_A)/2)-1,d0
		bsr	_CopyMem
		lea	HIGHS_ADDR_B,a0		;Source = game highscore addr B
		lea	(HIGHS_LEN_A,a2),a1	;Dest = second half of save
		move.l	#(HIGHS_LEN_B/2)-1,d0
		bsr	_CopyMem

		tst.b	($2d8,a5)		;Check to see if "TIMBO" cheat is active
		beq	.aftercheat		;- #$FF at $2d8 if it is
		; Mark cheats as used so highscores don't save
		lea	_CheatsUsed(pc),a0
		move.w	#1,(a0)

.aftercheat	movem.l	(sp)+,d0/a0-a2

		bsr	_SaveHighsFile

		rts

_LoadHighsFile	movem.l	d0-d1/a0-a3,-(sp)	;Generic highscore handler

		lea	HIGHS_PACK_ADDR,a1
		move.l	a1,a3
		lea	_Highs(pc),a0
		move.l	_resload(pc),a2
		jsr	resload_GetFileSize(a2)
		tst.l	d0
		beq	_NoHighsFound

		lea	_Highs(pc),a0		;a0 = Filename
		move.l	a3,a1			;a1 = Address
		jsr	resload_LoadFile(a2)
		move.l	a3,a1
		move.l	#HIGHS_TOTAL_LEN,d0
		bsr	_Encrypt		; Decrypt scores
		; Test d0 so caller gets non-zero result
		tst.l	d0
_NoHighsFound	movem.l	(sp)+,d0-d1/a0-a3
		rts
;-----
_SaveHighsFile	movem.l	d0-d1/a0-a2,-(sp)

		move.w	_CheatsUsed(pc),d0	;Check if user is a cheat
		bne	_DoNotSave

		move.l  _resload(pc),a2
		lea	_Highs(pc),a0		;a0 = Filename
		lea	HIGHS_PACK_ADDR,a1	;a1 = Address
		move.l	#HIGHS_TOTAL_LEN,d0	;d0 = length
		bsr	_Encrypt		; Encrypt scores
		jsr	resload_SaveFile(a2)	;Save scores
	
_DoNotSave	movem.l	(sp)+,d0-d1/a0-a2
		rts
;-----
_Encrypt	movem.l	d0/a1,-(sp)
.enc		eor.b	d0,(a1)+
		subq.l	#1,d0
		bne.s	.enc
		movem.l	(sp)+,d0/a1
		rts

;=========================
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

_DOWLoader	;$1e6(a5) = Side, $1e8(a5) = Start track, $17e(a5) = Current track
		;$2fc(a5) = Number of tracks, $1ec(a5) = Address

		movem.l	d0-d3/d7/a0-a3,-(sp)

		lea	_LoadFilename(pc),a0
		move.w	$1e6(a5),d0		; side
		lsl.w	#8,d0
		move.b	($1e8+1,a5),d0		; track
		bsr	_BytesToAscii		; a0 = filename
		move.l	$1ec(a5),a1		; a1 = address
		move.l	a1,a3
		move.l	_resload(pc),a2
		jsr	resload_LoadFileDecrunch(a2)

; 		lea	_addrstore(pc),a0	;This needs to be done for
; 		move.l	$1ec(a5),(a0)		;another DBF loop patch

; 		clr.l	d0			
; 		move.w	$1e8(a5),d0		;d0 = Track offset
; 		move.l	d0,d2			;Use d2 for track comparisons

; 		tst.w	$1e6(a5)		
; 		bne	.side1
; .side0		move.l	#0,d7			;d7 = Initial image offset
; 		bra	.calcTrkOff
; .side1		move.l	#$4c*$1400,d7

; .calcTrkOff	cmp.w	#0,d2			;No track 0 (1)
; 		blt	.doLoad
; 		subq	#1,d0
; 		cmp.w	#41,d2			;No tracks 39 to 41 (3)
; 		blt	.doLoad
; 		subq	#3,d0

; .doLoad		mulu	#$1400,d0		;d0 = Byte offset
; 		add.l	d7,d0			;d0 = Final offset

; 		moveq	#1,d2
; 		clr.l	d3
; 		move.w	$2FC(a5),d1		;d1 = Track read count
; 		mulu	#$1400,d1		;d1 = Length to read (based on
; 		move.l	_resload(pc),a2		;	10-sector tracks)
; 		move.l	$1EC(a5),a0		;a0 = Start address
; 		jsr	resload_DiskLoad(a2)	;Load next track

; 		lea	_addrstore(pc),a0
 		cmp.l	#$51762,a3
		bne	.endload
		move.w	#$4eb9,$52a3a		;Patch 6th Empty DBF loop
		lea	_DBFDelay512(pc),a0
		move.l	a0,$52a3c
		move.w	#$4e71,$52a40
		jsr	resload_FlushCache(a2)

.endload
		; move.w	$1E8(a5),d2
		; move.w	$2FC(a5),d3
		; add.w	d2,d3
		; move.w	d3,$17E(a5)		;Last track + 1 back into game
		; move.w	#0,$2FC(a5)		;0'd by diskloader normally
		; subq	#1,d3
		; move.w	d3,$1E8(a5)		;Last track back into game
		movem.l	(sp)+,d0-d3/d7/a0-a3
		rts

; ===== CD32 Controls ==========================================================

; CD32 button combo to quit game
CD32_QUIT	EQU	(RJPF_PLAY|RJPF_FORWARD|RJPF_REVERSE)

; Read joypad using WHDL. 
_ReadJoyPort	movem.l	d0-d1/a0-a3,-(sp)
		move.l	_resload(pc),a2
		; port 0
		moveq	#0,d0
		lea	_JoyPort0Held(pc),a3
		bsr	.DoJoyPortRead
		; if CD32_QUIT combo held, quit game
		and.l	#CD32_QUIT,d0
		cmp.l	#CD32_QUIT,d0
		beq	_exit
		; port 1
		moveq	#1,d0
		lea	_JoyPort1Held(pc),a3
		bsr	.DoJoyPortRead
		; if CD32_QUIT combo held, quit game
		and.l	#CD32_QUIT,d0
		cmp.l	#CD32_QUIT,d0
		beq	_exit
		movem.l	(sp)+,d0-d1/a0-a3
		rts
; Reads single joy port
; d0 = port (0-3)
; a2 = resload base
; a3 = JoyPortxHeld+Press values
; => d0 = current buttons held 
; => d1 = current buttons pressed
.DoJoyPortRead	jsr	resload_ReadJoyPort(a2)	; d0 = current buttons held
		move.l	(a3),d1			; d1 = last buttons held
		; store currentHeld
		move.l	d0,(a3)
		; currentHeld ^ lastHeld => d1 = pressed+released buttons
		eor.l	d0,d1
		; current & pressed+released => d1 = new pressed only
		and.l	d0,d1
		; newPressed |= oldPressed, to retrieve old value
		or.l	(4,a3),d1
		; new+old Pressed &= currentHeld => remove released buttons, d1 = currentPressed 
		and.l	d0,d1
		; store currentPressed
		move.l	d1,(4,a3)
		rts

; xHeld is refreshed each frame with result of ReadJoyPort
; Starts at -1 so buttons already held on first read are not treated as pressed.
; (e.g. prevents phantom buttons with mouse.)
; xPress is only newly-pressed buttons, until either released by player or cleared manually
_JoyPort0Held	dc.l	-1
_JoyPort0Press	dc.l	0
_JoyPort1Held	dc.l	-1
_JoyPort1Press	dc.l	0

;======================================================================
_tags		dc.l	WHDLTAG_CUSTOM1_GET
		dc.b	0,0,0
_Custom1	dc.b	0
		dc.l	0			;TAG_DONE
_CheatsUsed	dc.w	0
_SeenTitle	dc.w	0
_Highs		dc.b	"DogsOfWar.highs",0
		even
;======================================================================

		include	"work:includes/whdload/keyboard.s"

;======================================================================
_resload	dc.l	0		;address of resident loader
;======================================================================

		even
_exit		pea	TDREASON_OK
;		bra	_end
;_debug		pea	TDREASON_DEBUG
_end		move.l	(_resload),-(a7)
		add.l	#resload_Abort,(a7)
		rts

		END