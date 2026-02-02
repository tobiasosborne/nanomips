; test_lui.asm - Test LUI instruction (load upper immediate)
; LUI rd, imm6 places imm6 in bits [15:10], clearing bits [9:0]
.org 0x0000

    ; =========================================================================
    ; Test 1: LUI with 1 (bit 10 set)
    ; LUI r1, 1 => r1 = 0x0400 (1 << 10 = 1024)
    ; =========================================================================
    LUI r1, 1           ; r1 = 0x0400 = 1024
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
    SW r1, 0(r4)        ; mem[0x1000] = 0x0400 (1024)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: LUI with max value (63 = 0x3F)
    ; LUI r1, 63 => r1 = 0xFC00 (63 << 10)
    ; =========================================================================
    LUI r1, 63          ; r1 = 0xFC00 (64512)
    NOP
    NOP
    NOP
    NOP
    SW r1, 2(r4)        ; mem[0x1002] = 0xFC00
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: LUI with zero
    ; LUI r1, 0 => r1 = 0x0000
    ; =========================================================================
    LUI r1, 0           ; r1 = 0x0000
    NOP
    NOP
    NOP
    NOP
    SW r1, 4(r4)        ; mem[0x1004] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: LUI followed by ORI to construct 16-bit value
    ; Construct 0x1008: LUI 4 = 0x1000, ORI 8 = 0x1008
    ; =========================================================================
    LUI r1, 4           ; r1 = 0x1000
    NOP
    NOP
    NOP
    NOP
    ORI r2, r1, 8       ; r2 = 0x1000 | 0x0008 = 0x1008
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 0x1008
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: LUI with value 32 (0x20)
    ; LUI r1, 32 => r1 = 0x8000 (32768, sign bit set)
    ; =========================================================================
    LUI r1, 32          ; r1 = 0x8000 (32768, -32768 signed)
    NOP
    NOP
    NOP
    NOP
    SW r1, 8(r4)        ; mem[0x1008] = 0x8000
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 6: LUI overwrites previous value
    ; =========================================================================
    ORI r1, r0, 63      ; r1 = 0x003F
    NOP
    NOP
    NOP
    NOP
    LUI r1, 8           ; r1 = 0x2000 (overwrites, clears low bits)
    NOP
    NOP
    NOP
    NOP
    SW r1, 10(r4)       ; mem[0x100A] = 0x2000
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
