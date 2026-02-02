; Simplest GPIO Test - LED ON
; This is the absolute minimum to turn on the LED
; Uses NOP padding to ensure correctness regardless of hazard unit
.org 0x0000

    ; Load base address 0xF000 into r1
    LUI r1, 60          ; r1 = 0xF000
    NOP
    NOP
    NOP
    NOP

    ; Load value 7 into r2 (bits 0,1,2 = R,G,B)
    ADDI r2, r0, 7      ; r2 = 7
    NOP
    NOP
    NOP
    NOP

    ; Set GPIO direction (make pins 0-2 outputs)
    ; GPIO_DIR is at 0xF014 = 0xF000 + 20
    SW r2, 20(r1)       ; GPIO_DIR = 7
    NOP
    NOP
    NOP
    NOP

    ; Turn on all LEDs
    ; GPIO_OUT is at 0xF010 = 0xF000 + 16
    SW r2, 16(r1)       ; GPIO_OUT = 7

done:
    ; Infinite loop - LED stays on forever
    J done
    NOP
