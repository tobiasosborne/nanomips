; LED Cycle Test - with NOP padding for hazards
.org 0x0000

start:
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
    ADDI r1, r0, 1          ; Red
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)           ; GPIO_OUT
    JAL delay
    NOP

    ADDI r1, r0, 2          ; Green
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)
    JAL delay
    NOP

    ADDI r1, r0, 4          ; Blue
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)
    JAL delay
    NOP

    ADDI r1, r0, 7          ; White
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)
    JAL delay
    NOP

    ADDI r1, r0, 0          ; Off
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r4)
    JAL delay
    NOP

    J main_loop
    NOP

delay:
    LUI r2, 1               ; ~1024 outer loops
    NOP
    NOP
    NOP
    NOP
delay_outer:
    ADDI r3, r0, 31
    NOP
    NOP
    NOP
    NOP
delay_inner:
    ADDI r3, r3, -1
    NOP
    NOP
    NOP
    NOP
    BNE r3, r0, delay_inner
    NOP

    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, delay_outer
    NOP

    JR r7
    NOP
