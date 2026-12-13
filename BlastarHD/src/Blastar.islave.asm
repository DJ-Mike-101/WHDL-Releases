***********************************
** History			***
***********************************

; 10-Dec-2026 by DJ Mike
; - Updated imager to export real files instead of disk images

; 01-May-2021	- work started
;		- and finished a short while later, needed because disk 1
;		  has several tracks which need to be skipped and this is
;		  not easily possible with DIC


		include	RawDIC.i


		SLAVE_HEADER
		dc.b	1				; Slave version
		dc.b	0				; Slave flags
		dc.l	.disk1				; Pointer to the first disk structure
		dc.l	.text				; Pointer to the text displayed in the imager window


		dc.b	"$VER: "
.text		dc.b	"Blastar imager V1.1",10
		dc.b	"by StingRay & DJ Mike "
		dc.b	"(10.12.2026)",0
		cnop	0,4



.disk1		dc.l	.disk2				; Pointer to next disk structure
		dc.w	1				; Disk structure version
		dc.w	0				; Disk flags
		dc.l	.tracks1			; List of tracks which contain data
		dc.l	0				; UNUSED, ALWAYS SET TO 0!
		dc.l	FL_NULL				; List of files to be saved
		dc.l	0				; Table of certain tracks with CRC values
		dc.l	0				; Alternative disk structure, if CRC failed
		dc.l	0				; Called before a disk is read
		dc.l	_SaveFiles_D1			; Called after a disk has been read

.disk2		dc.l	.disk3				; Pointer to next disk structure
		dc.w	1				; Disk structure version
		dc.w	0				; Disk flags
		dc.l	.tracks2			; List of tracks which contain data
		dc.l	0				; UNUSED, ALWAYS SET TO 0!
		dc.l	FL_NULL				; List of files to be saved
		dc.l	0				; Table of certain tracks with CRC values
		dc.l	0				; Alternative disk structure, if CRC failed
		dc.l	0				; Called before a disk is read
		dc.l	_SaveFiles_D2			; Called after a disk has been read

.disk3		dc.l	0				; Pointer to next disk structure
		dc.w	1				; Disk structure version
		dc.w	0				; Disk flags
		dc.l	.tracks3			; List of tracks which contain data
		dc.l	0				; UNUSED, ALWAYS SET TO 0!
		dc.l	FL_NULL				; List of files to be saved
		dc.l	0				; Table of certain tracks with CRC values
		dc.l	0				; Alternative disk structure, if CRC failed
		dc.l	0				; Called before a disk is read
		dc.l	_SaveFiles_D3			; Called after a disk has been read

.tracks1
		TLENTRY	000,000,$1600,SYNC_STD,DMFM_STD
		TLENTRY	001,001,$1600,SYNC_STD,DMFM_NULL
		TLENTRY 002,128,$1600,SYNC_STD,DMFM_STD
		;TLENTRY 002,133,$1600,SYNC_STD,DMFM_STD
		;TLENTRY 134,134,$1600,SYNC_STD,DMFM_NULL
		;TLENTRY 135,159,$1600,SYNC_STD,DMFM_STD
		TLEND

.tracks2
		TLENTRY	000,000,$1600,SYNC_STD,DMFM_STD
		TLENTRY	001,001,$1600,SYNC_STD,DMFM_NULL
		TLENTRY 002,153,$1600,SYNC_STD,DMFM_STD
		;TLENTRY 002,159,$1600,SYNC_STD,DMFM_STD
		TLEND

.tracks3
		TLENTRY	000,000,$1600,SYNC_STD,DMFM_STD
		TLENTRY	001,001,$1600,SYNC_STD,DMFM_NULL
		TLENTRY 002,132,$1600,SYNC_STD,DMFM_STD
		;TLENTRY 002,159,$1600,SYNC_STD,DMFM_STD
		TLEND

; Filetables assembled initially by doing sweep for RNC headers on disks.
; A few entries then had to be fixed as they fetch multiple RNC packs in one load.
; Entries that aren't required are preserved, but commented out.
; Disk 1 really has a lot of unused data!
; Verified by checking against all disk loads in code, and playtesting.
_Filetable_D1
		dc.l	$16,$4e00		; bootstrap
		dc.l	$3d,$32000		; game (multiple RNC packs)
		dc.l	$1cd,$10340		; title music
		dc.l	$24f,$4713		; title
		dc.l	$273,$49a7		; title
		dc.l	$298,$5c08		; title
		; dc.l	$2c7,$3b5a
		; dc.l	$2e5,$1a48
		dc.l	$2f3,$12a8		; shop
		dc.l	$2fd,$3ad9		; shop
		dc.l	$31b,$1d9c		; shop
		dc.l	$32a,$9824		; shop
		dc.l	$377,$1316b		; intro 1
		;dc.l	$410,$23c9
		dc.l	$410,$27600		; intro 2 (multiple RNC packs)
		dc.l	$54b,$12c7		; title
		dc.l	$555,$52c		; title
		dc.l	$558,$23a		; title
		dc.l	$55a,$58e		; biogenic level
		dc.l	$55d,$4834		; biogenic level
		; dc.l	$587,$1537
		; dc.l	$592,$1437
		; dc.l	$59d,$cca
		; dc.l	$5a4,$c1a
		; dc.l	$5ab,$bd4
		; dc.l	$5b1,$6c1
		; dc.l	$5b5,$461
		; dc.l	$5b8,$ecf
		; dc.l	$5c0,$18ee
		; dc.l	$5d3,$1877
		; dc.l	$5e0,$1233
		; dc.l	$5ea,$175e
		; dc.l	$5f6,$147e
		; dc.l	$601,$1256
		; dc.l	$60b,$667
		; dc.l	$60f,$1308
		; dc.l	$619,$172f
		; dc.l	$625,$e15
		; dc.l	$62d,$1236
		; dc.l	$637,$1022
		; dc.l	$649,$1b01
		; dc.l	$657,$1bcd
		; dc.l	$671,$1193
		; dc.l	$67a,$5dd
		; dc.l	$67d,$777
		; dc.l	$681,$48d
		; dc.l	$684,$7c8
		; dc.l	$688,$746
		; dc.l	$68c,$aa0
		; dc.l	$692,$e21
		; dc.l	$69a,$1017
		; dc.l	$6a3,$1694
		; dc.l	$6af,$1537
		; dc.l	$6ba,$1437
		; dc.l	$6c5,$cca
		; dc.l	$6cc,$c1a
		; dc.l	$6d3,$bd4
		; dc.l	$6d9,$6c1
		; dc.l	$6dd,$461
		dc.l	-1

