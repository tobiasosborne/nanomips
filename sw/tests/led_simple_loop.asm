; Simple LED Loop - No subroutines (JAL/JR)
; Just cycles through colors with inline delay
.org 0x0000

start:
    ; Setup GPIO
    LUI r4, 60              ; r4 = 0xF000
    NOP
    NOP
    NOP
    NOP
    ADDI r5, r0, 7          ; r5 = 7 (direction bits)
    NOP
    NOP
    NOP
    NOP
    SW r5, 20(r4)           ; GPIO_DIR = 0xF014

main_loop:
    ; RED
    ADDI r1, r0, 1
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; Inline delay
    LUI r2, 4               ; outer counter
    NOP
    NOP
    NOP
    NOP
delay1:
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, delay1
    NOP

    ; GREEN
    ADDI r1, r0, 2
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; Inline delay
    LUI r2, 4
    NOP
    NOP
    NOP
    NOP
delay2:
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, delay2
    NOP

    ; BLUE
    ADDI r1, r0, 4
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; Inline delay
    LUI r2, 4
    NOP
    NOP
    NOP
    NOP
delay3:
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, delay3
    NOP

    ; Loop back
    J main_loop
    NOP
