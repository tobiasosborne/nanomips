; Debug test: Cycle R -> G -> B with visible delays
; Each color should be visible for ~0.3 seconds at 12MHz
; This tests BNE loop and color mapping
.org 0x0000

    ; Setup: r7 = GPIO base 0xF000
    LUI r7, 60              ; r7 = 0xF000
    NOP
    NOP
    NOP
    NOP

    ; Set GPIO direction (bits 0-2 as outputs)
    ADDI r1, r0, 7          ; r1 = 7 (0b111)
    NOP
    NOP
    NOP
    NOP
    SW r1, 20(r7)           ; GPIO_DIR = 7

main_loop:
    ; === RED (bit 0) ===
    ADDI r1, r0, 1          ; r1 = 1
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r7)           ; GPIO_OUT = 1 (red)

    ; Delay ~0.3s: 12MHz / 4 cycles per iter = 3M iters
    ; Use LUI for counter: LUI r2, 32 = 32768
    LUI r2, 32              ; r2 = 32768
    NOP
    NOP
    NOP
    NOP
red_delay:
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, red_delay
    NOP

    ; === GREEN (bit 1) ===
    ADDI r1, r0, 2          ; r1 = 2
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r7)           ; GPIO_OUT = 2 (green)

    LUI r2, 32              ; r2 = 32768
    NOP
    NOP
    NOP
    NOP
green_delay:
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, green_delay
    NOP

    ; === BLUE (bit 2) ===
    ADDI r1, r0, 4          ; r1 = 4
    NOP
    NOP
    NOP
    NOP
    SW r1, 16(r7)           ; GPIO_OUT = 4 (blue)

    LUI r2, 32              ; r2 = 32768
    NOP
    NOP
    NOP
    NOP
blue_delay:
    ADDI r2, r2, -1
    NOP
    NOP
    NOP
    NOP
    BNE r2, r0, blue_delay
    NOP

    ; Loop back to red
    J main_loop
    NOP
