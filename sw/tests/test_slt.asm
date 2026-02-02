; test_slt.asm - Test SLT instruction (signed comparison)
; Tests: positive < positive, negative < positive, edge cases
.org 0x0000

    ; =========================================================================
    ; Test 1: Small positive < Large positive (3 < 5)
    ; Result: 1
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 5      ; r2 = 5
    NOP
    NOP
    NOP
    NOP
    SLT r3, r1, r2      ; r3 = (3 < 5) ? 1 : 0 = 1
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
    SW r3, 0(r4)        ; mem[0x1000] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Large positive not < Small positive (5 < 3)
    ; Result: 0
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
    SLT r3, r1, r2      ; r3 = (5 < 3) ? 1 : 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Negative < Positive (-5 < 3) - SIGNED comparison
    ; -5 = 0xFFFB in 16-bit two's complement
    ; Result: 1
    ; =========================================================================
    ADDI r1, r0, -5     ; r1 = -5 (0xFFFB)
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 3      ; r2 = 3
    NOP
    NOP
    NOP
    NOP
    SLT r3, r1, r2      ; r3 = (-5 < 3) ? 1 : 0 = 1 (signed)
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)        ; mem[0x1004] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Equal values (5 < 5)
    ; Result: 0 (not strictly less than)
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
    SLT r3, r1, r2      ; r3 = (5 < 5) ? 1 : 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r3, 6(r4)        ; mem[0x1006] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Positive not < Negative (3 < -5) - SIGNED
    ; Result: 0 (3 is greater than -5 in signed)
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, -5     ; r2 = -5 (0xFFFB)
    NOP
    NOP
    NOP
    NOP
    SLT r3, r1, r2      ; r3 = (3 < -5) ? 1 : 0 = 0 (signed)
    NOP
    NOP
    NOP
    NOP
    SW r3, 8(r4)        ; mem[0x1008] = 0
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
