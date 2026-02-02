; test_j.asm - Test J instruction (unconditional jump)
; Tests: jump to target address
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
    SW r1, 0(r4)        ; mem[0x1000] = 1 (before jump)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: Simple unconditional jump
    ; =========================================================================
    J target1           ; Jump to target1
    NOP                 ; delay slot (always executed)

    ; Should NOT reach here
    ADDI r3, r0, -1     ; error marker
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = -1 (should not happen)
    NOP
    NOP
    NOP
    NOP

target1:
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
    ; Test 2: Jump forward over multiple instructions
    ; =========================================================================
    J target2
    NOP

    ; All these should be skipped
    ADDI r3, r0, -2
    NOP
    NOP
    NOP
    NOP
    ADDI r3, r0, -3
    NOP
    NOP
    NOP
    NOP
    ADDI r3, r0, -4
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)
    NOP
    NOP
    NOP
    NOP

target2:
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
    ; Test 3: Delay slot is executed
    ; The instruction after J is ALWAYS executed
    ; =========================================================================
    ADD r5, r0, r0      ; r5 = 0 (clear)
    NOP
    NOP
    NOP
    NOP

    J target3
    ADDI r5, r0, 7      ; delay slot - should execute! r5 = 7

    ; Skipped
    ADDI r5, r0, -5     ; should NOT execute
    NOP
    NOP
    NOP
    NOP

target3:
    ; r5 should be 7 from delay slot
    NOP
    NOP
    NOP
    NOP
    SW r5, 6(r4)        ; mem[0x1006] = 7 (delay slot was executed)
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
