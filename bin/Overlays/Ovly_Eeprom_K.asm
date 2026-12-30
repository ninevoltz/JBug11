* JBug11 supplementary talker file for writing to EEPROM on K series chips,
* in conjunction with the file Talk_K.BOO
*
* The s19 file produced from this is used to
* overwrite the standard talker (see JBug_Talk_K.asm) in RAM
* memory when programming EPROM. When the
* operation is finished, the standard talker is reinstated.
*
* This utility is arranged to erase bytes back to $FF if necessary,
* before writing them, and to skip the programming of bytes if they
* already have the correct value.
*
RxSrv1		EQU	$012A
NullSrv		EQU	$0143
InSci		EQU	$0144
Inh1		EQU	$015F
RegBase		EQU	$0000
SCDR		EQU	$0077
PPROG		EQU	$003B
oPPROG		EQU	$3B		; offset to the PPROG register
*
* Commands accepted by this talker for programming EEPROM is:
* EEPROM byte write:	$02	(1's complement: $FD)
*
* This file alters two different locations within the talker. The first
* alteration puts a different branch destination at RxSrv1 in the standard
* talker:
*
		ORG	RxSrv1
		CMPA	#$BE
		BNE	RxSrv2
*
*
* The second alteration overwrites the area of the talker devoted to
* processing requests for inherent (register) data, and the routine
* which responds to SWI's.  These are not needed during EEPROM writing
* operations
*
		ORG	Inh1
RxSrv2		EQU	*
		CMPA	#$FD		; is it (not) EEPROM byte write?
		BNE	NullSrv
*
		TBA			; Transfer byte count to A
*
* At this point in the program:
* A  = Byte count
* IX = Write address
*
TWritEE		EQU	*
		BSR	InSci		; Read byte (byte returns in B)
		LDY	#RegBase
		CMPB	0,X		; Does byte already have desired value?
		BEQ	DoneIt		;  then skip programming cycle

		PSHA			; store A (byte count) temporarily
					;  so that this accumulator may be
					;  used to check erased state
		LDAA	0,X		; Fetch current memory value
		CMPA	#$FF		; Is it an erased byte?
		PULA
		BEQ	TWrit1		;  then skip the erase cycle
*
		BSET	oPPROG,Y,$16	; Set 'byte erase' mode
		STAB	0,X		; Store (any) data to EEPROM address
		BSR	Prog
		LDY	#RegBase
*
TWrit1		BSET	oPPROG,Y,$02	; Set 'byte programming' mode
		STAB	0,X		; Store data to EEPROM address
		BSR	Prog
*
DoneIt		LDAB	0,X		; Read stored byte, and
		STAB	SCDR		; echo back to host.
		INX			; Increment memory location
		DECA			; Decrement byte count
		BNE	TWritEE		; until all done
		RTI
*
Prog		BSET	oPPROG,Y,$01	; Turn on EPGM
		LDY	#2857		; Delay 10 ms = 2857 x (4+3) x 0.5µs
DlyLoop		DEY			; [4 cycles]
		BNE	DlyLoop		; [3 cycles]
		CLR	PPROG		; turn off high voltage & set to read mode
		RTS
*
* Interaction with the outside world:
*
*	Write EEPROM bytes
*
*	1.	Host sends $02
*	2.	MCU replies with $FD (one's complement of $02)
*	3.	Host sends byte count ($00 to $FF)
*	4.	Host sends high byte of address
*	5.	Host sends low byte of address
*
*	6.	Host sends first byte for EEPROM
*	7.	MCU acknowledges by echoing same byte
*
*	8.	Repeat 6 & 7 until all bytes sent
