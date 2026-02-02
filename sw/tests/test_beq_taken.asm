; test_beq_taken.asm - Test BEQ instruction (branch taken)
; Tests: branch when rs == rd
.org 0x0000

    ; =========================================================================
    ; Setup base address
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000
    NOP
    NOP
    NOP
    NOP

    ; Store initial marker (before branch)
    ADDI r1, r0, 1      ; r1 = 1
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 1 (before branch)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: BEQ with equal values (should branch)
    ; =========================================================================
    ADDI r1, r0, 5      ; r1 = 5
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, 5      ; r2 = 5
    NOP
    NOP
    NOP
    NOP

    BEQ r1, r2, taken1  ; if r1 == r2, branch to taken1
    NOP                 ; delay slot (always executed)

    ; Should NOT reach here - use small values
    ADDI r3, r0, -1     ; r3 = -1 (error marker)
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = -1 (should NOT happen)
    NOP
    NOP
    NOP
    NOP
    J done              ; skip to end
    NOP

taken1:
    ; Branch was taken - store success marker
    ADDI r3, r0, 10     ; r3 = 10 (success)
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 10 (branch taken)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: BEQ with both zero (r0 == r0)
    ; =========================================================================
    BEQ r0, r0, taken2  ; r0 always equals r0
    NOP                 ; delay slot

    ; Should NOT reach here
    ADDI r3, r0, -2     ; error marker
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
    ; Test 3: BEQ with negative values (-5 == -5)
    ; =========================================================================
    ADDI r1, r0, -5     ; r1 = -5 (0xFFFB)
    NOP
    NOP
    NOP
    NOP
    ADDI r2, r0, -5     ; r2 = -5 (0xFFFB)
    NOP
    NOP
    NOP
    NOP

    BEQ r1, r2, taken3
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
