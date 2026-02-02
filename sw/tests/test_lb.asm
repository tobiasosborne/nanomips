; test_lb.asm - Test LB instruction (load byte signed)
; Tests: load byte with sign extension
.org 0x0000

    ; =========================================================================
    ; Setup: Store test patterns as words (we'll read bytes from them)
    ; Little-endian: low byte at address, high byte at address+1
    ; =========================================================================
    LUI r4, 4           ; r4 = 0x1000 (base address)
    NOP
    NOP
    NOP
    NOP

    ; Store word 0x0015 at 0x1000
    ; Address 0x1000 = 0x15 (low byte = 21)
    ; Address 0x1001 = 0x00 (high byte)
    ORI r1, r0, 21      ; r1 = 0x0015
    NOP
    NOP
    NOP
    NOP
    SW r1, 0(r4)        ; mem[0x1000] = 0x0015
    NOP
    NOP
    NOP
    NOP

    ; Store word with high byte having sign bit set
    ; 0xFFFC = -4: 0x1002=0xFC, 0x1003=0xFF
    ADDI r1, r0, -4     ; r1 = 0xFFFC
    NOP
    NOP
    NOP
    NOP
    SW r1, 2(r4)        ; mem[0x1002] = 0xFFFC
    NOP
    NOP
    NOP
    NOP

    ; Store positive value: 0x003F at 0x1004
    ORI r1, r0, 63      ; r1 = 0x003F
    NOP
    NOP
    NOP
    NOP
    SW r1, 4(r4)        ; mem[0x1004] = 0x003F
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 1: Load positive byte (< 128)
    ; LB from 0x1000 should get 0x15, sign-extend to 0x0015
    ; =========================================================================
    LB r2, 0(r4)        ; r2 = sign_ext(mem8[0x1000]) = sign_ext(0x15) = 0x0015
    NOP
    NOP
    NOP
    NOP
    SW r2, 6(r4)        ; mem[0x1006] = 0x0015 (21)
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 2: Load byte from high position (should be 0)
    ; LB from 0x1001 should get 0x00
    ; =========================================================================
    LB r2, 1(r4)        ; r2 = sign_ext(mem8[0x1001]) = sign_ext(0x00) = 0x0000
    NOP
    NOP
    NOP
    NOP
    SW r2, 8(r4)        ; mem[0x1008] = 0x0000
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 3: Load negative byte (>= 128, sign bit set)
    ; LB from 0x1002 should get 0xFC (-4 as signed byte)
    ; Sign-extended to 16 bits: 0xFFFC
    ; =========================================================================
    LB r2, 2(r4)        ; r2 = sign_ext(mem8[0x1002]) = sign_ext(0xFC) = 0xFFFC
    NOP
    NOP
    NOP
    NOP
    SW r2, 10(r4)       ; mem[0x100A] = 0xFFFC
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 4: Load high byte of negative word
    ; LB from 0x1003 should get 0xFF
    ; Sign-extended: 0xFFFF
    ; =========================================================================
    LB r2, 3(r4)        ; r2 = sign_ext(mem8[0x1003]) = sign_ext(0xFF) = 0xFFFF
    NOP
    NOP
    NOP
    NOP
    SW r2, 12(r4)       ; mem[0x100C] = 0xFFFF
    NOP
    NOP
    NOP
    NOP

    ; =========================================================================
    ; Test 5: Load byte value 0x3F (63, positive)
    ; =========================================================================
    LB r2, 4(r4)        ; r2 = sign_ext(mem8[0x1004]) = sign_ext(0x3F) = 0x003F
    NOP
    NOP
    NOP
    NOP
    SW r2, 14(r4)       ; mem[0x100E] = 0x003F (63)
    NOP
    NOP
    NOP
    NOP

done:
    J done              ; Infinite loop
    NOP                 ; Delay slot
