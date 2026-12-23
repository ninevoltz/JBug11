* JB assembly file for EEPROM-resident talkers
*
* This file may be used to assemble eeprom-resident talkers for A, E, E2 and F1
* variants of the MC68HC11
*
* Original Motorola Notice:
*
*************************** talkeree.asc 3/4/90 **************************
*   Motorola Copyright 1988,1990                                         *
*   MCU resident, Interrupt driven Communication routines for 68HC11     *
*   monitor. Provides low level memory and stack read/write operations.  *
*                                                                        *
*   ------------------------------                                       *
*                                                                        *
* N.B. TALKEREE.ASC is designed to work with the 68HC11A1 or other       *
*      compatible MCU types. This version of the TALKER is designed to   *
*      execute from internal EEPROM located at $B600-$B7FF.              *
*      TALKEREE must have been previously downloaded in some manner, for *
*      instance using PCBUG11 BOOTA8 option, and EEPROM & LOADS commands.*
*      To initiate communication with TALKEREE, an SCI break condition   *
*      must be detected by the 68HC11 running in bootstrap mode.         *
*      When PCBUG11 is executed with option TALKEREE, a 10mS break is    *
*      output to the 68HC11's SCI, prior to establishing communication.  *
*                                                                        *
**************************************************************************
*
*
* Use the conditional assemby commands below to select the type of interrupt
* control mechanism which JBug11 will use to get control of the MCU:
*
IntType  	EQU 	$00		; $00 for a .BOO talker not using XIRQ
					; $01 for a .XOO talker using XIRQ
*
* Select where the stack will go:
*
Stack		EQU	$00ED		; for A and 811E2
*Stack		EQU	$01FF		; for E0, E1, E9
*Stack		EQU	$02FF		; for E20
*Stack		EQU	$03FF		; for F1
*
* Select the base addresses to suit the chip:
*
*Talkbase	EQU	$B600		; for A, E1, E9, E20
Talkbase	EQU	$F800		; for 811E2
*Talkbase	EQU	$EE00		; for F1
*
* Constants
*
Bootvect	EQU	$00C4		; Start of bootstrap vector jump table
*
sci_jmp		EQU	$00C5
xirq_jmp	EQU	$00F2
swi_jmp		EQU	$00F5		; Used in map file
illop_jmp	EQU	$00F8
*
* Registers
*
RegBase		EQU	$1000		; Base address for control registers
oSCSR		EQU	$2E		; Offset to SCI status register
oSCDR		EQU	$2F		; Offset to SCI data register
oBAUD		EQU	$2B		; Offset to the BAUD register
oSCCR1		EQU	$2C		; Offset to SCI control register 1
oSCCR2		EQU	$2D		; Offset to SCI control register 2
SCSR		EQU	RegBase + oSCSR	; SCI status register
SCDR		EQU	RegBase + oSCDR	; SCI data register
*
* Program
*
		ORG	Talkbase
*
* First dynamically set up boot vector jump table
*
talker_start	EQU	*
		LDAA	#$7E		; Opcode for the extended jump instruction
		LDY	#Nullsrv
		LDX	#Bootvect
Setvect		EQU	*		; Loop round 20 times, filling all the
		STAA	0,X		;   locations with a jump to NullSrv
		INX
		STY	0,X
		INX
		INX
		CPX	#(BootVect + (20 * 3))
		BNE	Setvect
*
* Set up the individual jumps that have to be different from NullSrv
*
		LDX	#sci_srv	; SCI interrupt -> sci_srv
		STX	sci_jmp
*
#IF IntType == $00			; padding to allow use of same map file
		NOP
		NOP
#ENDIF
#IF IntType == $01			; XIRQ interrupt -> sci_srv for .XOO talker
		STX	xirq_jmp
#ENDIF
*
		LDX	#swi_srv	; SWI interrupt -> swi_srv
		STX	swi_jmp
*
		LDX	#talker_start	; Illegal opcode interrupt -> TalkStart
		STX	illop_jmp
*
* Set the stack pointer SP to a suitable value for the chip
*
		LDS	#Stack
*
* Set up the SCI for communication with the host
*
		LDX	#RegBase
		CLR	oSCCR1,X	; Clear SCCR1, i.e. 1 start, 8 data,
					; 1 stop; and idle-line wake-up
