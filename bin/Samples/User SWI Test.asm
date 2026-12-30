* Test program for various aspects of JBug11
*
* 1.	for SWI's built into user code
*
swi_jmp		EQU	$00F5
*
		ORG	swi_jmp
		FDB	swi_srv
*
SWI		ORG	$8000
		LDS	#$01FF		; Reload the stack pointer
		CLR	Check1		; Clear the three test locations
		CLR	Check2
		CLR	Check3
		NOP
		INC	Check1		; At least we've been here!
		NOP
		SWI			; User-placed SWI !
*
S1		NOP
		INC	Check3		; At last we've got here
		NOP
Self		JMP	Self		; program ends
*
swi_srv		EQU	*
		NOP
*		BSR	Dly
T1		TPA
		STAA	CCRLoc
		INC	Check2		; We've passed here
		NOP
* Self2		JMP	Self2
*		NOP
		RTI
*
Dly		EQU	*
		PSHY
		LDY	#2
Dly1		DEY
		BNE	Dly1
		PULY
		RTS
*
LongDly		EQU	*
		PSHY
		LDY	#2000
Ldy1		BSR	Dly
		DEY
		BNE	Ldy1
		PULY
		RTS
*
Check1		FCB	0
Check2		FCB	0
Check3		FCB	0
CCRLoc		FCB	0
*
		END