_Filetable_D2
		dc.l	$16,$c141
		dc.l	$77,$66d4
		dc.l	$ab,$9255
		dc.l	$f5,$c48e
		dc.l	$158,$9c6c
		dc.l	$1a7,$5d4f
		dc.l	$1d6,$70af
		dc.l	$20f,$6269
		dc.l	$241,$ecde
		dc.l	$2b8,$7372
		dc.l	$2f2,$a475
		dc.l	$345,$c0f0
		dc.l	$3a6,$a8e5
		dc.l	$3fb,$439c
		dc.l	$41d,$b1de
		dc.l	$476,$7acd
		dc.l	$4b4,$6c5d
		dc.l	$4eb,$5dd
		dc.l	$4ee,$777
		dc.l	$4f2,$48d
		dc.l	$4f5,$7c8
		dc.l	$4f9,$746
		; dc.l	$4fd,$aa0
		dc.l	$503,$e21
		dc.l	$50b,$1017
		dc.l	$514,$1694
		dc.l	$520,$1537
		dc.l	$52b,$1437
		dc.l	$536,$cca
		; dc.l	$53d,$c1a
		dc.l	$544,$bd4
		; dc.l	$54a,$6c1
		dc.l	$54e,$461
		; dc.l	$551,$ecf
		dc.l	$559,$18ee
		dc.l	$566,$1ed4
		dc.l	$576,$931
		dc.l	$57b,$979
		dc.l	$580,$a2a
		dc.l	$586,$135f
		dc.l	$590,$14e3
		dc.l	$59b,$625
		dc.l	$59f,$1c8a
		dc.l	$5ae,$ee2
		; dc.l	$5b6,$1877
		dc.l	$5c3,$1233			; weapon sample 5
		dc.l	$5cd,$175e			; weapon sample 4
		dc.l	$5d9,$147e			; weapon sample 3
		dc.l	$5e4,$1256			; weapon sample 7
		dc.l	$5ee,$667
		dc.l	$5f2,$1308			; weapon sample 2
		dc.l	$5fc,$172f			; weapon sample 6
		; dc.l	$608,$e15
		; dc.l	$610,$1236
		dc.l	$61a,$1022			; weapon sample 1
		; dc.l	$623,$12a5
		dc.l	$62d,$1de1
		dc.l	$63c,$1ab8
		dc.l	$64a,$2120
		dc.l	$65b,$1bf2			; broken file - replacement supplied
		dc.l	$668,$2a8c
		dc.l	$67e,$1f25
		dc.l	$68e,$1c20
		; dc.l	$6a7,$ee2
		; dc.l	$6af,$1877
		; dc.l	$6bc,$1233
		; dc.l	$6c6,$175e
		; dc.l	$6d2,$147e
		; dc.l	$6dd,$461
		dc.l	-1

_Filetable_D3
		dc.l	$16,$c728
		dc.l	$7a,$7a69
		dc.l	$b9,$14de
		dc.l	$c4,$94f4
		dc.l	$10f,$9f10
		dc.l	$15f,$8b42
		dc.l	$1a5,$8be0
		dc.l	$1eb,$55f0
		dc.l	$216,$5d99
		dc.l	$245,$36f3
		dc.l	$261,$573b
		dc.l	$28d,$a185
		dc.l	$2de,$bcd1
		dc.l	$33d,$73a6
		dc.l	$377,$67c8
		dc.l	$3ab,$8119
		dc.l	$3ec,$97ec
		dc.l	$438,$51ba
		dc.l	$461,$2a48f			; ending, $153 sectors
		; sector $5b4+ unneeded
		; dc.l	$68f,$8be0
		dc.l	-1

_SaveFiles_D1	lea	_Filetable_D1(pc),a3
		bra	_SaveFiles
_SaveFiles_D2	lea	_Filetable_D2(pc),a3
		bra	_SaveFiles
_SaveFiles_D3	lea	_Filetable_D3(pc),a3
		;bra	_SaveFiles
; a1 = disk image data
; a3 = filetable
; a5 = rawdic base
; d0 = disk number
; => d0.l = errorcode
_SaveFiles	lea	_SaveFilename(pc),a0
		move.b	#'0',(4,a0)
		add.b	d0,(4,a0)
.nextFile	move.l	(a3)+,d0		; d0 = sector
		bmi	.done
		bsr	_BytesToAscii
		mulu.w	#$200,d0		; d0 = byte offset
		move.l	(a3)+,d1		; d1 = length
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