*
* Load the BAUD and SCCR2 registers. BAUD is loaded with $30 for a communication rate
* of 9612 with an 8MHz crystal. This is the closest available rate to 9600, and quite
* close enough to work with the UART in PC's
*
* SCCR2 is loaded with either $2C for a .BOO type talker, or $0C for an .XOO one.
*
* $2C means:
* TIE	Transmit interrupt enable		= 0
* TCIE	Transmit complete interrupt enable	= 0
* RIE	Receive interrupt enable		= 1 for a .BOO talker
* ILIE	Idle line interrupt enable		= 0
* TE	Transmit enable				= 1
* RE	Receive enable				= 1
* RWU	Receiver wake-up			= 0
* SBK	Send break				= 0
*
* $0C means:
* TIE	Transmit interrupt enable		= 0
* TCIE	Transmit complete interrupt enable	= 0
* RIE	Receive interrupt enable		= 0 for an .XOO talker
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
#IF IntType == $00
		LDAA	#$40		; CCR = - X - - - - - -
					; i.e. XIRQ\ disabled, IRQ\ enabled
#ENDIF
#IF IntType == $01
		LDAA	#$10		; CCR = - - - I - - - -
					; i.e. XIRQ\ enabled, IRQ\ disabled
#ENDIF
*
		TAP			; Transfer to CCR
*
*
talker_idle	JMP	talker_idle	; Hang-around loop
*
sci_srv		LDAA	SCSR		; Load A with the SCI status register
		ANDA	#$20		; AND it with the RDRF mask
					; (receive data register full)
		BEQ	sci_srv		; branch to $0015 if RDRF is zero
*
* Talker code to process received byte
*
		LDAA	SCDR		; Load A with SCDR, the SCI Data Register
*
* Echo the received character back to the host in inverted form
* inverted as a safety precaution?
*
		COMA			; Do a one's complement
		BSR	OutSci		; and echo to host
*
* The most significant bit of command bytes is used as a flag that what follows is a
* command to read or write the CPU inherent registers. This bit is tested next, by the
* Branch if Plus (BPL) operation, remembering that the command byte has been inverted
*
		BPL	Inh1		; branch if inherent register command
*
* Else read byte count from host into ACCB
*
		BSR	InSci		; Read byte count from host
*
		XGDX			; Save command & byte count in IX
*
* Read the high address byte from host into ACCA, then read low address byte into ACCB
*
		BSR	InSci		; Read
		TBA			; Result returns in B, so move to A
		BSR	InSci		; Read
*
* Restore (inverted) command byte to A, byte count to B, and save address in IX
*
		XGDX
*
* Is the command a 'memory read'?  Check by comparing the (inverted) command with $FE
* This implies original memory read command is $01
*
		CMPA	#$FE
		BNE	RxSrv1		; Maybe it's a 'memory write' command ?
*
* Following section reads memory and sends it to the host
*
TReadMem	LDAA	$00,X		; Fetch byte from memory
		BSR	OutSci		; Send byte to host
		TBA			; Save byte count
		BSR	InSci		; Wait for host acknowledgement (may be any char)
		TAB			; Restore byte count
		INX			; Increment address
		DECB			; Decrement byte count
		BNE	TreadMem	; branch until done
		RTI			; Return to idle loop or user code
*
* Is the command a 'memory write'?  Check by comparing the (inverted) command with $BE
* This implies original memory write command is $41
*
RxSrv1		CMPA	#$BE		; If unrecognised command received simply return
		BNE	NullSrv		; i.e. branch to an RTI
*
* Following section writes bytes from the host to memory
*
		TBA			; Save byte count in A
*
* Read the next byte from the host.  Byte goes into B
*
TWritMem	BSR	InSci		; Read byte
		STAB	$00,X		; Store it at the next address
		LDAB	$00,X		; Read stored byte, and
		STAB	SCDR		; echo back to host
*
		INX			; Increment memory location
		DECA			; Decrement byte count
		BNE	TWritMem	; until all done
*
NullSrv		RTI
*
* SUBROUTINES TO SEND AND RECEIVE A SINGLE BYTE ***************************************
*
* InSCI gets the received byte from the host PC via the SCI. Byte is returned in B
*
InSCI		LDAB	SCSR		; Load B from the SCI status register
*
* Test B against $0A, %00001010, for a 'break' character being received.  If a 'break'
* character is received, then the OR and/or FE flags will be set
*
* TDRE	Transmit data register empty	= ?	(? = irrelevent)
* TC	Transmit complete		= ?
* RDRF	Receive data register full	= ?
* IDLE	Idle-line detect		= ?
* OR	Overrun error			= 0
* NF	Noise flag			= ?
* FE	Framing error			= 0
* 0					= ?
*
		BITB	#$0A		; If no break detected, then OK
		BEQ	Cont
		JMP	talker_start	; else restart talker
