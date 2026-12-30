** JBug11 supplementary talker file for programming external EEPROM,
** using pge-at-a-time writes.

** The s19 file produced from this is used to overwrite the standard
** talker (Talk_E.BOO) in page-zero memory when programming Flash PROM.
** When the operation is finished, the standard talker is reinstated.

** This overlay file based on the work of Thomas Morgenstern, to whom
** many thanks for the inspiration

** To use this overlay, check that the range of external EEPROM memory
** is specified in Settings>Memory Map under 'External Page-written'

** Also specify E_Flash_Ovly as the "Ext Flash overlay" in Settings>Talkers,
** and set MCU to expanded mode (HPRIO = E5)

RxSrv1		EQU	$003E
NullSrv		EQU	$0058
InSci		EQU	$0059
Inh1		EQU	$0075		; $75 to $C3 free for flash routine
RegBase		EQU	$1000
oSCDR		EQU	$2F
SCDR		EQU	RegBase + oSCDR
*
* Following constant is the base address of a buffer to be located anywhere in
* free RAM. The required buffer size is equal to to the Flash ROM writing data
* page length, subject to a maximum buffer size of 256 because of limitations
* in the main talker. Note that the E-series main talker places the top-of-stack
* at $01FF, and this would be incompatible with a data page size of 256 starting
* at $0100, although perfectly satisfactory for smaller data page sizes.
* If you are using an E0, E1 or E9 chip and need a data page size of 256 bytes,
* then use the E2 talker which sets the stack pointer to $00FF.
*
* RAM available in expanded memory can be used equally well (make sure expanded
* memory can be accessed by setting HPRIO to $E5).
*
RecBuf		EQU	$0100
*
* Constant to record the base address of the flash memory chip. Needed only if
* Software Data Protection is in use
*
FlashBase	EQU	$0000		; alter to suit actual location
*
* Un-comment the following line if Software Data Protection is enabled on the
* flash memory chip
*
*SDP		EQU	0
*
* Command accepted by this talker overlay for programming Flash PROM is:
* Write Flash PROM	$22	(1's complement: $DD)
*
* This file alters two different locations within the talker. The first
* alteration puts a different branch destination at RxSrv1 in the standard
* talker:
*
		ORG	RxSrv1
		CMPA	#$BE
		BNE	RxSrv2
*
* The second alteration overwrites the area of the talker devoted to
* processing requests for inherent (register) data, and the routine
* which responds to SWI's.  These are not needed during Flash ROM
* programming operations
*
		ORG	Inh1
RxSrv2		EQU	*
		CMPA	#$DD		; is it (not) a Flash PROM command?
		BNE	NullSrv
*
		TBA			; Transfer byte count to A
		PSHA			; Save byte-counter on stack
		LDY	#RecBuf		; Base of buffer for incoming data
*
* At this point in the program:
* A  = Byte count
* IX = Write address
* IY = Base address of buffer
*
TWritEE		EQU	*
		BSR	InSci		; Read byte (byte returns in B)
		STAB	0,Y		; Store byte to buffer
		STAB	SCDR		; Echo back to host.
		INY
		DECA
		BNE	TWritEE		; Get next byte
*
* If the Flash memory has Software Data Protection enabled, then instructions
* may be inserted here to write the necessary un-lock codes to the Flash
* memory.  As an example, the codes required by Atmel's 29C256 chip are shown
* here
*
#IfDef SDP
		LDAA	#$AA
		STAA	FlashBase + $5555
		LDAA	#$55
		STAA	FlashBase + $2AAA
		LDAA	#$A0
		STAA	FlashBase + $5555
#Endif
*
* Now write the data page to the flash memory
*
		LDY	#RecBuf		; Point again to source buffer
		PULA			; Restore byte count
NextByte	LDAB	0,Y		; Load byte from source buffer
		STAB	0,X		; Store to  destination address
		INX			; Destination pointer + 1
		INY			; Source pointer + 1
		DECA
		BNE	NextByte	; All bytes of record have been written?
*
* Now delay so that PROM is flashed
* The delay should be adjusted to the Flash-ROM requirements
* Programming faults at high delay times mean that
* a verification after programming is always neccesary!!!!
*
		LDY	#2857		; Delay 10 ms = 2857 x (4+3) x 0.5µs
DlyLoop		DEY			; [4 cycles]
		BNE	DlyLoop		; [3 cycles]
*
		RTI			; and return
*
*
* Interaction with the outside world:
*
*	Write Flash memory:
*
*	1.	Host sends $22
*	2.	MCU replies with $DD (one's complement of $22)
*	3.	Host sends byte count ($00 to $FF)
* Note that the byte count must be the same as the data page length for writing
* the Flash memory
*	4.	Host sends high byte of starting address in flash memory
*	5.	Host sends low byte of the address
*
*	6.	Host sends first byte of data for Flash PROM
*	7.	MCU acknowledges by echoing same byte
*
*	8.	Repeat 6 & 7 until all data bytes sent
*
		END
	