; test_ori.asm - Test ORI instruction (OR immediate)
; Tests: OR with immediate, setting bits
.org 0x0000

    ; =========================================================================
    ; Test 1: OR with zero register (load immediate)
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 0 OR 42 = 42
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
    SW r1, 0(r4)        ; mem[0x1000] = 42
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: OR to set bits (0b110000 OR 0b001111 = 0b111111 = 63)
    ; 48 OR 15 = 63
    ; =========================================================================
    ORI r1, r0, 48      ; r1 = 48 = 0b00110000
    NOP
    NOP
    NOP
    NOP
    ORI r2, r1, 15      ; r2 = 48 OR 15 = 63
    NOP
    NOP
    NOP
    NOP
    SW r2, 2(r4)        ; mem[0x1002] = 63
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: OR with all zeros (no change)
    ; =========================================================================
    ORI r1, r0, 25      ; r1 = 25
    NOP
    NOP
    NOP
    NOP
    ORI r2, r1, 0       ; r2 = 25 OR 0 = 25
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
    ; Test 4: OR overlapping bits (idempotent where bits match)
    ; 0b111111 OR 0b010101 = 0b111111 = 63
    ; =========================================================================
    ORI r1, r0, 63      ; r1 = 63 = 0b00111111
    NOP
    NOP
    NOP
    NOP
    ORI r2, r1, 21      ; r2 = 63 OR 21 = 63
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 63
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Build larger value with LUI + ORI
    ; LUI loads upper 6 bits, ORI adds lower 6 bits
    ; LUI r1, 4 = 0x1000, ORI r1, r1, 8 = 0x1008
    ; =========================================================================
    LUI r1, 4           ; r1 = 0x1000
    NOP
    NOP
    NOP
    NOP
    ORI r2, r1, 8       ; r2 = 0x1000 OR 0x0008 = 0x1008
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 0x1008
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
