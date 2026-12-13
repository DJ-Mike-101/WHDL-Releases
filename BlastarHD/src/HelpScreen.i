; Show help screen to display in-game keys
; Does not use an own copperlist.
; StingRay, 13.02.2021
; Done for the Burning Rubber WHDLoad patch but can be used for
; other purposes too of course.

; a0.l: pointer to text
; a1.l: pointer to free memory (must be in chip) for screen data

; Bug fix 24.11.2026 by DJ Mike:
; - Raster wait between enabling and disabling bitplanes didn't work well
;   in emulators/fast setups

ShowHelpScreen
		movem.l	d0-a6,-(a7)

		lea	$dff000,a6

		movem.l	a0/a1,-(a7)

		bsr.w	HS_SaveCurrentState
		bsr.w	HS_KillSys

		movem.l	(a7)+,a0/a1

; parse text to determine screen height
		bsr	HS_GetScreenHeight
		move.w	d0,d1

		bsr	HS_WriteText	
		add.w	#$2c,d1

		; set display values for a normal hires screen
		move.w	#$2c81,$8e(a6)			; DIWSTRT
		move.w	#$2cc1,$90(a6)			; DIWSTOP
		move.w	#$3c,$92(a6)			; DDFSTRT
		move.w	#$d4,$94(a6)			; DDFSTOP
		move.w	#$9200,$100(a6)			; BPLCON0
		move.w	#$00,$102(a6)			; BPLCON1
		move.w	#$00,$104(a6)			; BPLCON2
		move.w	#$00,$108(a6)			; BPL1MOD
		move.w	#$000,$180(a6)			; COLOR00
		move.w	#$fff,$182(a6)			; COLOR01

.LOOP		bsr.w	HS_WaitVBL			; wait for line 0

		move.l	a1,$e0(a6)			; set plane pointers

; enable bitplane DMA only
		move.w	#1<<15|1<<9|1<<8,$96(a6)

.wait		move.l	$dff004,d0
		lsr.l	#8,d0
		and.w	#$1ff,d0
		cmp.w	d1,d0
		ble.b	.wait

; disable bitplane DMA
		move.w	#0<<15|1<<9|1<<8,$96(a6)

		lea	$bfe001,a0
		btst	#7,(a0)
		beq.b	.exit
		btst	#6,(a0)
		bne.b	.LOOP


.exit

.release_fire
		btst	#7,(a0)
		beq.b	.release_fire
.release_mouse
		btst	#6,(a0)
		beq.b	.release_mouse
		

		bsr.b	HS_RestoreSys

		movem.l	(a7)+,d0-a6
		rts


HS_SaveCurrentState
		lea	HS_CurrentRegs(pc),a0
		move.w	$02(a6),(a0)+			; DMA
		move.w	$1c(a6),(a0)+			; INTENA
		rts


HS_KillSys
		bsr.b	HS_WaitVBL
		move.w	#$7fff,d0
		move.w	d0,$9c(a6)			; acknowledge all interrupts
		move.w	d0,$9a(a6)
;lsr.w	#4,d0			; d0.w: $7ff
		move.w	d0,$96(a6)
		rts

HS_RestoreSys
		bsr.b	HS_WaitVBL
		bsr.b	HS_KillSys

		lea	HS_CurrentRegs(pc),a0
		move.w	#1<<15,d0
		move.w	(a0)+,d1			; restore DMA settings
		or.w	d0,d1
		move.w	d1,$96(a6)
		move.w	(a0),d1				; restore INTENA settings
		or.w	#1<<15|1<<14,d1
		move.w	d1,$9a(a6)
		rts


HS_WaitVBL
.wait1		btst	#0,$dff004+1
		beq.b	.wait1
.wait2		btst	#0,$dff004+1
		bne.b	.wait2
		rts



HS_CurrentRegs
		dc.w	0				; DMA
		dc.w	0				; INTENA



; a0.l: text
; ----
; d0.w: screen height

HS_GetScreenHeight
		move.l	a0,-(a7)
		moveq	#0,d0				; y position
.check_chars
		move.b	(a0)+,d1
		beq.b	.end
		cmp.b	#10,d1
		bne.b	.check_chars

		addq.w	#8,d0
		bra.b	.check_chars
.end		move.l	(a7)+,a0
		rts


; a0.l: text
; a1.l: screen

HS_WriteText
		move.l	a1,a3
.newline
		moveq	#0,d0				; x position (bytes)

.write		moveq	#0,d2
		move.b	(a0)+,d2
		beq.b	.done

		cmp.b	#10,d2
		bne.b	.noLF
		add.w	#640/8*8,a3
		bra.b	.newline

.noLF

		sub.b	#" ",d2
		lsl.w	#3,d2
		lea	.Font(pc,d2.w),a2

		move.l	a3,-(a7)
		add.w	d0,a3
		moveq	#8-1,d7
.copy_char
		move.b	(a2)+,(a3)
		add.w	#640/8,a3
		dbf	d7,.copy_char

		move.l	(a7)+,a3

		addq.w	#8/8,d0
		bra.b	.write

.done		rts


