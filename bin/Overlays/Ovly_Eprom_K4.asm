* JBug11 supplementary talker file for programming K4 EPROM.
* The s19 file produced from this is used to
* overwrite the standard talker (Talk_K.BOO) in RAM
* memory when programming EPROM. When the
* operation is finished, the standard talker is reinstated.
*
* This utility is arranged to skip the programming of bytes which
* already have the desired value
*
RxSrv1		EQU	$012A
NullSrv		EQU	$0143
InSci		EQU	$0144
Inh1		EQU	$015F
RegBase		EQU	$0000
SCDR		EQU	$0077
EPROG		EQU	$002B
oEPROG		EQU	$2B		; offset to the EPROG register
*
* Commands accepted by this talker for programming EPROM is:
* EPROM byte burn:	$20	(1's complement: $DF)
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
* which responds to SWI's.  These are not needed during EPROM programming
* operations
*
		ORG	Inh1
RxSrv2		EQU	*
		CMPA	#$DF		; is it (not) EPROM byte burn?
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
		CMPB	0,X		; Does byte already have desired value?
		BEQ	DoneIt		;  then skip programming cycle
		LDY	#RegBase
		BSET	oEPROG,Y,$20	; Set ELAT
		STAB	0,X		; Store data to EEPROM address
		BSET	oEPROG,Y,$01	; Set EPGM bit (turn on prog volts)
		LDY	#857		; Delay 3 ms = 857 x (4+3) x 0.5µs
DlyLoop		DEY			; [4 cycles]
		BNE	DlyLoop		; [3 cycles]
		CLR	EPROG		; turn off high voltage & set to read mode
DoneIt		LDAB	0,X		; Read stored byte, and
		STAB	SCDR		; echo back to host.
		INX			; Increment memory location
		DECA			; Decrement byte count
		BNE	TWritEE		; until all done
		RTI
*
*
* Interaction with the outside world:
*
*	Program (burn) EPROM bytes
*
*	1.	Host sends $20
*	2.	MCU replies with $DF (one's complement of $20)
*	3.	Host sends byte count ($00 to $FF)
*	4.	Host sends high byte of address
*	5.	Host sends low byte of address
*
*	6.	Host sends first byte for EPROM
*	7.	MCU acknowledges by echoing same byte
*
*	8.	Repeat 6 & 7 until all bytes sent
