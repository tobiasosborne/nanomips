; test_lw.asm - Test LW instruction (load word)
; Tests: load from memory with various offsets
.org 0x0000

    ; =========================================================================
    ; Setup: Store test values in data memory first
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000 (base address)
    NOP
    NOP
    NOP
    NOP

    ; Store test patterns (using values within 6-bit signed range)
    ADDI r1, r0, 10     ; r1 = 10
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 10
    NOP
    NOP
    NOP
    NOP

    ADDI r1, r0, 20     ; r1 = 20
    NOP
    NOP
    NOP
    NOP
    SW r1, 2(r4)        ; mem[0x1002] = 20
    NOP
    NOP
    NOP
    NOP

    ADDI r1, r0, 30     ; r1 = 30
    NOP
    NOP
    NOP
    NOP
    SW r1, 4(r4)        ; mem[0x1004] = 30
    NOP
    NOP
    NOP
    NOP

    ADDI r1, r0, -1     ; r1 = 0xFFFF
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
    ; Test 1: Load with zero offset
    ; =========================================================================
    LW r2, 0(r4)        ; r2 = mem[0x1000] = 10
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 10 (verification)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Load with positive offset
    ; =========================================================================
    LW r2, 2(r4)        ; r2 = mem[0x1002] = 20
    NOP
    NOP
    NOP
    NOP
    SW r2, 10(r4)       ; mem[0x100A] = 20
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Load with larger offset
    ; =========================================================================
    LW r2, 4(r4)        ; r2 = mem[0x1004] = 30
    NOP
    NOP
    NOP
    NOP
    SW r2, 12(r4)       ; mem[0x100C] = 30
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Load negative value (0xFFFF)
    ; =========================================================================
    LW r2, 6(r4)        ; r2 = mem[0x1006] = 0xFFFF
    NOP
    NOP
    NOP
    NOP
    SW r2, 14(r4)       ; mem[0x100E] = 0xFFFF
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Load with different base register
    ; =========================================================================
    ADDI r5, r4, 4      ; r5 = 0x1004
    NOP
    NOP
    NOP
    NOP
    LW r2, 0(r5)        ; r2 = mem[0x1004] = 30
    NOP
    NOP
    NOP
    NOP
    SW r2, 16(r4)       ; mem[0x1010] = 30
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
