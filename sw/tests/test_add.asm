; test_add.asm - Test ADD instruction
; Tests: positive + positive, negative values, overflow wrapping
.org 0x0000

    ; =========================================================================
    ; Test 1: Positive + Positive (5 + 3 = 8)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 3      ; r2 = 3
    NOP
    NOP
    NOP
    NOP
    ADD r3, r1, r2      ; r3 = r1 + r2 = 8
    NOP
    NOP
    NOP
    NOP

    ; Store result 1 at 0x1000
    LUI r4, 4           ; r4 = 0x1000
    NOP
    NOP
    NOP
    NOP
    SW r3, 0(r4)        ; mem[0x1000] = 8
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Positive + Negative (10 + (-3) = 7)
    ; Use ADDI with negative immediate to load negative value
    ; =========================================================================
    ADDI r1, r0, 10     ; r1 = 10
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, -3     ; r2 = -3 (0xFFFD in 16-bit)
    NOP
    NOP
    NOP
    NOP
    ADD r3, r1, r2      ; r3 = 10 + (-3) = 7
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 7
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Overflow wrapping (0x7C3F + 1 = 0x7C40)
    ; Testing addition near upper range
    ; =========================================================================
    LUI r1, 31          ; r1 = 0x7C00 (bits 15:10 = 31)
    NOP
    NOP
    NOP
    NOP
    ORI r1, r1, 63      ; r1 = 0x7C3F
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 1      ; r2 = 1
    NOP
    NOP
    NOP
    NOP
    ADD r3, r1, r2      ; r3 = 0x7C3F + 1 = 0x7C40
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)        ; mem[0x1004] = 0x7C40
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Add with zero register (verify r0 = 0)
    ; Use 25 which is within range [-32, 31]
    ; =========================================================================
    ADDI r1, r0, 25     ; r1 = 25
    NOP
    NOP
    NOP
    NOP
    ADD r3, r1, r0      ; r3 = 25 + 0 = 25
    NOP
    NOP
    NOP
    NOP
    SW r3, 6(r4)        ; mem[0x1006] = 25
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
