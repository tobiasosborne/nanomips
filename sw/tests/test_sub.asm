; test_sub.asm - Test SUB instruction
; Tests: positive - positive, underflow (negative result), zero result
.org 0x0000

    ; =========================================================================
    ; Test 1: Positive - Smaller Positive (8 - 3 = 5)
    ; =========================================================================
    ADDI r1, r0, 8      ; r1 = 8
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 3      ; r2 = 3
    NOP
    NOP
    NOP
    NOP
    SUB r3, r1, r2      ; r3 = r1 - r2 = 5
    NOP
    NOP
    NOP
    NOP

    ; Store result at 0x1000
    LUI r4, 4           ; r4 = 0x1000
    NOP
    NOP
    NOP
    NOP
    SW r3, 0(r4)        ; mem[0x1000] = 5
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Positive - Larger Positive (3 - 8 = -5 = 0xFFFB)
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 8      ; r2 = 8
    NOP
    NOP
    NOP
    NOP
    SUB r3, r1, r2      ; r3 = 3 - 8 = -5 (0xFFFB)
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 0xFFFB
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Same values (5 - 5 = 0)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 5      ; r2 = 5
    NOP
    NOP
    NOP
    NOP
    SUB r3, r1, r2      ; r3 = 5 - 5 = 0
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)        ; mem[0x1004] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Subtract from zero (0 - 5 = -5, using SUB r3, r0, r2)
    ; =========================================================================
    ADDI r2, r0, 5      ; r2 = 5
    NOP
    NOP
    NOP
    NOP
    SUB r3, r0, r2      ; r3 = 0 - 5 = -5 (0xFFFB)
    NOP
    NOP
    NOP
    NOP
    SW r3, 6(r4)        ; mem[0x1006] = 0xFFFB
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
