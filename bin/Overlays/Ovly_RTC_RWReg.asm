* JBug11 supplementary talker file for reading and writing registers in the
* Dallas DS1305 Real-Time Clock SPI bus chip.
*
* The s19 file produced from this is used to overwrite the standard talker
* (JBug_Talk.BOO) in page-zero memory when accessing the RTC. (Also uses a
* little memory above $0100) When the operation is finished, the standard
* talker is reinstated.
*
* Written by JB, May 2, 2007
*
* HC11E Register Equates
*
RegBase		EQU	$1000
oPORTD		EQU	$08
oDDRD		EQU	$09
oSPCR		EQU	$28
oSPSR		EQU	$29
oSPDR		EQU	$2A
oSCDR		EQU	$2F
*
PORTD		EQU	RegBase + oPORTD
DDRD		EQU	RegBase + oDDRD
SPCR		EQU	RegBase + oSPCR
SPSR		EQU	RegBase + oSPSR
SPDR		EQU	RegBase + oSPDR
SCDR		EQU	RegBase + oSCDR
*
* Special-purpose registers in the RTC
*
RdControl	EQU	$0F
WrControl	EQU	$8F
RdStatus	EQU	$10
RdTrickle	EQU	$11	; not used
WrTrickle	EQU	$91	; not used
*
* Talker addresses
*
talker_start	EQU	$0000
RxSrv1		EQU	$003E
NullSrv		EQU	$0058
InSci		EQU	$0059
Inh1		EQU	$0075
OutSci		EQU	$0068
*
* Command bytes, host to talker:
*
RdSPIReg	EQU	$31
WrSPIReg	EQU	$32
*
* ************************************************************************************
*
* This file alters three different locations within the talker, and adds a bit outside
* the first 256 bytes in the memory from $0100 to $0130. The first alteration puts
* a routine in the space right at the start of the talker; this space is not used after
* the talker has initialized. This part must end before the talker_idle address ($0012).
*
		ORG	talker_start
*
Init1:		EQU	*
*
* At this point in the program:
*	A  = one's complement of the command byte
*	B  = byte count
*	IX = initial memory location
*
		PSHB
					; Stack (in increasing addr order)
					; ....,ByteCount,...
*
* Writes are at addresses $80 higher than the corresponding reads
*
		CMPA	#($FF - RdSPIReg)
		XGDX			; recover starting address
		BEQ	Init1a
		ADDB	#$80		; adjust low order address byte for writes
Init1a:		PSHB
					; Stack (in increasing addr order)
					; ....,AddrL,ByteCount,...
*
		XGDX			; recover command and byte counts
		PULY			; put AddrL, ByteCount into IY
*
		LDX	#RegBase
		BRA	Init2
*
* **************************************************************************************
*
* The second alteration puts a different branch destination at RxSrv1 in the standard
* talker:
		ORG	RxSrv1
		CMPA	#$BE
		BNE	Init1
*
* **************************************************************************************
*
* The third alteration overwrites the area of the talker devoted to processing requests
* for inherent (register) data, and the routine which responds to SWI's.  These are not
* needed during EEPROM writing operations. This part must end before the start of the
* pseudo-vector table (address $00C4).
*
		ORG	Inh1
Init2		EQU	*
*
		PSHA			; save A (one's complement of command)
*
* Set up the SPI
*
		CLR	oPORTD,X	; so CE stays low when DDRD5 is set
*
* Set up the Port D Data Direction Control Register as follows
*
* DDRD5	SPI CE pin.	Set to 1 to allow use as a general-purpose pin
* DDRD4	SPI SCK pin.	Set to 1 to allow clock pulses to be output
* DDRD3 SPI MOSI pin	Set to 1 to allow data transmission
* DDRD2 SPI MISO pin	Set to 0 (actually state is disregarded in Master mode)
* DDRD1,DDRD0		SCI pins - leave as 0
*
		BSET	oDDRD,X,%00111000
*
* Set up the SPI control register as follows
*
* SPIE	SPI Interrupt Enable		Set to 0 ie use polling, not interrupts
* SPE	SPI Enable			Set to 1
* DWOM	Port D Wired-OR mode		Set to 0 for active pull-up
* MSTR	Master/Slave Mode Select	Set to 1 for SPI Master mode
* CPOL	Clock Polarity			Set to 0 for resting state = 0
* CPHA	Clock phase			Set to 1 for a high->low transfer edge ??
* SPR1,SPR2	SPI Bit Rate Select	Set to 10 for E Clock ÷ 16 ie 125 kHz
*
		LDAA	#%01010110
		STAA	SPCR
*
* Interpret command byte
*
		PULA				; recover the command byte
		CMPA	#($FF - WrSPIReg)
		BNE	R_1
*
* Writing to the RTC, we have first to clear the WP bit in the Control Register
*
		BSET	oPortD,X,%00100000	; Enable the RTC,
						;   ie Port D pin 5 -> high
		LDAA	#RdControl		; get existing register value
		BSR	OutSPI			; send register address
		BSR	OutSPI			; send any old byte (in order to receive)
		BCLR	oPortD,X,%00100000	; Disable the RTC,
		ANDA	#%10111111		; clear the WP bit
		TAB				; store in B
		BSET	oPortD,X,%00100000	; Enable the RTC,
		LDAA	#WrControl		; write new register value
		BSR	OutSPI
		TBA				; new value to write
		BSR	OutSPI
		BCLR	oPortD,X,%00100000	; Disable the RTC,
						;   ie Port D pin 5 -> low
		JMP	RW_1
*
* Routine to send and receive a single byte from the SPI interface
*
* On entry:	A= byte to send.  IX must hold RegBase
* On exit	A= byte received
* All other registers preserved
*
OutSPI		STAA	SPDR				; Send byte in A to RTC
ReadyTest	BRCLR	oSPSR,X,%10000000,ReadyTest	; wait until byte is sent
		LDAA	SPDR				; Retrieve byte read in from mem
		RTS					;   (this also resets SPIF)
*
* If the command byte received from the host is not to do a read of the SR, then 
* return immediately
*
R_1		CMPA	#($FF - RdSPIReg)
		BNE	NullSrv
		JMP	RW_1
*
* Subroutine to read and write RTC.
*
* On entry:	A =	one's complement of command byte
*		B =	N/A
*		IX =	RegBase
*		IY = 	address in high, byte count in low
*
* The forth part of this program overlays the RAM above $0100, up to $0119
*
		ORG	$100
RW_1		EQU	*
		XGDY				; recover addr & count into A, B
		BSET	oPortD,X,%00100000	; Enable the RTC,
						;   ie Port D pin 5 -> high
		JSR	OutSPI			; send address byte to RTC
RW_2		PSHB				; save byte count
		JSR	InSCI			; get datum from host (in B)
		TBA
		JSR	OutSPI			; send to RTC/get returned byte
		JSR	OutSCI			; send byte (in A) to host
		PULB				; recover byte count
		DECB
		BNE	RW_2
		BCLR	oPortD,X,%00100000	; Disable the RTC
		BCLR	oSPCR,X,%01000000	; Disable the SPI
*
		RTI				; and return to command mode
*
		END
