; Test J instruction only
; Should show red forever (loops back)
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

loop:
    ; RED
    ADDI r1, r0, 1
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; Jump back to loop (should stay red)
    J loop
    NOP
