* Demonstration program to use with terminal window on the JBug11
* Monitor/Debugger for 68HC11 microcontroller units
*
* ASSEMBLY INSTRUCTIONS
*
* This program requires 10 (decimal) bytes of RAM.  The remainder
* can be placed in any (accessible) kind of memory.  The first
* ORG statement should be altered as necessary to point to 10
* free bytes of RAM, and the second ORG statement to wherever
* the program proper will reside. To run the program from JBug11
* issue the command G xxxx where xxxx is the address of the
* second ORG statement.
*
* Sending the character string: 'Exit' to the program will return
* control to the talker
*
* General equates
*
RegBase		EQU	$1000
SCCR2		EQU	$102D
oSCCR2		EQU	$2D	; offset to SCI control reg 2
oSCSR		EQU	$2E
oSCDR		EQU	$2F
SCSR		EQU	RegBase + oSCSR
SCDR		EQU	RegBase + oSCDR
*
* Place the character stacking buffer in RAM
*
		ORG	$0100		; Alter as necessary
*
Buffer		RMB	9		; Character stacking buffer
BufEnd		FCB	$00		; safety net null
*
* Place the body of the program in expansion RAM, EEPROM or wherever
*
		ORG	$8000		; Alter as necessary
*
* Write to SCCR2, all bits zero except TE and RE
* Note that the talker needs the 'Receive Interrupt Enable' bit,
* RIE, set so this will have to be re-enabled before returning
* to the talker.
*
		LDAB	#%00001100
		LDX	#RegBase
		STAB	oSCCR2,X
*
* Enter loop to wait for a character to be sent from the host
*
InSci		EQU	*
		LDAA	SCSR		; SCI Status Register
		ANDA	#%00100000	; RDRF mask
					; (recieve data register full)
		BEQ	InSci		; Loop back if no data
		LDAA	SCDR
*
* Echo it back to the host
*
		BSR	OutSci
*
* Add it to the top of the input character push-down stacking buffer
*
		JSR	Add2Buf
*
* Does the stack contain the word 'Hello'?
*
		LDX	#BufH		; Pass parameters. Target
		PSHX			;  location, then..
		LDX	#HelloStr	;  reference location
		PSHX
		BSR	Compare
		INS			; De-allocate parameter space
		INS
		INS
		INS
*
		BNE	ChkExit		; Branch if Z flag not set to
					;  check for 'Exit'
*
* Send the word 'world'
*
		LDX	#WorldStr
		JSR	SendStr
*
* Return to waiting for serial characters
*
		JMP	InSci
*
* Does the stack contain the word 'Exit'?
*
ChkExit		EQU	*
		LDX	#BufX		; Pass parameters
		PSHX
		LDX	#ExitStr
		PSHX
		BSR	Compare
		INS			; De-allocate parameter space
		INS
		INS
		INS
*
* If Z flag set, return to the talker (re-activate the RIE bit in SCCR2)
* otherwise loop back to wait for more
*
		BEQ	Talker
		JMP	InSci
*
* Return to talker. Setting the RIE (Receiver interrupt enable) bit in
* SCCR2 means that the talker can re-establish control
*
Talker		LDAA	SCCR2
		ORAA	#%00100000
		STAA	SCCR2		; Set RIE
Self		JMP	Self		; Enter an idle loop
*
* SUBROUTINES -----------------------------------------------------------
*
* String comparison routine.  Looks for the reference string at the
* top end of the character push-down stacking buffer
*
* [1] Look at char in buffer. Is it the null character? If yes, then
* comparison is valid, and the function returns with the Z flag set.
* Does it match the first char of the comparison string? No - then
* function returns with Z flag cleared, yes - increment character
* pointers and loop back to [1]
*
* This routine is also an example of parameter passing by use of the
* stack, as described in Motorola Application Note AN1064 by Gordon
* Doughman
*
* Input data: start adresses of buffer and comparison string, passed
* on stack
* All registers preserved except for CCR
* Return value: Z Flag: 1: Success, 0: Failure
*
Compare		EQU	*
		PSHA
		PSHX
		PSHY			; Save IY
		TSX			; Initialize stack frame pointers
		TSY
		LDY	9,X		; IY to point to BufStr
		LDX	7,X		; IX to point to CompStr
CLoop1		LDAA	0,X		; Fetch first byte of CompStr
		BEQ	CompOK		; Null byte terminates string
		CMPA	0,Y		; Do bytes compare?
		BNE	CompFail	; RTS without Z flag set
		INX
		INY
		BRA	CLoop1
CompOK		CLRA			; Set the Z flag
CompFail	PULY
		PULX
		PULA
		RTS			; 'Compare' ends
*
*
* Stacking buffer maintenance routine
*
* Adds a character to the right hand end of the buffer.
*
* Buffer is 9 bytes long, numbered from 0 to 8
* Characters are always added in position 8, after shuffling all the
* other characters one place to the left.
*
* On entry A holds character to add to the buffer
* No registers affected (IY not used)
*
Add2Buf		EQU	*
		PSHB
		PSHX
*
		PSHA
		LDAB	#8
		LDX	#Buffer
A2Bloop1	LDAA	1,X		; Shuffle bytes one place to
		STAA	0,X		;  the left
		INX
		DECB
		BNE	A2Bloop1
		PULA
*
		STAA	0,X		; store A to top of stack
		PULX
		PULB
		RTS			; 'Add2Buf' ends
*
* Routine to transmit a byte to the host
*
* On entry: A contains byte to send
* All registers preserved
*
OutSci		EQU	*
		PSHA			; Save A
OutSci1		LDAA	SCSR		; Loop until transmitter is
		BPL	OutSci1		;  empty
		PULA
		STAA	SCDR		; Send byte
		RTS			; 'OutSci' ends
*
* Routine to send a null-terminated string
*
* On entry: IX is a pointer to the start of the string
* A, B and IY preserved
*
SendStr		EQU	*
SendStr1	LDAA	0,X
		BEQ	SSDone		; Null char terminates
		BSR	OutSci
		INX
		BRA	SendStr1
SSDone		RTS			; 'SendStr' ends
*
* CONSTANTS ---------------------------------------------------------
*
HelloStr	FCC	"Hello"
HelloEnd	FCB	$00		; Terminating null
ExitStr		FCC	"Exit"
ExitEnd		FCB	$00
WorldStr	FCC	" world",$0D,$0A,$00
BufH		EQU	BufEnd - (HelloEnd - HelloStr)
BufX		EQU	BufEnd - (ExitEnd - ExitStr)
*

