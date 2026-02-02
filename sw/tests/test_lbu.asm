; test_lbu.asm - Test LBU instruction (load byte unsigned)
; Tests: load byte with zero extension (no sign extension)
.org 0x0000

    ; =========================================================================
    ; Setup: Store test patterns
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000 (base address)
    NOP
    NOP
    NOP
    NOP

    ; Store word 0x0015 at 0x1000
    ; Address 0x1000 = 0x15 (low byte = 21)
    ; Address 0x1001 = 0x00 (high byte)
    ORI r1, r0, 21      ; r1 = 0x0015
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 0x0015
    NOP
    NOP
    NOP
    NOP

    ; Store word 0xFFFC at 0x1002 (negative value)
    ; Address 0x1002 = 0xFC (252 unsigned, -4 signed)
    ; Address 0x1003 = 0xFF (255 unsigned, -1 signed)
    ADDI r1, r0, -4     ; r1 = 0xFFFC
    NOP
    NOP
    NOP
    NOP
    SW r1, 2(r4)        ; mem[0x1002] = 0xFFFC
    NOP
    NOP
    NOP
    NOP

    ; Store 0x003F at 0x1004
    ORI r1, r0, 63      ; r1 = 0x003F
    NOP
    NOP
    NOP
    NOP
    SW r1, 4(r4)        ; mem[0x1004] = 0x003F
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: Load positive byte
    ; LBU from 0x1000 should get 0x15, zero-extend to 0x0015
    ; =========================================================================
    LBU r2, 0(r4)       ; r2 = zero_ext(mem8[0x1000]) = 0x0015 (21)
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 0x0015 (21)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Load zero byte
    ; LBU from 0x1001 should get 0x00
    ; =========================================================================
    LBU r2, 1(r4)       ; r2 = zero_ext(mem8[0x1001]) = 0x0000
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 0x0000
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Load "negative" byte - KEY DIFFERENCE from LB
    ; LBU from 0x1002 should get 0xFC (252)
    ; Zero-extended to 16 bits: 0x00FC (NOT 0xFFFC like LB would give)
    ; =========================================================================
    LBU r2, 2(r4)       ; r2 = zero_ext(mem8[0x1002]) = 0x00FC (252)
    NOP
    NOP
    NOP
    NOP
    SW r2, 10(r4)       ; mem[0x100A] = 0x00FC (252)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Load high byte 0xFF - zero-extended
    ; LBU from 0x1003 should get 0xFF
    ; Zero-extended: 0x00FF (255) - NOT 0xFFFF like LB
    ; =========================================================================
    LBU r2, 3(r4)       ; r2 = zero_ext(mem8[0x1003]) = 0x00FF (255)
    NOP
    NOP
    NOP
    NOP
    SW r2, 12(r4)       ; mem[0x100C] = 0x00FF (255)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Load byte 0x3F (63) - same as LB since positive
    ; =========================================================================
    LBU r2, 4(r4)       ; r2 = zero_ext(mem8[0x1004]) = 0x003F (63)
    NOP
    NOP
    NOP
    NOP
    SW r2, 14(r4)       ; mem[0x100E] = 0x003F (63)
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
