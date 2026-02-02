; test_sw.asm - Test SW instruction (store word)
; Tests: store to memory with various offsets
.org 0x0000

    ; =========================================================================
    ; Setup base address
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000 (base address)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: Store with zero offset
    ; =========================================================================
    ADDI r1, r0, 11     ; r1 = 11
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 11
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Store with positive offset
    ; =========================================================================
    ADDI r1, r0, 22     ; r1 = 22
    NOP
    NOP
    NOP
    NOP
    SW r1, 2(r4)        ; mem[0x1002] = 22
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Store max positive 6-bit value
    ; =========================================================================
    ADDI r1, r0, 31     ; r1 = 31 (max positive 6-bit signed)
    NOP
    NOP
    NOP
    NOP
    SW r1, 4(r4)        ; mem[0x1004] = 31
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Store negative value
    ; =========================================================================
    ADDI r1, r0, -1     ; r1 = -1 = 0xFFFF
    NOP
    NOP
    NOP
    NOP
    SW r1, 6(r4)        ; mem[0x1006] = 0xFFFF
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Store to different base register
    ; =========================================================================
    ADDI r5, r4, 8      ; r5 = 0x1008
    NOP
    NOP
    NOP
    NOP
    ADDI r1, r0, 15     ; r1 = 15
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r5)        ; mem[0x1008] = 15
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 6: Store with base + offset
    ; =========================================================================
    ADDI r1, r0, 30     ; r1 = 30
    NOP
    NOP
    NOP
    NOP
    SW r1, 2(r5)        ; mem[0x100A] = 30 (base 0x1008 + offset 2)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 7: Overwrite a location
    ; =========================================================================
    ADDI r1, r0, 25     ; r1 = 25
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 25 (overwrites 11)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Verification: Load back and check
    ; =========================================================================
    LW r2, 0(r4)        ; r2 = mem[0x1000] = 25
    NOP
    NOP
    NOP
    NOP
    SW r2, 12(r4)       ; mem[0x100C] = 25 (verification copy)
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
