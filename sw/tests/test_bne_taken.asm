; test_bne_taken.asm - Test BNE instruction (branch taken)
; Tests: branch when rs != rd
.org 0x0000

    ; =========================================================================
    ; Setup base address
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000
    NOP
    NOP
    NOP
    NOP

    ; Store initial marker
    ADDI r1, r0, 1      ; r1 = 1
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 1
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: BNE with different values (should branch)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 3      ; r2 = 3
    NOP
    NOP
    NOP
    NOP

    BNE r1, r2, taken1  ; if r1 != r2, branch
    NOP                 ; delay slot

    ; Should NOT reach here
    ADDI r3, r0, -1     ; error
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)
    NOP
    NOP
    NOP
    NOP
    J done
    NOP

taken1:
    ADDI r3, r0, 10     ; r3 = 10 (success)
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 10
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: BNE with zero and non-zero
    ; =========================================================================
    ADDI r1, r0, 7      ; r1 = 7
    NOP
    NOP
    NOP
    NOP

    BNE r0, r1, taken2  ; 0 != 7, should branch
    NOP

    ; Should NOT reach
    ADDI r3, r0, -2
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)
    NOP
    NOP
    NOP
    NOP
    J done
    NOP

taken2:
    ADDI r3, r0, 20     ; r3 = 20 (success)
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)        ; mem[0x1004] = 20
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: BNE with opposite signs (5 != -5)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, -5     ; r2 = -5
    NOP
    NOP
    NOP
    NOP

    BNE r1, r2, taken3  ; 5 != -5, should branch
    NOP

    ; Should NOT reach
    ADDI r3, r0, -3
    NOP
    NOP
    NOP
    NOP
    SW r3, 6(r4)
    NOP
    NOP
    NOP
    NOP
    J done
    NOP

taken3:
    ADDI r3, r0, 30     ; r3 = 30 (success)
    NOP
    NOP
    NOP
    NOP
    SW r3, 6(r4)        ; mem[0x1006] = 30
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
