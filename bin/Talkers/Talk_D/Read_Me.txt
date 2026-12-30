MC68HC11D TYPE TALKERS 

Notes particularly for users of the Technological Arts
MicroStamp11 boards, but also generally applicable to
other boards supporting the 'D' type MCU. The talkers
and map file distributed with JBug11, written for
these boards, are identified by ..._MS11 in the file
name.

******************************************************

1. 'D' type chips have very little on-chip static RAM
(only 192 bytes). For JBug11 to be fully operational
needs more RAM than this, so part of the talker has to
be located in external (expansion) memory.

2. The TA MicroStamp11 board, in its simplest form, is
provided with external, self-timing, byte-writeable
EEPROM from $E000 to $FFFF. This kind of memory behaves
much like RAM, with the advantage of retaining its data
when the power is turned off.

3. The talker is divided into two parts, part 1 resides
in RAM, from $0040 to $00FF, and part 2 is located in
external memory (EEPROM on the MS11). As written, the 
part 2 talker is located between $FF00 and $FF3F, but
the talkers may be altered and re-assembled to suit any
address in external memory - see the talker source
files for comments, the help topic on 'Talkers' and the
JBug11 manual.

4. Source files for generic Part 1 and 2 talkers are
provided, named Talk1_D.asm and Talk2_D.asm. These will
need re-assembling to suit your memory architecture.

5. The EPROM on the windowed part MC68HC711D3 may be 
programmed using the talker 'Talk_711D3.BOO' and the
overlay 'Ovly_Eprom_711D3.s19'. This overlay is supplied
suitable for an MCU running off an 8 MHz crystal. If
another frequency is used, the overlay should be re-
assembled with a different time delay.

6. For the MicroStamp11, Part 1 and 2 talkers have been
pre-written as Talk1_D_MS11 and Talk2_D_MS11 and these
have been assembled to Talk1_D_MS11.BOO and
Talk2_D_MS11.rec. Because the external EEPROM memory
supplied with the MicroStamp11 is slow to write,
a delay is incorporated in the Part 1 talker to allow
the EEPROM self-timed write cycle to complete. This
delay makes use of the DATA\ polling feature, so is
always the minimum possible, and is independent of the
crystal frequency.


Setup for the MicroStamp11
--------------------------

1. On the main menu, click 'File' and
then 'New Project...'. The Settings dialog will open at
the 'General' tab.

2. Select the D0 type MCU from the drop-down list. Click
the button 'Use Defaults for this MCU'. All other check
boxes on this tab may be ignored at this stage.

3. Move to the 'COM Port' tab in Settings.
   1. Select the COM port to which you connected your
      target board.
   2. The default baud rates are suitable for an 8 MHz
      crystal on the target board. If you have a 9.8304
      MHz crystal, use the following rates:
         Talker upload : 9600
         Communication : 11520

4. On the 'Talkers' tab:
   1. Select 'Use RAM-resident talker'
   2. In the 'Talker' box, select the file: Talk1_D_MS11.BOO
   3. In the 'Map File' box, select the file: Talk_D_MS11.map
   4. MOST IMPORTANT:  tick the box 'Wait for echo on 
      write'.
      
5. On the 'Memory' tab, enter the ranges of external
memory appropriate to your board in the 'External RAM'
box

6. Close the Settings dialog by clicking 'OK'.

7. Press the reset switch on the target board. The Part 1
talker should load to the MCU, and a listing of the talker
will appear in the output window

8. To access external (expansion) memory, the MCU must now
be placed in 'Special Test Mode'. Give the command:

R HPRIO=E5

9. The Part 2 talker will occupy external memory that
overlaps internal ROM. To disable this internal ROM, give
the command:

R CONFIG=04

10. Now the Part 2 talker may loaded. Click the 'Load S19
file to MCU memory' speedbutton, and navigate to the JBug11
installation folder, subfolder '\Takers' and select the
file: 'Talk2_D_MS11.rec'.

11. If all is well, this file should now be loaded to the
MCU. As this part of the talker is now in EEPROM, there is
no need to load it each time you start up, or reset the 
MCU. However, every time the MCU is reset, you will have
to issue the two commands in items 8 and 9 above.This
process may be automated by adding the lines:

R HPRIO=E5
R CONFIG=04

to the boot script memo edit on the 'Settings>Macros' tab

------------------------ END -------------------------
