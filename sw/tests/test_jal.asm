; test_jal.asm - Test JAL instruction (jump and link)
; Tests: jump to target and save return address in r7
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

    ; Clear r7 first to verify JAL sets it
    ADD r7, r0, r0      ; r7 = 0
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: JAL saves return address in r7
    ; JAL should set r7 = PC + 4 (address after delay slot)
    ; =========================================================================
    JAL function1       ; Jump to function1, r7 = return address
    NOP                 ; delay slot

return_point1:
    ; We should reach here after function1 returns
    ; r7 should contain the address of return_point1

    ; Store return address for verification
    NOP
    NOP
    NOP
    NOP
    SW r7, 2(r4)        ; mem[0x1002] = return address (should be non-zero)
    NOP
    NOP
    NOP
    NOP

    ; Store result from function
    SW r3, 4(r4)        ; mem[0x1004] = r3 (set by function1)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Second JAL call
    ; =========================================================================
    JAL function2
    NOP

return_point2:
    NOP
    NOP
    NOP
    NOP
    SW r7, 6(r4)        ; mem[0x1006] = second return address
    NOP
    NOP
    NOP
    NOP
    SW r3, 8(r4)        ; mem[0x1008] = r3 from function2
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Delay slot with JAL is executed
    ; =========================================================================
    ADD r5, r0, r0      ; r5 = 0
    NOP
    NOP
    NOP
    NOP

    JAL function3
    ADDI r5, r5, 3      ; delay slot - r5 = 3

return_point3:
    NOP
    NOP
    NOP
    NOP
    SW r5, 10(r4)       ; mem[0x100A] = r5 (should be 3 from delay slot)
    NOP
    NOP
    NOP
    NOP

    J done
    NOP

; =========================================================================
; Functions
; =========================================================================

function1:
    ADDI r3, r0, 10     ; r3 = 10 (return value)
    NOP
    NOP
    NOP
    NOP
    JR r7               ; return using saved address
    NOP                 ; delay slot

function2:
    ADDI r3, r0, 20     ; r3 = 20
    NOP
    NOP
    NOP
    NOP
    JR r7
    NOP

function3:
    ; Just return immediately
    JR r7
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
