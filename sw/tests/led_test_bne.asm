; Test BNE instruction
; Counts down from 3 to 0, showing red->green->blue->white
.org 0x0000

    ; Setup GPIO
    LUI r4, 60
    NOP
    NOP
    NOP
    NOP
    ADDI r5, r0, 7
    NOP
    NOP
    NOP
    NOP
    SW r5, 20(r4)           ; GPIO_DIR = 7

    ; Counter r2 = 3
    ADDI r2, r0, 3
    NOP
    NOP
    NOP
    NOP

loop:
    ; Display counter value as LED color
    SW r2, 16(r4)           ; GPIO_OUT = r2
    NOP
    NOP
    NOP
    NOP

    ; Decrement counter
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP

    ; Branch if r2 != 0
    BNE r2, r0, loop
    NOP

    ; If we get here, show white (7) and stay
    ADDI r1, r0, 7
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

done:
    J done
    NOP
