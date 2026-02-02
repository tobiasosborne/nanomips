; test_addi.asm - Test ADDI instruction (add immediate)
; Tests: positive immediate, negative immediate, zero extension
.org 0x0000

    ; =========================================================================
    ; Test 1: Positive immediate (r0 + 5 = 5)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 0 + 5 = 5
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
    SW r1, 0(r4)        ; mem[0x1000] = 5
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Add to existing value (5 + 10 = 15)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r1, 10     ; r2 = r1 + 10 = 15
    NOP
    NOP
    NOP
    NOP
    SW r2, 2(r4)        ; mem[0x1002] = 15
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Negative immediate (10 + (-3) = 7)
    ; Immediate -3 is sign-extended to 0xFFFD
    ; =========================================================================
    ADDI r1, r0, 10     ; r1 = 10
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r1, -3     ; r2 = 10 + (-3) = 7
    NOP
    NOP
    NOP
    NOP
    SW r2, 4(r4)        ; mem[0x1004] = 7
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Maximum positive immediate (31)
    ; =========================================================================
    ADDI r1, r0, 31     ; r1 = 31 (max 6-bit signed positive)
    NOP
    NOP
    NOP
    NOP
    SW r1, 6(r4)        ; mem[0x1006] = 31
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Maximum negative immediate (-32)
    ; =========================================================================
    ADDI r1, r0, -32    ; r1 = -32 = 0xFFE0 (min 6-bit signed)
    NOP
    NOP
    NOP
    NOP
    SW r1, 8(r4)        ; mem[0x1008] = 0xFFE0 (65504)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 6: Add zero immediate (no change)
    ; =========================================================================
    ADDI r1, r0, 25     ; r1 = 25
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r1, 0      ; r2 = r1 + 0 = 25
    NOP
    NOP
    NOP
    NOP
    SW r2, 10(r4)       ; mem[0x100A] = 25
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
