* Looptest.asm
*
* Looping program to demonstrate tracing, etc. on JBug11
*
* Program counts the number of negative elements (msb set) in a list of 10 elements
* When the program has finished running, 'Counter' should contain $04
*
* The 'Delay' subroutine is present only to demonstrate tracing and stepping
* over subroutines
*
* This program may be assembled to reside in virtually any type of memory. Only a
* single RAM byte ( the 'Counter' varaiable) is required, this is located at $00C0
* which is usually unoccupied by talker code
*
* Alter the following equate to assemble at a different origin:
*
Main		EQU	$0000		; Alter to suit memory availability
*
Counter		EQU	$00C0		; can be anywhere safe in RAM
					; (not within a talker!)
*
		ORG	Main
Start		CLR	Counter
*
		LDX	#Data		; point to start of data
		LDAB	#(EndData - Data)	; 10 elements
Loop1		LDAA	$00,X
		INX
		BPL	Continue	; if +ve, skip counter increment
		INC	Counter
Continue	DECB
		BNE	Loop1
*
		BSR	Delay
*
Finish		JMP	Finish		; endless loop to terminate
*
Data		FCB	$06,$68,$F2,$87,$30,$59,$2A,$8B,$7F,$80
EndData		EQU	*
*
		NOP
*
Delay		EQU	*
		LDY	#3
Dly1		NOP
		DEY
		BNE	Dly1
		RTS
*
Finish2		NOP			; program should never get here
		JMP	Finish2
*
		END
