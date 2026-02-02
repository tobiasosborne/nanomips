; test_sb.asm - Test SB instruction (store byte)
; Tests: store low 8 bits of register to memory
.org 0x0000

    ; =========================================================================
    ; Setup base address
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000 (base address)
    NOP
    NOP
    NOP
    NOP

    ; Initialize memory area with known pattern (0x0000)
    ADD r1, r0, r0      ; r1 = 0
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 0
    NOP
    NOP
    NOP
    NOP
    SW r1, 2(r4)        ; mem[0x1002] = 0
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
    ; Test 1: Store byte at even address
    ; SB stores only low 8 bits
    ; =========================================================================
    ORI r1, r0, 42      ; r1 = 0x002A
    NOP
    NOP
    NOP
    NOP
    SB r1, 0(r4)        ; mem8[0x1000] = 0x2A
    NOP
    NOP
    NOP
    NOP

    ; Verify: load word back
    LW r2, 0(r4)        ; r2 should be 0x002A (little-endian: low byte at 0x1000)
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = verification
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Store byte at odd address
    ; =========================================================================
    ORI r1, r0, 55      ; r1 = 0x0037
    NOP
    NOP
    NOP
    NOP
    SB r1, 1(r4)        ; mem8[0x1001] = 0x37
    NOP
    NOP
    NOP
    NOP

    ; Verify: word at 0x1000 should now be 0x372A (low byte 0x2A, high byte 0x37)
    LW r2, 0(r4)        ; r2 = 0x372A
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 0x372A
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Store byte with upper bits in register (only low 8 stored)
    ; =========================================================================
    ADDI r1, r0, -1     ; r1 = 0xFFFF
    NOP
    NOP
    NOP
    NOP
    SB r1, 2(r4)        ; mem8[0x1002] = 0xFF (only low byte stored)
    NOP
    NOP
    NOP
    NOP

    ; Verify: word at 0x1002 should be 0x00FF
    LW r2, 2(r4)        ; r2 = 0x00FF (high byte unchanged from 0)
    NOP
    NOP
    NOP
    NOP
    SW r2, 10(r4)       ; mem[0x100A] = 0x00FF
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Store byte to high position of word
    ; =========================================================================
    ORI r1, r0, 0x12    ; r1 = 0x0012 - wait, 0x12 = 18 > 6 bits? No, 18 is fine
    NOP
    NOP
    NOP
    NOP
    SB r1, 3(r4)        ; mem8[0x1003] = 0x12
    NOP
    NOP
    NOP
    NOP

    ; Verify: word at 0x1002 should now be 0x12FF
    LW r2, 2(r4)        ; r2 = 0x12FF
    NOP
    NOP
    NOP
    NOP
    SW r2, 12(r4)       ; mem[0x100C] = 0x12FF
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Store zero byte
    ; =========================================================================
    ADD r1, r0, r0      ; r1 = 0
    NOP
    NOP
    NOP
    NOP
    SB r1, 4(r4)        ; mem8[0x1004] = 0x00
    NOP
    NOP
    NOP
    NOP

    LW r2, 4(r4)        ; r2 = 0x0000
    NOP
    NOP
    NOP
    NOP
    SW r2, 14(r4)       ; mem[0x100E] = 0x0000
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
