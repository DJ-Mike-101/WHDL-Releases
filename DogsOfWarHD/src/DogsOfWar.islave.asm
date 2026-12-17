
	; Dogs of War imager
	; Coded by DJ Mike
	; Uses modified generic MFM-reader by Mr. Larmer

	; Version 2.2

	; BUDGET VERSION
	; Track layout: Standard 11 sector (DOS-track)
	; Sectors 1-10: Data
	; Sector 11: Unused
	; CRC16 check: Track 78 has value of $26C5

	; ORIGINAL VERSION
	; Track layout: 10 sector, sync $4489
	; Header word: $5554
	; Data word: $5545
	; Sectors 1-10: Data
	; CRC16 check: Track 78 has value of $2F2D

	; Track 78 is standard DOS format on both versions
	; containing executable "D.O.W." but executable differs
	; in a minor way between versions = different checksum

	; Loader only loads from one side during a call
	; Both sides of the disk have data

	; track format description:

	; sync ($4489)

		incdir	Work:Includes/
		include	RawDIC.i

		SLAVE_HEADER
		dc.b	1	; Slave version
		dc.b	0	; Slave flags
		dc.l	DSK_ORIG ; Pointer to the first disk structure
		dc.l	Text	; Pointer to the text displayed in the imager window

		dc.b	"$VER:"
Text:		dc.b	"Dogs of War imager v2.0",10
		dc.b	"by DJ Mike (17.12.2026)",0
		cnop	0,4

DSK_ORIG:	dc.l	0		; Pointer to next disk structure
		dc.w	1		; Disk structure version
		dc.w	DFLG_DOUBLEINC	; Disk flags
		dc.l	TL_ORIG		; List of tracks which contain data
		dc.l	0		; UNUSED, ALWAYS SET TO 0!
		dc.l	FL_NULL		; List of files to be saved
		dc.l	CRC_ORIG	; Table of certain tracks with CRC values
		dc.l	DSK_BUD		; Alternative disk structure, if CRC failed
		dc.l	Init		; Called before a disk is read
		dc.l	_SaveFiles	; Called after a disk has been read

TL_ORIG:	TLENTRY	79,79,$1600,$4489,DMFM_STD	; Needed for CRC
		TLENTRY	0,0,$1400,$4489,DMFM_NULL
		TLENTRY	2,58,$1400,$4489,_DogsMFM	; side 0 tracks 1-29; $1d * $1400 = $24400 (29 * 5120) - img offset $0-$24400
		TLENTRY 60,76,$1400,$4489,DMFM_NULL	; side 0 tracks 30-38; 9 * $1400 = $b400 (9 * 5120) - img offset $24400-$2f800; unformatted on some versions!
		TLENTRY 78,82,$1400,$4489,DMFM_NULL
		TLENTRY	84,108,$1400,$4489,_DogsMFM	; side 0 tracks 42-54; $d * $1400 = $10400 (13 * 5120) - img offset $2f800-$3fc00
		TLENTRY 110,122,$1400,$4489,DMFM_NULL	; side 0 tracks 55-61; 7 * $1400 = $8c00 (7 * 5120) - img offset $3fc00-$48800; unformatted on some versions!
		TLENTRY	124,158,$1400,$4489,_DogsMFM	; side 0 tracks 62-79; $12 * $1400 = $16800 (18 * 5120) - img offset $48800-$5f000
		TLENTRY	1,1,$1400,$4489,DMFM_NULL
		TLENTRY 3,77,$1400,$4489,_DogsMFM	; side 1 tracks 1-38; $26 * $1400 = $2f800 (38 * 5120) - img offset $5f000-$8e800
		TLENTRY 79,83,$1400,$4489,DMFM_NULL
		TLENTRY 85,133,$1400,$4489,_DogsMFM	; side 1 tracks 42-66; $19 * $1400 = $1f400 (25 * 5120) - img offset $8e800-$adc00
		;TLENTRY 135,159,$1400,$4489,DMFM_NULL 	; side 1 tracks 67-79; $d * $1400 = $10400 (13 * 5120) - img offset $adc00; unformatted on some versions!
		TLEND

