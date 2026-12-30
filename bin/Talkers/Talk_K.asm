* JB assembly file for talkers
*
* This file may be used to assemble talkers for 'K' variants of the MC68HC11
*
* Use the conditional assemby commands below to select the
* type of interrupt control mechanism.
*
IntType  	EQU 	$00		; $00 for a .BOO talker not using XIRQ
					; $01 for a .XOO talker using XIRQ
*
*
RegBase		EQU	$0000		; Base address for control registers
SCBDH		EQU	$0070		; SCI baud rate control high
SCBDL		EQU	$0071		; SCI baud rate control low
SCCR1		EQU	$0072		; SCI control register 1
SCCR2		EQU	$0073		; SCI control register 2
SCSR1		EQU	$0074		; SCI status register 1
SCDR		EQU	$0077		; SCI data register
*
talker_start	EQU	$0080
BootVect	EQU	$00C4
StackTop	EQU	$037F
*
*
		ORG	talker_start
*

		LDS	#StackTop	; Stack at top of on-chip RAM
		CLR	SCCR1		; Clear SCCR1, i.e. 1 start, 8 data,
					; 1 stop, idle line wake-up
		LDD	#$001A		; 9600 Baud with an 8 MHz crystal
		STD	SCBDH		; Fills in SCBDH and SCBDL
*
* Now set up the SCI control register 2.  Send either $2c or $0C
* depending on the type of talker interrupt
*
* $2C means:
* TIE	Transmit interrupt enable		= 0
* TCIE	Transmit complete interrupt enable	= 0
* RIE	Receive interrupt enable		= 1 for .BOO talker
* ILIE	Idle line interrupt enable		= 0
* TE	Transmit enable				= 1
* RE	Receive enable				= 1
* RWU	Receiver wake-up			= 0
* SBK	Send break				= 0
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
#IF IntType == $00
		LDAA	#$2C
#ENDIF
#IF IntType == $01
		LDAA	#$0C
#ENDIF
*
		STAA	SCCR2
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
		JMP	talker_idle	; Jump to the body of the talker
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
AStack		JMP	NullSrv		; RTI
		JMP	NullSrv		; IRQ\
*
#IF IntType == $00
xirq_jmp	JMP	NullSrv		; XIRQ\	-> Nullsrv
#ENDIF
#IF IntType == $01
xirq_jmp	JMP	SciSrv		; XIRQ\	-> SCIsrv
#ENDIF
*
swi_jmp		JMP	swi_srv		; SWI
		JMP	talker_start	; Illegal opcode -> restart
		JMP	NullSrv		; COP fail
		JMP	NullSrv		; Clock Monitor fail
*
* For comments on the remainder of this file see JBug_Talk.asm
*
talker_idle	JMP	talker_idle
SciSrv		LDAA	SCSR1
		ANDA	#$20
		BEQ	SciSrv
RxSrv		LDAA	SCDR
		COMA
		BSR	OutSci
		BPL	Inh1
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
*
RxSrv1		CMPA	#$BE
		BNE	NullSrv
		TBA
TWritMem	BSR	InSci
		STAB	$00,X
		LDY	#$0001
WaitPoll	DEY
		BNE	WaitPoll
		LDAB	$00,X
		STAB	SCDR
		INX
		DECA
		BNE	TWritMem
NullSrv 	RTI
InSci		LDAB	SCSR1
		BITB	#$0A		; If break not detected, then
		BEQ	InSci1		;  then continue,
		JMP	talker_start	;  else branch to $0080 - restart talker
InSci1		ANDB	#$20
		BEQ	InSci
		LDAB	SCDR
		RTS
OutSci		XGDY
OutSci1 	LDAA	SCSR1
		BPL	OutSci1
		XGDY
		STAA	SCDR
		RTS
*
Inh1		CMPA	#$7E
		BNE	Inh2
Inh1a		TSX
		XGDX
		BSR	OutSci
		TBA
		BSR	OutSci
	 	TSX
		LDAB	#$09
		BRA	TReadMem
*
Inh2		CMPA	#$3E
		BNE	SwiSrv1
		BSR	InSci
		TBA
		BSR	InSci
		XGDX
		TXS
		LDAA	#$09
		BRA	TWritMem
swi_srv		LDAA	#$4A
		BSR	OutSci
*
SwiIdle 	EQU	*
*
#IF IntType == $00
		CLI
#ENDIF
#IF IntType == $01
		SEI
#ENDIF
*
		BRA	SwiIdle
*
SwiSrv1		CMPA	#$4A
		BNE	NullSrv
		TSX
		LDAB	#$09
		ABX
		TXS
		LDD	$07,X
		BSR	OutSci
		TBA
		BSR	OutSci
		LDD	#SwiIdle
		STD	$07,X
		BRA	Inh1a
TalkEnd		EQU	* - 1
