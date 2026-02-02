; test_bne_not_taken.asm - Test BNE instruction (branch NOT taken)
; Tests: no branch when rs == rd
.org 0x0000

    ; =========================================================================
    ; Setup base address
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: BNE with equal values (should NOT branch)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 5      ; r2 = 5 (same as r1)
    NOP
    NOP
    NOP
    NOP

    BNE r1, r2, skip1   ; if r1 != r2, branch (should NOT branch)
    NOP                 ; delay slot

    ; Should reach here
    ADDI r3, r0, 10     ; r3 = 10 (success)
    NOP
    NOP
    NOP
    NOP
    SW r3, 0(r4)        ; mem[0x1000] = 10
    NOP
    NOP
    NOP
    NOP
    J test2
    NOP

skip1:
    ADDI r3, r0, -1     ; error
    NOP
    NOP
    NOP
    NOP
    SW r3, 0(r4)
    NOP
    NOP
    NOP
    NOP

test2:
    ; =========================================================================
    ; Test 2: BNE with r0, r0 (always equal)
    ; =========================================================================
    BNE r0, r0, skip2   ; 0 != 0? No, should NOT branch
    NOP

    ; Should reach here
    ADDI r3, r0, 20     ; r3 = 20 (success)
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 20
    NOP
    NOP
    NOP
    NOP
    J test3
    NOP

skip2:
    ADDI r3, r0, -2     ; error
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)
    NOP
    NOP
    NOP
    NOP

test3:
    ; =========================================================================
    ; Test 3: BNE with two negative equal values
    ; =========================================================================
    ADDI r1, r0, -3     ; r1 = -3
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, -3     ; r2 = -3
    NOP
    NOP
    NOP
    NOP

    BNE r1, r2, skip3   ; -3 != -3? No
    NOP

    ; Should reach here
    ADDI r3, r0, 30     ; r3 = 30 (success)
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)        ; mem[0x1004] = 30
    NOP
    NOP
    NOP
    NOP
    J done
    NOP

skip3:
    ADDI r3, r0, -3     ; error
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