CRC_ORIG:	CRCENTRY 79,$2F2D	;Check for original since less common
		CRCEND

;CRC_BUDGET	CRCENTRY 79,$26c5

DSK_BUD:	dc.l	0
		dc.w	1
		dc.w	DFLG_DOUBLEINC
		dc.l	TL_BUD
		dc.l	0
		dc.l	FL_NULL
		dc.l	0
		dc.l	0
		dc.l	Init
		dc.l	_SaveFiles

; Some versions use standard DOS tracks instead of Atari ST format - but same data layout
TL_BUD:		TLENTRY	79,79,$1600,$4489,DMFM_STD	; Needed for CRC
		TLENTRY	0,0,$1400,$4489,DMFM_NULL
		TLENTRY	2,58,$1400,$4489,DMFM_STD
		TLENTRY 60,76,$1400,$4489,DMFM_NULL
		TLENTRY 78,82,$1400,$4489,DMFM_NULL
		TLENTRY	84,108,$1400,$4489,DMFM_STD
		TLENTRY 110,122,$1400,$4489,DMFM_NULL
		TLENTRY	124,158,$1400,$4489,DMFM_STD
		TLENTRY	1,1,$1400,$4489,DMFM_NULL
		TLENTRY 3,77,$1400,$4489,DMFM_STD
		TLENTRY 79,83,$1400,$4489,DMFM_NULL
		TLENTRY 85,133,$1400,$4489,DMFM_STD
		;TLENTRY 135,159,$1400,$4489,DMFM_NULL ; unformatted on some versions!
		TLEND

; 0.w = side, 2.w = start track, 4.w = num tracks (single side)
_Filetable
	; SIDE 0
		dc.w	0,$1,$c				; game exe
		dc.w	0,$d,$11
		dc.w	0,$2a,$d
		dc.w	0,$42,13			; music?
	; SIDE 1
		dc.w	1,$1,$f
		dc.w	1,$3e,$5
		; from table @ $10be0
		dc.w	1,$10,$6
		dc.w	1,$16,$6
		dc.w	1,$1c,5
		; from table @ $10cac
		dc.w	1,$21,2
		dc.w	1,$23,2
		dc.w	1,$25,2
		dc.w	1,$2a,1
		dc.w	1,$2b,2
		dc.w	1,$2d,2
		dc.w	1,$2f,2
		dc.w	1,$31,2
		dc.w	1,$33,2
		dc.w	1,$35,2
		dc.w	1,$37,2
		dc.w	1,$39,2
		; from table @ $10c46
		dc.w	1,$3b,1
		dc.w	1,$3c,1
		dc.w	1,$3d,1
		dc.w	-1

; a1 = disk image data
; a5 = rawdic base
; d0 = disk number
; => d0.l = errorcode
_SaveFiles	lea	_SaveFilename(pc),a0
		lea	_Filetable(pc),a3
.nextFile	move.w	(a3)+,d0		; d0 = side
		bmi	.done
		move.w	d0,d1			; d1 = side
		lsl.w	#8,d0			; put side in upper nibble for filename
		move.w	(a3)+,d2		; d2 = start track
		move.b	d2,d0			; d0 = (side << 8) + start track
		bsr	_BytesToAscii
		; calculate offset - ignore CRC track at start
		move.l	#$1600,d0
		tst.w	d1			; side
		beq	.doneSide
		add.l	#80*$1400,d0		; side 1
.doneSide
		mulu.w	#$1400,d2		; start track
		add.l	d2,d0
		move.w	(a3)+,d1		; d1 = track length
		mulu.w	#$1400,d1		; d1 = byte length
		jsr	rawdic_SaveDiskFile(a5)
		bra	.nextFile
.done		moveq	#IERR_OK,d0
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

_SaveFilename	dc.b	"disk1_0000",0
		even

_DogsMFM	lea	SectorFlags(pc),a2
		moveq	#9,d1
