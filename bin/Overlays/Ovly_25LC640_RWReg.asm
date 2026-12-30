* JBug11 supplementary talker file for reading and writing the status register
* in the Microchip 25LC640 SPI bus serial eeprom, as found on the BotBoard+.
* A separate overlay is necessary for reading and writing EEPROM memory in the 25LC640.
*
* The s19 file produced from this is used to overwrite the standard talker
* (JBug_Talk.BOO) in page-zero memory when programming EEPROM. When the operation is
* finished, the standard talker is reinstated.
*
* Written April 3, 2007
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
* Commands native to the Microchip serial eeprom
*
Read		EQU	3	; Read a memory location
Write		EQU	2	; Write a memory location
Wren		EQU	6	; Write enable
Wrdi		EQU	4	; Write disable
Rdsr		EQU	5	; Read status register
Wrsr		EQU	1	; Write status register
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
* Command bytes, host to talker (these will be substituted later on by the command bytes
* native to the Microchip EEPROM):
*
RdSPISR		EQU	$31
WrSPISR		EQU	$32
*
* ************************************************************************************
*
* This file alters two different locations within the talker. The first alteration puts
* a different branch destination at RxSrv1 in the standard talker:
*
		ORG	RxSrv1
		CMPA	#$BE
		BNE	RxSrv2
*
* The second alteration overwrites the area of the talker devoted to processing requests
* for inherent (register) data, and the routine which responds to SWI's.  These are not
* needed during EEPROM writing operations. This part must end before the start of the
* pseudo-vector table (address $00C4).
*
* At this point in the program:
*	A  =	one's complement of the command byte
*	B  =	byte count (ignored - this overlay can access only one register at once)
*	IX =	register location (not relevant in the Microchip 25LC640)
*
* Set up the SPI
*
		ORG	Inh1
RxSrv2		EQU	*
		PSHA				; save the command byte
		PSHX				; transfer register location to IY
		PULY
		LDX	#RegBase		; put Regbase -> IX
*
* Set up the Port D Data Direction Control Register as follows
*
* DDRD5	SPI SS\ pin.	Set to 1 to allow use as a general-purpose pin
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
* CPHA	Clock phase			Set to 0 for a high->low transfer edge ??
* SPR1,SPR2	SPI Bit Rate Select	Set to 00 for E Clock ÷ 2 ie 1 MHz
*
		LDAA	#%01010000
		STAA	SPCR			; enable and configure the SPI
*
* Interpret command byte
*
		PULA				; recover the command byte
*
* If the command byte received from the host is not to do a write of the SR, then 
* maybe it is to do a read
*
		CMPA	#($FF - WrSPISR)
		BNE	R_1
*
* Writing the SR we have first to set the Write Enable Latch (WEL), bit 1 in the SR:
*
		LDAA	#Wren			; write enable command
		BCLR	oPortD,X,%00100000	; Enable the serial eeprom,
						;   ie Port D pin 5 -> low
		BSR	OutSPI			; send command byte to EEPROM
		BSET	oPortD,X,%00100000	; Disable the eeprom,
						;   ie Port D pin 5 -> high
*
		LDAA	#Wrsr			; substitute the 'Write SR' command
		BRA	RW_1
*
* If the command byte received from the host is not to do a read of the SR, then 
* return immediately
*
R_1		CMPA	#($FF - RdSPISR)
		BNE	NullSrv
*
		LDAA	#Rdsr			; substitute the 'Read SR' command
*
* At this point:
*
*	A  = native EEPROM command byte
*	B  = N/A
*	IX = RegBase
*	IY = N/A
*
* Routine to read or write the EEPROM status register. Note that successfully writing
* to the SR will again disable the WREN latch.
*
RW_1		EQU	*
		BSR	InSCI			; Get Status Register data from host
		BCLR	oPortD,X,%00100000	; Enable the serial eeprom,
						;   ie Port D pin 5 -> low
		BSR	OutSPI			; send command byte to EEPROM
		TBA
		BSR	OutSPI			; send data to EEPROM
						;  (meaningless in the case of a read)
		BSET	oPortD,X,%00100000	; Disable the eeprom,
						;   ie Port D pin 5 -> high
		BCLR	oSPCR,X,%01000000	; Disable the SPI
		BSR	OutSCI			; send returned data to the host
						;  (meaningless in the case of a write)
		RTI				; and return to command mode
*
* Subroutine to send the byte in A to the SPI. IX must hold RegBase. 
*
OutSPI		STAA	SPDR
ReadyTest	BRCLR	oSPSR,X,%10000000,ReadyTest	; wait until byte is sent
		LDAA	SPDR
		RTS
*
		END
