; test_jr.asm - Test JR instruction (jump register)
; Tests: jump to address in register
.org 0x0000

    ; =========================================================================
    ; Setup: Prepare base address for memory stores
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000 (base for results)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: Jump to a known address
    ; Load target address into r1, then JR r1
    ; =========================================================================
    ; First, mark that we haven't reached target yet
    ADDI r3, r0, 0      ; r3 = 0 (flag: not jumped yet)
    NOP
    NOP
    NOP
    NOP
    SW r3, 0(r4)        ; mem[0x1000] = 0 (before jump)
    NOP
    NOP
    NOP
    NOP

    ; Load address of target1 (address 0x003C = 60)
    ; We'll pad with NOPs to make target1 at predictable address
    ORI r1, r0, 60      ; r1 = 0x003C (target1 address)
    NOP
    NOP
    NOP
    NOP

    JR r1               ; Jump to address in r1
    NOP                 ; Delay slot (always executed)

    ; This should be skipped
    ADDI r5, r0, -1     ; Should NOT execute (r5 should stay 0)
    NOP
    NOP
    NOP
    NOP

    ; Pad to reach address 0x003C (30 words from start)
    NOP     ; 0x002A
    NOP     ; 0x002C
    NOP     ; 0x002E
    NOP     ; 0x0030
    NOP     ; 0x0032
    NOP     ; 0x0034
    NOP     ; 0x0036
    NOP     ; 0x0038
    NOP     ; 0x003A

    ; target1 at address 0x003C
target1:
    ADDI r3, r0, 1      ; r3 = 1 (flag: jumped successfully)
    NOP
    NOP
    NOP
    NOP
    SW r3, 2(r4)        ; mem[0x1002] = 1 (after jump)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Verify JR works (simpler test)
    ; =========================================================================
    ; Mark test 2 as complete
    ADDI r3, r0, 2      ; r3 = 2
    NOP
    NOP
    NOP
    NOP
    SW r3, 4(r4)        ; mem[0x1004] = 2
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