.l0		sf	(a2)+		; clear sector flags
		dbra	d1,.l0

		moveq	#9,d1
		bra.b	.s0		; don't search first sync
.l1		jsr	rawdic_NextSync(a5)
.s0		cmp.w	#$5554,(a0)
		bne.b	.l1

		bsr.b	DMFM_NR_header
		bne.b	.error

		jsr	rawdic_NextSync(a5)	; search data block
		cmp.w	#$5545,(a0)
		bne.b	.s0

		move.b	d2,d0

		bsr	DMFM_NR_data
		bne.b	.error
		dbra	d1,.l1

		lea	SectorFlags(pc),a2
		moveq	#9,d1
.l2		tst.b	(a2)+		; if one sector is missing, one of
		dbeq	d1,.l2		; these flags will be FALSE
		beq.b	.nosect

		moveq	#IERR_OK,d0
.error		rts
.nosect		moveq	#IERR_NOSECTOR,d0
		rts

DMFM_NR_header:

		; => D2.b=sector number

		movem.l	d1/a0,-(sp)

		bsr.b	InitCRC16
		moveq	#9,d6
		bsr.b	StreamCalcCRC16
		or.b	d2,d3		; header checksum ok?
		bne.b	.error

		subq.l	#4*2,a0		; 4 bytes back
		bsr.b	NextByte	; get sector number
		subq.b	#1,d0
		move.b	d0,d2

		movem.l	(sp)+,d1/a0
		moveq	#IERR_OK,d0
		rts
.error		movem.l	(sp)+,d1/a0
		moveq	#IERR_CHECKSUM,d0
		rts

DMFM_NR_data:

		; D0.b=sector number

		movem.l	d1/a0-a1,-(sp)

		cmp.b	#9,d0
		bhi.b	.error
		move.w	#$01ff,d5
.s0
		lea	SectorFlags(pc),a2
		and.w	#$00ff,d2
		st	(a2,d2.w)

		lsl.w	#8,d0
		lsl.w	#1,d0
		add.w	d0,a1

		bsr.b	InitCRC16
		moveq	#3,d6
		bsr.b	StreamCalcCRC16

.l1		bsr.b	NextByte	; calculate header checksum
		bsr.b	CalcCRC16
		move.b	d0,(a1)+
		dbra	d5,.l1

		moveq	#1,d6
		bsr.b	StreamCalcCRC16

		or.b	d2,d3
		bne.b	.error

		movem.l	(sp)+,d1/a0-a1
		moveq	#IERR_OK,d0
		rts
.error		movem.l	(sp)+,d1/a0-a1
		moveq	#IERR_CHECKSUM,d0
		rts

InitCRC16:	lea	CRC_table,a2	; initialise registers for CalcCRC16
		moveq	#0,d0
		moveq	#0,d1
		moveq	#-1,d2
		moveq	#-1,d3
		subq.l	#3*2,a0		; 3 syncwords needed for CRC calculation
		rts

StreamCalcCRC16:
.l0		bsr.b	NextByte
		bsr.b	CalcCRC16
		dbra	d6,.l0
		rts

NextByte:	move.w	(a0)+,d0
		BITSKIP_B d0
		rts
CalcCRC16:
		move.b	d0,d1
		eor.b	d2,d1
		lea	(a2,d1.w),a3
		move.b	(a3),d2
		eor.b	d3,d2
		move.b	$0100(a3),d3
		rts

Init:		; initialisation of the CRC table.

		lea	CRC_table,a0
		moveq	#0,d1
.l1		moveq	#0,d2
		move.b	d1,d2
		lsl.w	#8,d2
		moveq	#7,d0
.l0		add.w	d2,d2
		bcc.b	.s0
		eor.w	#$1021,d2	; $1021 = standard CRC16 value
.s0		dbra	d0,.l0
		move.b	d2,$0100(a0)
		lsr.w	#8,d2
		move.b	d2,(a0)+
		addq.b	#1,d1
		bne.b	.l1

		moveq	#IERR_OK,d0
		rts

SectorFlags:	ds.b	10

	section	"BSS",bss

CRC_table:	ds.b	$200



