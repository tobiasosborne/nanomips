; test_slti.asm - Test SLTI instruction (set less than immediate signed)
; Tests: signed comparison with immediate
.org 0x0000

    ; =========================================================================
    ; Test 1: Positive < Larger positive immediate (3 < 5)
    ; Result: 1
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    SLTI r2, r1, 5      ; r2 = (3 < 5) ? 1 : 0 = 1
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
    SW r2, 0(r4)        ; mem[0x1000] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Positive not < Smaller positive immediate (5 < 3)
    ; Result: 0
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    SLTI r2, r1, 3      ; r2 = (5 < 3) ? 1 : 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r2, 2(r4)        ; mem[0x1002] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Negative < Positive immediate (-5 < 3)
    ; Result: 1 (signed comparison)
    ; =========================================================================
    ADDI r1, r0, -5     ; r1 = -5 (0xFFFB)
    NOP
    NOP
    NOP
    NOP
    SLTI r2, r1, 3      ; r2 = (-5 < 3) ? 1 : 0 = 1
    NOP
    NOP
    NOP
    NOP
    SW r2, 4(r4)        ; mem[0x1004] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Positive < Negative immediate (3 < -1)
    ; Result: 0 (3 is not less than -1)
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    SLTI r2, r1, -1     ; r2 = (3 < -1) ? 1 : 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Equal values (5 < 5)
    ; Result: 0 (not strictly less than)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    SLTI r2, r1, 5      ; r2 = (5 < 5) ? 1 : 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 6: Zero < Positive immediate (0 < 1)
    ; Result: 1
    ; =========================================================================
    SLTI r2, r0, 1      ; r2 = (0 < 1) ? 1 : 0 = 1
    NOP
    NOP
    NOP
    NOP
    SW r2, 10(r4)       ; mem[0x100A] = 1
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
