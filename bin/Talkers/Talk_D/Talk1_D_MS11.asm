*  'D' SERIES, PART ONE TALKER - MicroStamp11
*
* This talker is to be used in conjunction with a 'Part Two' talker
* resident in expansion memory.  This part is loaded by the chip
* bootloader on reset, and it contains the necessary routines to
* read and write MCU-controlled memory, so that the second part of
* the talker may be loaded as a Motorola S19 file.
*
* Use the conditional assemby commands below to select the
* type of interrupt control mechanism.
*
* This talker has been written specifically for the Technological Arts
* Microstamp11 series of development boards, which use CMOS Parallel
* EEPROM as expansion memory. This memory incorporates self-timing for
* its write cycles, and has a method of polling to determine completion
* of this cycle - see below.
*
IntType  	EQU 	$00		; $00 for a .BOO talker not using XIRQ
					; $01 for a .XOO talker using XIRQ
*
*
talker_start	EQU	$0040
BootVect	EQU	$00C4
*
RegBase		EQU	$0000		; Base address for control registers
oBAUD		EQU	$2B		; Offset to the BAUD register
oSCCR1		EQU	$2C		; Offset to SCI control register 1
oSCCR2		EQU	$2D		; Offset to SCI control register 2
oSCSR		EQU	$2E		; Offset to SCI status register
oSCDR		EQU	$2F		; Offset to SCI data register
SCSR		EQU	RegBase + oSCSR	; SCI status register
SCDR		EQU	RegBase + oSCDR	; SCI data register
*
* ************************************************************************
* Cross-references with the Part Two talker. Change these if using a
* different place in expansion memory
*
Talk2_Start	EQU	$FF00
swi_srv		EQU	Talk2_Start + $21
*
* ************************************************************************
*
		ORG	talker_start
*
		LDS	#DStack		; Set stack pointer
*
		LDX	#RegBase
		CLR	oSCCR1,X	; Clear SCCR1, i.e. 1 start, 8 data,
					; 1 stop; and idle-line wake-up
*
* Load SCCR2 (pp 9-10 to 9-15)
*
* $0C means:
* TIE	Transmit interrupt enable		= 0
* TCIE	Transmit complete interrupt enable	= 0
* RIE	Receive interrupt enable		= 0
* ILIE	Idle line interrupt enable		= 0
* TE	Transmit enable				= 1
* RE	Receive enable				= 1
* RWU	Receiver wake-up			= 0
* SBK	Send break				= 0
*
* $2C means:
* TIE	Transmit interrupt enable		= 0
* TCIE	Transmit complete interrupt enable	= 0
* RIE	Receive interrupt enable		= 1
* ILIE	Idle line interrupt enable		= 0
* TE	Transmit enable				= 1
* RE	Receive enable				= 1
* RWU	Receiver wake-up			= 0
* SBK	Send break				= 0
*
#IF IntType == $00
		LDD	#$302C
#ENDIF
#IF IntType == $01
		LDD	#$300C
#ENDIF
*
		STAA	oBAUD,X		; 9600 baud. $2B is the BAUD register offset
*
*
		STAB	oSCCR2,X	; See note above
*
* Set up the Condition Code Register
*
#IF IntType == $00
		LDAA	#$40
#ENDIF
#IF IntType == $01
		LDAA	#$10
#ENDIF
*
		TAP
*
* For comments on the remainder of this file see the listing JBug_Talk.asm
*
talker_idle	JMP	talker_idle
*
SciSrv		EQU	*
		LDAA	SCSR
		ANDA	#$20
		BEQ	SciSrv
RxSrv		LDAA	SCDR
		COMA
		BSR	OutSci
		BMI	RxSrv2
		JMP	Talk2_Start
*
RxSrv2		BSR	InSci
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
		BNE	NullSrv
		TBA
TWritMem	BSR	InSci
		STAB	0,X
*
* Wait for write cycle to complete. This makes use of the DATA\ polling feature of
* the CAT28C64B CMOS Parallel EEPROM chip. While the write cycle is in progress,
* a read of the last address written returns the complement of the written bit on
* I/O7 (bits I/O6-I/O0 are indeterminate). So, a loop is run until the read byte
* matches the written one.
*
* NOTE	because a delay is incorporated here, then JBug11 must be configured to wait
* for an echo from the talker before sending the next byte. That is to say, the
* checkbox 'Wait for echo on write' on the 'Settings>Talkers' tab must be ticked.
*
WaitData	CMPB	0,X
		BNE	WaitData
*
		LDAB	$00,X
		STAB	SCDR
		INX
		DECA
		BNE	TWritMem
NullSrv 	RTI
InSci		LDAB	SCSR
		BITB	#$0A		; If break not detected, then
		BEQ	InSci1		;  then continue,
		JMP	talker_start	;  else restart talker
InSci1		ANDB	#$20
		BEQ	InSci
		LDAB	SCDR
		RTS
OutSci		XGDY
OutSci1 	LDAA	SCSR
		BPL	OutSci1
		XGDY
		STAA	SCDR
		RTS
*
* Interrupt pseudo-vectors.  Unlabelled interrupts all point to NullSrv which is an
* RTI instruction
*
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
*
* Last address of the Real-time Interrupt pseudo vector is used as the head of the
* stack on D0 and D3 chips with only 192 bytes of RAM
*
DStack		EQU	* - 1
*
		JMP	NullSrv		; IRQ\
#IF IntType == $00
xirq_jmp	JMP	NullSrv		; XIRQ\	-> Nullsrv
#ENDIF
#IF IntType == $01
xirq_jmp	JMP	sci_srv		; XIRQ\	-> SCIsrv
#ENDIF
*
		JMP	swi_srv		; SWI
*
swi_jmp		EQU	* - 2		; label refers to address
*
		JMP	talker_start	; Illegal opcode -> restart
*
illop_jmp	EQU	* - 2		; label refers to address
*
		JMP	NullSrv		; COP fail
		JMP	NullSrv		; Clock Monitor fail
*
