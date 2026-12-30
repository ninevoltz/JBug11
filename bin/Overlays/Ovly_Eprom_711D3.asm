; JBug11 overlay file for programming EPROM on 711D3 chips
; The s19 file produced from this is used to
; overwrite the special talker (Talk_711D3.BOO) in page-zero
; memory when programming EPROM. When the
; operation is finished, the standard talker is reinstated.

; This utility is arranged to skip the programming of bytes which
; already have the desired value

; Command accepted by this talker for programming EPROM is:
; EPROM byte burn:	$20	(1's complement: $DF)

; Equates

NullSrv		equ	$008B
InSci		equ	$008C
OutSci		equ	$0099
Ovly		equ	$00A4

SCDR		equ	$002F
PPROG		equ	$003B

; Overlay begins here

		org	Ovly
		cmpa	#$DF		; is it (not) EPROM burn command?
		bne	NullSrv

		tba			; transfer byte count to A

; Get next byte to programme from the host PC

TWriteE:		
		bsr	InSci		; byte returns in B
		cmpb	0,X		; if already programmed..
		beq	DoneIt		;  .. don't do it again

; Begin programming immediately

		bset	PPROG,$20	; set LAT
		stab	0,X		; latch the byte
		bset	PPROG,$01	; set EPGM bit (turn on prog volts)

		ldy	#1143		; delay 4 ms = 1143 x (4+3) x 0.5µs
DlyLoop:	dey			; [4]
		bne	DlyLoop		; [3]

		clr	PPROG		; stop programming

		bra	DoneIt
		ds.b	3		; skip over SCI interrupt pseudo vector

DoneIt:
		ldab	$0,X		; read byte for verification
		stab	SCDR		; echo it back to the host PC

		inx			; increment memory location
		deca			; decrement byte count
		bne	TWriteE		; loop back for next if not done

		rti
		end

; Interaction with the outside world:

;	Program (burn) EPROM bytes

;	1.	Host sends $20
;	2.	MCU replies with $DF (one's complement of $20)
;	3.	Host sends byte count ($00 to $FF)
;	4.	Host sends high byte of address
;	5.	Host sends low byte of address

;	6.	Host sends first byte for EPROM
;	7.	MCU acknowledges by echoing same byte

;	8.	Repeat 6 & 7 until all bytes sent