.Font		dc.w	$0000,$0000,$0000,$0000,$1818,$1818,$1800,$1800
		dc.w	$6c6c,$6c00,$0000,$0000,$006c,$fe6c,$6cfe,$6c00
		dc.w	$183c,$6630,$0c66,$3c18,$00c6,$cc18,$3066,$c600
		dc.w	$0038,$6c38,$6e6c,$3a00,$3030,$3000,$0000,$0000
		dc.w	$1c30,$3030,$3030,$1c00,$380c,$0c0c,$0c0c,$3800
		dc.w	$007c,$fefe,$fe7c,$0000,$0000,$1818,$7e18,$1800
		dc.w	$0000,$0000,$0018,$3060,$0000,$0000,$7e00,$0000
		dc.w	$0000,$0000,$0018,$1800,$0006,$0c18,$3060,$c000
		dc.w	$7cc6,$c6e6,$f6f6,$7c00,$0c0c,$0c1c,$3c3c,$3c00
		dc.w	$7c06,$067c,$e0e0,$fe00,$7c06,$061c,$0e0e,$fc00
		dc.w	$c6c6,$c67e,$0e0e,$0e00,$fec0,$fc0e,$0e0e,$fc00
		dc.w	$7cc0,$fcce,$cece,$7c00,$fe06,$0c18,$3838,$3800
		dc.w	$7cc6,$c67c,$e6e6,$7c00,$7cc6,$c67e,$0e0e,$7c00
		dc.w	$0000,$3030,$0030,$3000,$0000,$1818,$0018,$3060
		dc.w	$0c18,$3070,$381c,$0e00,$0000,$fe00,$fe00,$0000
		dc.w	$3018,$0c0e,$1c38,$7000,$7cc6,$061c,$3800,$3800
		dc.w	$c0c0,$c0c0,$c0c0,$c0ff,$7cc6,$c6fe,$e6e6,$e600
		dc.w	$fcc6,$c6fc,$e6e6,$fc00,$7ec0,$c0e0,$f0f0,$7e00
		dc.w	$fcc6,$c6e6,$f6f6,$fc00,$7ec0,$c0fc,$e0e0,$7e00
		dc.w	$7ec0,$c0f8,$e0f0,$f000,$7ec0,$c0ee,$f6f6,$7e00
		dc.w	$c6c6,$c6fe,$e6e6,$e600,$1818,$1838,$7878,$7800
		dc.w	$7e06,$060e,$1e1e,$fc00,$c6cc,$d8f8,$dcde,$de00
		dc.w	$c0c0,$c0e0,$f0f0,$fe00,$eefe,$d6c6,$e6f6,$f600
		dc.w	$fcc6,$c6e6,$f6f6,$f600,$7cc6,$c6e6,$f6f6,$7c00
		dc.w	$fcc6,$c6fc,$e0e0,$e000,$7cc6,$c6ce,$dede,$7f00
		dc.w	$fcc6,$c6fc,$cece,$ce00,$7cc0,$c07c,$0e0e,$fc00
		dc.w	$fe18,$1838,$7878,$7800,$c6c6,$c6e6,$f6f6,$7c00
		dc.w	$cece,$cecc,$d8f0,$e000,$e6e6,$e6f6,$feee,$c600
		dc.w	$c66c,$386c,$eeee,$ee00,$c6c6,$c67e,$0e0e,$fc00
		dc.w	$fe0c,$1830,$70f0,$fe00,$3c30,$3030,$3030,$3c00
		dc.w	$00c0,$6030,$180c,$0600,$3c0c,$0c0c,$0c0c,$3c00
		dc.w	$0303,$0303,$0303,$03ff,$0000,$0000,$0000,$00ff
		dc.w	$3018,$0c00,$0000,$0000,$007c,$c6c6,$fee6,$e600
		dc.w	$00fc,$c6fc,$e6e6,$fc00,$007c,$c0e0,$f0f0,$7e00
		dc.w	$00fc,$c6e6,$f6f6,$fc00,$007e,$c0fc,$e0e0,$7e00
		dc.w	$007e,$c0f8,$e0f0,$f000,$007e,$c0ee,$f6f6,$7e00
		dc.w	$00c6,$c6fe,$e6e6,$e600,$0018,$1818,$3878,$7800
		dc.w	$007e,$0606,$0e1e,$fc00,$00c6,$ccf8,$dcde,$de00
		dc.w	$00c0,$c0c0,$e0f0,$fe00,$00ee,$fed6,$e6f6,$f600
		dc.w	$00fc,$c6e6,$f6f6,$f600,$007c,$c6c6,$e6f6,$7c00
		dc.w	$00fc,$c6c6,$fce0,$e000,$007c,$c6c6,$cede,$7f00
		dc.w	$00fc,$c6c6,$fcce,$ce00,$007c,$c07c,$0e0e,$fc00
		dc.w	$00fe,$1818,$3878,$7800,$00c6,$c6c6,$e6f6,$7c00
		dc.w	$00ce,$cecc,$d8f0,$e000,$00e6,$e6f6,$feee,$c600
		dc.w	$00c6,$6c38,$6cee,$ee00,$00c6,$c67e,$0e0e,$fc00
		dc.w	$00fe,$0c18,$3878,$fe00,$1e30,$3070,$3030,$1e00
		dc.w	$0303,$0303,$0303,$0303,$780c,$0c0e,$0c0c,$7800
		dc.w	$c0c0,$c0c0,$c0c0,$c0c0,$ffff,$ffff,$ffff,$ffff

