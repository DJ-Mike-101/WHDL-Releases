;*---------------------------------------------------------------------------
; Program:	UnidentifiedFlyingSprites.asm
; Contents:	Slave for "Unidentified Flying Sprites" (c) 2026 no9
; Author:	DJ Mike
; Version:	1.0
; Requires:	WHDLoad 19+, 512k chip ram, 512k other ram
; Copyright:	Public Domain
; Language:	68000 Assembler
; Translator:	vasm
;---------------------------------------------------------------------------*

		INCDIR	"Include:"
		INCLUDE	whdload.i
		INCLUDE	whdmacros.i

MAINADDR	equ	$1000

;kick13 stuff

CHIPMEMSIZE	= $80000
FASTMEMSIZE	= $80000
NUMDRIVES	= 1
WPDRIVES	= %1111

BLACKSCREEN
;CBKEYBOARD
;DEBUG
;DISKSONBOOT
DOSASSIGN
HDINIT
;HRTMON
IOCACHE = 1024
MEMFREE = $100
;NEEDFPU
;SETPATCH

BOOTDOS

slv_Version	= 19
slv_Flags	= WHDLF_NoError|WHDLF_Examine|WHDLF_ClearMem
slv_keyexit	= $59	; F10

		include	"Include:whdload/kick31.s"

slv_name	dc.b	"Unidentified Flying Sprites",0
slv_copy	dc.b	"2026 no9",0
slv_info	dc.b	"Installed by DJ Mike",10
	IFD	SLVDEBUG
		dc.b	"!!! WARNING !!! DEBUG BUILD !!! "
	ENDIF
		dc.b	"Version 1.0 "
		dc.b	"("
		INCBIN	"T:date"
		dc.b	")"
		dc.b	0
		even
slv_CurrentDir	dc.b	"data",0
		even
slv_config
		dc.b	"C1:X:Disable Music:0;"
		dc.b	0
		even

		BITDEF	C1,NO_MUSIC,0

_args_no_music	dc.b	"-m"
_args		dc.b	10
_args_end	dc.b	0

;------------------------------------------------------------------------------

_Start		bra	_boot

_bootdos	move.l	_resload(pc),a2

		lea     (_CustomTags,pc),a0
                jsr     (resload_Control,a2)

		; Load game exe
		lea	_dosname(pc),a1		;Open Dos.Library
		move.l	(4),a6
		jsr	_LVOOldOpenLibrary(a6)
		move.l	d0,a6			;A6 = DosBase
		lea	_MainExe(pc),a0		; a0 = filename
		move.l	a0,d1
		moveq	#0,d2
		jsr	_LVONewLoadSeg(a6)
		beq	.end
		move.l	d0,d7			;D7 = Segment

		; Convert segment to address
		move.l	d7,d0
		add.l	d0,d0
		add.l	d0,d0
		addq.l	#4,d0
		move.l	d0,a3

	IFD	SLVDEBUG
		move.l	a3,$110
	ENDC

		moveq	#_args_end-_args,d0
		lea	_args(pc),a0
		move.l	a3,a1
		
		movem.l	d1/d7/a2/a3/a6,-(sp)
		; call decruncher, but give it our code to return to instead of exe
		pea	_PostDecrunch
		movem.l	d0/a0,-(sp)
		move.l	a1,a4
		jmp	(8,a1)

.end		moveq	#0,d0
		rts

_PostDecrunch	movem.l	(sp)+,d1/d7/a2/a3/a6		; d7 = segment, a3 = start addr

		lea	_PL_Main(pc),a0			;Patch main executable
		move.l	d7,a1
		jsr	resload_PatchSeg(a2)

		move.b	_Settings(pc),d0
		beq	.music
.noMusic	moveq	#_args_end-_args_no_music,d0
		lea	_args_no_music(pc),a0
		bra	.doneMusic
.music		moveq	#_args_end-_args,d0
		lea	_args(pc),a0
.doneMusic
		move.l	a3,a1

		jmp	(a3)

_PL_Main	PL_START
		PL_L	$3d4,$70004e71			; movec VBR,d0 -> moveq	#0,d0; nop
		PL_L	$4a0c,$70004e71			; movec VBR,d0 -> moveq	#0,d0; nop
		PL_END

;-----
; General data and exit routines
_exit		pea	TDREASON_OK
		bra	_end
_WrongVer	pea	TDREASON_WRONGVER
		bra	_end
_debug		pea	TDREASON_DEBUG
_end		move.l	(_resload,pc),-(a7)
		add.l	#resload_Abort,(a7)
		rts

; _resload	dc.l	0			;address of resident loader
_CustomTags	dc.l	WHDLTAG_CUSTOM1_GET
		dc.b	0,0,0
_Settings	dc.b	0
 		dc.l	0			;TAG_DONE
_data		dc.b	"data",0
_MainExe	dc.b	"ufs.exe",0

;		include	"whdload/keyboard.s"