*  'D' SERIES, PART TWO TALKER - MicroStamp11

* Supplementary talker file for carrying out the inherent commands
* in a 'D' series chip.  Must be run in conjunction with a RAM based
* 'Part One' talker which has only the memory reading and writing
* functions.
*
* The s19 file produced from this is loaded into expansion memory.
* On the Technological Arts MicroStamp11 board, this part of the talker
* need only be loaded once, to EEPROM.
*
* Use the conditional assemby commands below to select the
* type of interrupt control mechanism.
*
IntType  	EQU 	$00		; $00 for a .BOO talker not using XIRQ
					; $01 for a .XOO talker using XIRQ
*
* ************************************************************************
* Change this if you wish to base the second part of the talker somewhere
* else in expansion memory
*
Talk2_Start	EQU	$FF00
*
* ************************************************************************
*
* Cross-references with the Part One talker:
*
Talk1_Start	EQU	$0040
TReadMem	EQU	$0072
TWritMem	EQU	$0084
InSci		EQU	$0095
OutSci		EQU	$00A5
*
* ************************************************************************
*
		ORG	Talk2_Start
*
Inh1		CMPA	#$7E
		BNE	Inh2
Inh1a		TSX			; READ REGISTERS
		XGDX
		JSR	OutSci
		TBA
		JSR	OutSci
	 	TSX
		LDAB	#$09
		JMP	TReadMem
Inh2		CMPA	#$3E
		BNE	SwiSrv1
		JSR	InSci		; WRITE REGISTERS
		TBA
		JSR	InSci
		XGDX
		TXS
		LDAA	#$09
		JMP	TWritMem
swi_srv		LDAA	#$4A
		JSR	OutSci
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
		BEQ	SwiSrv2
		RTI
*
SwiSrv2		TSX			; SERVICE SWI
		LDAB	#$09
		ABX
		TXS
		LDD	$07,X
		JSR	OutSci
		TBA
		JSR	OutSci
		LDD	#SwiIdle
		STD	$07,X
		BRA	Inh1a
Talk2End	EQU	* - 1
