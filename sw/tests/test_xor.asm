; test_xor.asm - Test XOR instruction (bitwise exclusive OR)
; Tests: XOR patterns, toggle bits, self-XOR
.org 0x0000

    ; =========================================================================
    ; Test 1: XOR non-overlapping bits
    ; 0b101010 (42) XOR 0b010101 (21) = 0b111111 (63)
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
    XOR r3, r1, r2      ; r3 = 0x002A XOR 0x0015 = 0x003F (63)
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
    SW r3, 0(r4)        ; mem[0x1000] = 0x003F (63)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: XOR overlapping bits (toggles where both are 1)
    ; 0b00111100 (60) XOR 0b00001111 (15) = 0b00110011 (51)
    ; =========================================================================
    ORI r1, r0, 60      ; r1 = 0x003C = 0b00111100
    NOP
    NOP
    NOP
    NOP
    ORI r2, r0, 15      ; r2 = 0x000F = 0b00001111
    NOP
    NOP
    NOP
    NOP
    XOR r3, r1, r2      ; r3 = 0x003C XOR 0x000F = 0x0033 (51)
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 0x0033 (51)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: XOR with zero (anything XOR 0 = itself)
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 42
    NOP
    NOP
    NOP
    NOP
    XOR r3, r1, r0      ; r3 = 42 XOR 0 = 42
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)        ; mem[0x1004] = 42
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: XOR same values (x XOR x = 0)
    ; =========================================================================
    ORI r1, r0, 55      ; r1 = 55
    NOP
    NOP
    NOP
    NOP
    XOR r3, r1, r1      ; r3 = 55 XOR 55 = 0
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
