; 'D' SERIES TALKER for programming and verifying OTP EPROM on the
; 711D3 chip.

; This talker is loaded by the chip bootloader on reset.
; It contains only the routines to read and write MCU-controlled memory,
; and a little spare space for an overlay to be used for programming
; One-Time-Programmable EPROM

; This talker cannot be used for reading/writing the inherent registers,
; nor for running and tracing programs.

BootVect	EQU	$00C4

RegBase		EQU	$0000		; Base address for control registers
oBAUD		EQU	$2B		; Offset to the BAUD register
oSCCR1		EQU	$2C		; Offset to SCI control register 1
oSCCR2		EQU	$2D		; Offset to SCI control register 2
oSCSR		EQU	$2E		; Offset to SCI status register
oSCDR		EQU	$2F		; Offset to SCI data register
SCSR		EQU	RegBase + oSCSR	; SCI status register
SCDR		EQU	RegBase + oSCDR	; SCI data register

		ORG	$0040
talker_start:	LDS	#DStack		; Set stack pointer

		LDX	#RegBase
		CLR	oSCCR1,X	; Clear SCCR1, i.e. 1 start, 8 data,
					; 1 stop; and idle-line wake-up

; Load SCCR2 (pp 9-10 to 9-15)

; $2C means:
; TIE	Transmit interrupt enable		= 0
; TCIE	Transmit complete interrupt enable	= 0
; RIE	Receive interrupt enable		= 1
; ILIE	Idle line interrupt enable		= 0
; TE	Transmit enable				= 1
; RE	Receive enable				= 1
; RWU	Receiver wake-up			= 0
; SBK	Send break				= 0

		LDD	#$302C
		STAA	oBAUD,X		; 9600 baud. $2B is the BAUD register offset
		STAB	oSCCR2,X	; See note above

; Set up the Condition Code Register
		LDAA	#$40
		TAP

; For comments on the remainder of this file see the listing JBug_Talk.asm

talker_idle	JMP	talker_idle

SciSrv		EQU	*
		LDAA	SCSR
		ANDA	#$20
		BEQ	SciSrv
RxSrv		LDAA	SCDR
		COMA
		BSR	OutSci
		BSR	InSci
		XGDX
		BSR	InSci
		TBA
		BSR	InSci
		XGDX
		CMPA	#$FE
		BNE	RxSrv1
TReadMem	LDAA	$00,X
		BSR	OutSci
		TBA
		BSR	InSci
		TAB
		INX
		DECB
		BNE	TReadMem
		RTI

RxSrv1		CMPA	#$BE
		BNE	Ovly
		TBA
TWritMem	BSR	InSci
		STAB	$00,X

;* 'Wait' loop deleted from here (see JBug_Talk.asm) to save space

		LDAB	$00,X
		STAB	SCDR
		INX
		DECA
		BNE	TWritMem
NullSrv 	RTI

InSci		LDAB	SCSR
		BITB	#$0A		; If break detected, then
		bne	talker_start	;  restart talker
		ANDB	#$20
		BEQ	InSci
		LDAB	SCDR
		RTS

OutSci		XGDY
OutSci1 	LDAA	SCSR
		BPL	OutSci1
		XGDY
		STAA	SCDR
		RTS

Ovly:		bra	NullSrv

; Interrupt pseudo-vectors.  Unlabelled interrupts all point to NullSrv which is an
; RTI instruction

		ORG	BootVect
		JMP	SciSrv		; SCI	-> SCIsrv
		JMP	NullSrv		; SPI
		JMP	NullSrv		; PAIE
		JMP	NullSrv		; PAO
		JMP	NullSrv		; TO
		JMP	NullSrv		; TOC5
		JMP	NullSrv		; TOC4
		JMP	NullSrv		; TOC3
		JMP	NullSrv		; TOC2
		JMP	NullSrv		; TOC1
		JMP	NullSrv		; TIC3
		JMP	NullSrv		; TIC2
		JMP	NullSrv		; TIC1
		JMP	NullSrv		; RTI

; Last address of the Real-time Interrupt pseudo vector is used as the head of the
; stack on D0 and D3 chips with only 192 bytes of RAM

DStack		EQU	* - 1

		JMP	NullSrv		; IRQ\
xirq_jmp	JMP	NullSrv		; XIRQ\	-> Nullsrv
		JMP	NullSrv		; SWI

swi_jmp		EQU	* - 2		; label refers to address

		JMP	talker_start	; Illegal opcode -> restart

illop_jmp	EQU	* - 2		; label refers to address

		JMP	NullSrv		; COP fail
		JMP	NullSrv		; Clock Monitor fail