*
* Test B against the RDRF mask, $20, %0010:0000
*
* TDRE	Transmit data register empty	= ?
* TC	Transmit complete		= ?
* RDRF	Receive data register full	= 1
* IDLE	Idle-line detect		= ?
* OR	Overrun error			= ?
* NF	Noise flag			= ?
* FE	Framing error			= ?
* 0	(always reads zero)		= ?
*
Cont		ANDB	#$20		; If RDRF not set then
		BEQ	InSci		; listen for char from host
*
* Read data received from host and return it in B
*
		LDAB	SCDR
		RTS
*
*
* OutSCI is the subroutine which transmits a byte from the SCI to the host PC
* Byte to send in A on entry
*
OutSci		XGDY			; save A and B in IY
OutSci1		LDAA	SCSR		; Load A from the SCI status register
*
* If TDRE, the Transmit Data Register Empty flag is not set then loop round.
* Not by chance, the TDRE flag is the msb of the SCI status register
*
		BPL	OutSci1
*
		XGDY			; Restore A and B
		STAA	SCDR		; Send byte
		RTS
*
* READING AND WRITING THE CPU INHERENT REGISTERS **************************************
*
* Now decide which CPU inherent register command was sent.  If command is to read the
* MCU registers then the one's complement of the command will be $7E (command = $81)
*
Inh1		CMPA	#$7E
		BNE	Inh2		; Maybe a write of the registers?
*
* READ REGISTERS
*
Inh1a		TSX			; Store stack pointer in IX
		XGDX			; then to D
*
* Send stack pointer to host, high byte first. Note that the value sent is SP+1 because
* the TSX command increments SP on transfer to IX
*
		BSR	OutSci		; Send byte
		TBA
		BSR	OutSci		; Send byte
*
		TSX			; Again store stack pointer to IX
*
* Use TReadMem to send 9 bytes on the stack
*
		LDAB	#$09
		BRA	TReadMem
*
* If the command was to write MCU registers, then the one's complement of the command
* would be $3E (command = $C1)
*
Inh2		CMPA	#$3E		; If not $3E then
		BNE	SwiSrv1		; Maybe to service an SWI?
*
* WRITE REGISTERS
*
* Get stack pointer from host, high byte first. Note that the host needs to send SP+1
* because the TXS operation will decrement the IX value by 1 on transfer to SP.
*
		BSR	InSci
		TBA
		BSR	InSci
*
		XGDX			; Move to IX
		TXS			; and copy to Stack Pointer
*
* Use TWritMem to get the next nine bytes from the host onto the stack
*
		LDAA	#$09
		BRA	TWritMem
*
*
* Breakpoints generated by SWI instructions cause this routine to run
* The code $4A is sent to the host as a signal that a breakpoint has been reached
*
swi_srv		LDAA	#$4A
		BSR	OutSci
*
* Now enter idle loop until the acknowledge signal is received from the host (also $4A)
*
SWIidle		EQU	*
*
#IF IntType == $00
		CLI			; Enable interrupts
#ENDIF
#IF IntType == $01
		SEI			; Disable interrupts (except XIRQ\)
#ENDIF
*
		BRA	SWIidle
*
* If command from host is an acknowledgement of breakpoint ($B5 complemented, = $4A),
* then the stack pointer is unwound 9 places, ie to where it was before the host
* acknowledged the SWI
*
SwiSrv1		CMPA	#$4A
		BNE	NullSrv		; branch to $0058 (NullSrv). If not
					; $4A then simply return
*
* HOST SERVICE SWI
*
		TSX			; Copy stack pointer to IX
		LDAB	#$09		; Load B with 9
		ABX			; Add 9 to IX
		TXS			; Copy IX to the stack pointer
*
* Send the breakpoint return address to the host, high byte first. Note that the address
* sent is actually the one immediately following the address at which the break occurred.
*
		LDD	$07,X
		BSR	OutSci
		TBA
		BSR	OutSci
*
* Alter the value of PC on the return stack to be the address of the SWIidle routine, so
* that after sending the CPU registers to the host the CPU will enter the idle routine
*
		LDD	#SwiIdle	; Force idle loop on return from breakpoint
					; processing
		STD	$07,X
		BRA	Inh1A		; Return all CPU registers to host
*
Ramend		EQU	*		; End
*
* END OF TALKER CODE ******************************************************************
