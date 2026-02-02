; Test: Red, delay with BNE, then Green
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

    ; RED
    ADDI r1, r0, 1
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

    ; Delay loop (count down from 3)
    ADDI r2, r0, 3
    NOP
    NOP
    NOP
    NOP
delay:
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, delay
    NOP

    ; GREEN (should get here after delay)
    ADDI r1, r0, 2
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)

done:
    J done
    NOP
