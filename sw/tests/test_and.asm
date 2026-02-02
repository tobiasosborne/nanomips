; test_and.asm - Test AND instruction (bitwise)
; Tests: AND patterns, masking, zero result
.org 0x0000

    ; =========================================================================
    ; Test 1: AND with all ones mask
    ; 0x00FF AND 0x00FF = 0x00FF
    ; =========================================================================
    ORI r1, r0, 63      ; r1 = 0x003F (6-bit max)
    NOP
    NOP
    NOP
    NOP
    ORI r2, r0, 63      ; r2 = 0x003F
    NOP
    NOP
    NOP
    NOP
    AND r3, r1, r2      ; r3 = 0x003F AND 0x003F = 0x003F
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
    SW r3, 0(r4)        ; mem[0x1000] = 0x003F
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: AND with partial overlap
    ; 0x0F0F AND 0x00FF = 0x000F (if we could construct these)
    ; Using: 0x003F AND 0x0015 (0b111111 AND 0b010101 = 0b010101)
    ; =========================================================================
    ORI r1, r0, 63      ; r1 = 0x003F = 0b00111111
    NOP
    NOP
    NOP
    NOP
    ORI r2, r0, 21      ; r2 = 0x0015 = 0b00010101
    NOP
    NOP
    NOP
    NOP
    AND r3, r1, r2      ; r3 = 0x003F AND 0x0015 = 0x0015
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 0x0015 (21)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: AND with zero (anything AND 0 = 0)
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 42
    NOP
    NOP
    NOP
    NOP
    AND r3, r1, r0      ; r3 = 42 AND 0 = 0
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
    ; Test 4: AND non-overlapping bits
    ; 0b101010 (42) AND 0b010101 (21) = 0
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 0x002A = 0b00101010
    NOP
    NOP
    NOP
    NOP
    ORI r2, r0, 21      ; r2 = 0x0015 = 0b00010101
    NOP
    NOP
    NOP
    NOP
    AND r3, r1, r2      ; r3 = 0x002A AND 0x0015 = 0
    NOP
    NOP
    NOP
    NOP
    SW r3, 6(r4)        ; mem[0x1006] = 0
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
