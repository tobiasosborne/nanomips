; test_sltu.asm - Test SLTU instruction (unsigned comparison)
; Tests: unsigned comparisons, especially negative values treated as large positives
.org 0x0000

    ; =========================================================================
    ; Test 1: Small < Large unsigned (3 < 5)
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
    SLTU r3, r1, r2     ; r3 = (3 <u 5) ? 1 : 0 = 1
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
    ; Test 2: Large not < Small unsigned (5 < 3)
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
    SLTU r3, r1, r2     ; r3 = (5 <u 3) ? 1 : 0 = 0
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
    ; Test 3: Positive < "Negative" (3 < 0xFFFB) - UNSIGNED comparison
    ; -5 = 0xFFFB = 65531 unsigned, which is > 3
    ; Result: 1 (3 < 65531 unsigned)
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, -5     ; r2 = -5 = 0xFFFB = 65531 unsigned
    NOP
    NOP
    NOP
    NOP
    SLTU r3, r1, r2     ; r3 = (3 <u 65531) ? 1 : 0 = 1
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
    ; Test 4: "Negative" not < Positive (0xFFFB < 3) - UNSIGNED
    ; Result: 0 (65531 is not < 3)
    ; =========================================================================
    ADDI r1, r0, -5     ; r1 = -5 = 0xFFFB = 65531 unsigned
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 3      ; r2 = 3
    NOP
    NOP
    NOP
    NOP
    SLTU r3, r1, r2     ; r3 = (65531 <u 3) ? 1 : 0 = 0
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
    ; Test 5: Zero < anything (0 < 1)
    ; Result: 1
    ; =========================================================================
    ADDI r2, r0, 1      ; r2 = 1
    NOP
    NOP
    NOP
    NOP
    SLTU r3, r0, r2     ; r3 = (0 <u 1) ? 1 : 0 = 1
    NOP
    NOP
    NOP
    NOP
    SW r3, 8(r4)        ; mem[0x1008] = 1
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
