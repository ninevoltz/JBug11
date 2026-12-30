* Sample Macro library file
*
* Addresses, etc. suit an A or E series chip with expansion memory from $8000
* Addresses would need adjusting for a single-chip system
*
DEFM MACRO1		{Macro to process an S19 file}
BEGIN
	LD "[JBug11]\Samples\Looptest_8000.rec"
	L 8000 +30
	U6   8000
END

DEFM MACRO2		{Trace testing macro}
BEGIN
	F 8000 +3F 01
	LD "[JBug11]\Samples\Looptest_8000.rec"
	L 8000 +3F
	T 8000		{Trace}
	T		;   NOTE: comments may also begin
	T		//  with a semicolon or 2 slashes
	S
	L 8000 +3F
END

DEFM MACRO3 @0
BEGIN
	LD @0		; (LD %0 would do the same thing)
END

DEFM MACRO4
BEGIN
	MACRO3 "[JBug11]\Samples\Looptest_8000.rec"
END