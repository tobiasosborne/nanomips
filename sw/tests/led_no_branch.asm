; LED Test - No branches at all
; Just sequential instructions, will cycle fast
.org 0x0000

    ; Setup GPIO
    LUI r4, 60              ; r4 = 0xF000
    NOP
    NOP
    NOP
    NOP
    ADDI r5, r0, 7          ; r5 = 7
    NOP
    NOP
    NOP
    NOP
    SW r5, 20(r4)           ; GPIO_DIR = 7

    ; RED
    ADDI r1, r0, 1
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; GREEN
    ADDI r1, r0, 2
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; BLUE
    ADDI r1, r0, 4
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; WHITE
    ADDI r1, r0, 7
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

done:
    ; Stay white forever (no jump)
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
    NOP
