; test_sltiu.asm - Test SLTIU instruction (set less than immediate unsigned)
; Note: Immediate is sign-extended then compared as unsigned
.org 0x0000

    ; =========================================================================
    ; Test 1: Small < Larger immediate unsigned (3 < 5)
    ; Result: 1
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    SLTIU r2, r1, 5     ; r2 = (3 <u 5) ? 1 : 0 = 1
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
    SW r2, 0(r4)        ; mem[0x1000] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Large not < Smaller immediate (5 < 3)
    ; Result: 0
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    SLTIU r2, r1, 3     ; r2 = (5 <u 3) ? 1 : 0 = 0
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
    ; Test 3: Positive < "Negative" immediate (sign-extended then unsigned)
    ; imm = -1 sign-extended = 0xFFFF (65535 unsigned)
    ; 3 <u 65535 = 1
    ; =========================================================================
    ADDI r1, r0, 3      ; r1 = 3
    NOP
    NOP
    NOP
    NOP
    SLTIU r2, r1, -1    ; r2 = (3 <u 65535) ? 1 : 0 = 1
    NOP
    NOP
    NOP
    NOP
    SW r2, 4(r4)        ; mem[0x1004] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Large unsigned value < Small immediate
    ; 0xFFFB (65531) <u 5 = 0 (65531 is not < 5)
    ; =========================================================================
    ADDI r1, r0, -5     ; r1 = -5 = 0xFFFB = 65531 unsigned
    NOP
    NOP
    NOP
    NOP
    SLTIU r2, r1, 5     ; r2 = (65531 <u 5) ? 1 : 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Zero < Any positive (0 < 1)
    ; Result: 1
    ; =========================================================================
    SLTIU r2, r0, 1     ; r2 = (0 <u 1) ? 1 : 0 = 1
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 6: Anything not < zero (x < 0)
    ; Result: 0 (nothing is less than 0 in unsigned)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    SLTIU r2, r1, 0     ; r2 = (5 <u 0) ? 1 : 0 = 0
    NOP
    NOP
    NOP
    NOP
    SW r2, 10(r4)       ; mem[0x100A] = 0
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
