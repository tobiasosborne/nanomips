; test_andi.asm - Test ANDI instruction (AND immediate)
; Tests: AND with immediate, masking low bits
.org 0x0000

    ; =========================================================================
    ; Test 1: AND all ones with mask (0x3F AND 0x3F = 0x3F)
    ; =========================================================================
    ORI r1, r0, 63      ; r1 = 0x003F = 0b00111111
    NOP
    NOP
    NOP
    NOP
    ANDI r2, r1, 63     ; r2 = 0x3F AND 0x3F = 0x3F (63)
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
    SW r2, 0(r4)        ; mem[0x1000] = 63
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Mask to extract low 3 bits (0x3F AND 0x07 = 0x07)
    ; 0b111111 AND 0b000111 = 0b000111 = 7
    ; =========================================================================
    ORI r1, r0, 63      ; r1 = 0x003F = 0b00111111
    NOP
    NOP
    NOP
    NOP
    ANDI r2, r1, 7      ; r2 = 0x3F AND 0x07 = 0x07 (7)
    NOP
    NOP
    NOP
    NOP
    SW r2, 2(r4)        ; mem[0x1002] = 7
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
    ANDI r2, r1, 0      ; r2 = 42 AND 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r2, 4(r4)        ; mem[0x1004] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Partial mask (0b101010 AND 0b001111 = 0b001010 = 10)
    ; 42 AND 15 = 10
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 42 = 0b00101010
    NOP
    NOP
    NOP
    NOP
    ANDI r2, r1, 15     ; r2 = 42 AND 15 = 10
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 10
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Immediate is zero-extended (no negative immediates for ANDI)
    ; Test with max immediate = 63
    ; =========================================================================
    ADDI r1, r0, -1     ; r1 = 0xFFFF (all ones)
    NOP
    NOP
    NOP
    NOP
    ANDI r2, r1, 63     ; r2 = 0xFFFF AND 0x003F = 0x003F (63)
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 63
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
