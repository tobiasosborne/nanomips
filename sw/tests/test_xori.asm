; test_xori.asm - Test XORI instruction (XOR immediate)
; Tests: XOR with immediate, bit toggling
.org 0x0000

    ; =========================================================================
    ; Test 1: XOR to toggle bits
    ; 0b101010 XOR 0b111111 = 0b010101 (42 XOR 63 = 21)
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 42 = 0b00101010
    NOP
    NOP
    NOP
    NOP
    XORI r2, r1, 63     ; r2 = 42 XOR 63 = 21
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
    SW r2, 0(r4)        ; mem[0x1000] = 21
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: XOR with same value clears to zero
    ; 42 XOR 42 = 0
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 42
    NOP
    NOP
    NOP
    NOP
    XORI r2, r1, 42     ; r2 = 42 XOR 42 = 0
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
    ; Test 3: XOR with zero (no change)
    ; =========================================================================
    ORI r1, r0, 25      ; r1 = 25
    NOP
    NOP
    NOP
    NOP
    XORI r2, r1, 0      ; r2 = 25 XOR 0 = 25
    NOP
    NOP
    NOP
    NOP
    SW r2, 4(r4)        ; mem[0x1004] = 25
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: XOR partial bits
    ; 0b111100 XOR 0b001111 = 0b110011 (60 XOR 15 = 51)
    ; =========================================================================
    ORI r1, r0, 60      ; r1 = 60 = 0b00111100
    NOP
    NOP
    NOP
    NOP
    XORI r2, r1, 15     ; r2 = 60 XOR 15 = 51
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 51
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Double XOR restores original
    ; x XOR y XOR y = x
    ; =========================================================================
    ORI r1, r0, 33      ; r1 = 33
    NOP
    NOP
    NOP
    NOP
    XORI r2, r1, 17     ; r2 = 33 XOR 17 = 48
    NOP
    NOP
    NOP
    NOP
    XORI r3, r2, 17     ; r3 = 48 XOR 17 = 33 (original)
    NOP
    NOP
    NOP
    NOP
    SW r3, 8(r4)        ; mem[0x1008] = 33
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
