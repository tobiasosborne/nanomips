// =============================================================================
// Nano MIPS ALU Testbench
// =============================================================================
// Tests all ALU operations including edge cases for overflow, signed
// comparisons, and boundary conditions.
// =============================================================================

`timescale 1ns/1ps
`include "nanomips_defs.vh"

module tb_alu;

    // Inputs
    reg  [3:0]  alu_op;
    reg  [15:0] a;
    reg  [15:0] b;

    // Outputs
    wire [15:0] result;
    wire        zero;

    // Instantiate ALU
    alu uut (
        .alu_op (alu_op),
        .a      (a),
        .b      (b),
        .result (result),
        .zero   (zero)
    );

    // Test counters
    integer tests_passed = 0;
    integer tests_failed = 0;

    // Task to check result
    task check;
        input [15:0] expected;
        input        expected_zero;
        input [127:0] name;
        begin
            if (result === expected && zero === expected_zero) begin
                $display("PASS: %s - result=%04h, zero=%b", name, result, zero);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %04h (z=%b), got %04h (z=%b)",
                         name, expected, expected_zero, result, zero);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    initial begin
        $display("=== ALU Testbench ===");
        $display("");

        // ---------------------------------------------------------------------
        // ADD Tests
        // ---------------------------------------------------------------------
        $display("--- ADD Tests ---");

        alu_op = `ALU_ADD; a = 16'h0001; b = 16'h0002; #1;
        check(16'h0003, 1'b0, "ADD: 1 + 2 = 3");

        alu_op = `ALU_ADD; a = 16'h0000; b = 16'h0000; #1;
        check(16'h0000, 1'b1, "ADD: 0 + 0 = 0 (zero flag)");

        alu_op = `ALU_ADD; a = 16'hFFFF; b = 16'h0001; #1;
        check(16'h0000, 1'b1, "ADD: -1 + 1 = 0 (wrap)");

        alu_op = `ALU_ADD; a = 16'h7FFF; b = 16'h0001; #1;
        check(16'h8000, 1'b0, "ADD: 32767 + 1 = -32768 (signed overflow wrap)");

        alu_op = `ALU_ADD; a = 16'h8000; b = 16'h8000; #1;
        check(16'h0000, 1'b1, "ADD: -32768 + -32768 = 0 (underflow wrap)");

        // ---------------------------------------------------------------------
        // SUB Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- SUB Tests ---");

        alu_op = `ALU_SUB; a = 16'h0005; b = 16'h0003; #1;
        check(16'h0002, 1'b0, "SUB: 5 - 3 = 2");

        alu_op = `ALU_SUB; a = 16'h0003; b = 16'h0003; #1;
        check(16'h0000, 1'b1, "SUB: 3 - 3 = 0 (zero flag)");

        alu_op = `ALU_SUB; a = 16'h0000; b = 16'h0001; #1;
        check(16'hFFFF, 1'b0, "SUB: 0 - 1 = -1 (underflow wrap)");

        alu_op = `ALU_SUB; a = 16'h8000; b = 16'h0001; #1;
        check(16'h7FFF, 1'b0, "SUB: -32768 - 1 = 32767 (signed underflow wrap)");

        // ---------------------------------------------------------------------
        // AND Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- AND Tests ---");

        alu_op = `ALU_AND; a = 16'hFF00; b = 16'h0FF0; #1;
        check(16'h0F00, 1'b0, "AND: FF00 & 0FF0 = 0F00");

        alu_op = `ALU_AND; a = 16'hAAAA; b = 16'h5555; #1;
        check(16'h0000, 1'b1, "AND: AAAA & 5555 = 0000 (zero flag)");

        alu_op = `ALU_AND; a = 16'hFFFF; b = 16'hFFFF; #1;
        check(16'hFFFF, 1'b0, "AND: FFFF & FFFF = FFFF");

        // ---------------------------------------------------------------------
        // OR Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- OR Tests ---");

        alu_op = `ALU_OR; a = 16'hFF00; b = 16'h00FF; #1;
        check(16'hFFFF, 1'b0, "OR: FF00 | 00FF = FFFF");

        alu_op = `ALU_OR; a = 16'h0000; b = 16'h0000; #1;
        check(16'h0000, 1'b1, "OR: 0000 | 0000 = 0000 (zero flag)");

        alu_op = `ALU_OR; a = 16'hAAAA; b = 16'h5555; #1;
        check(16'hFFFF, 1'b0, "OR: AAAA | 5555 = FFFF");

        // ---------------------------------------------------------------------
        // XOR Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- XOR Tests ---");

        alu_op = `ALU_XOR; a = 16'hFF00; b = 16'hFFFF; #1;
        check(16'h00FF, 1'b0, "XOR: FF00 ^ FFFF = 00FF");

        alu_op = `ALU_XOR; a = 16'hAAAA; b = 16'hAAAA; #1;
        check(16'h0000, 1'b1, "XOR: AAAA ^ AAAA = 0000 (zero flag)");

        alu_op = `ALU_XOR; a = 16'hAAAA; b = 16'h5555; #1;
        check(16'hFFFF, 1'b0, "XOR: AAAA ^ 5555 = FFFF");

        // ---------------------------------------------------------------------
        // SLT Tests (Signed)
        // ---------------------------------------------------------------------
        $display("");
        $display("--- SLT Tests (Signed) ---");

        alu_op = `ALU_SLT; a = 16'h0001; b = 16'h0002; #1;
        check(16'h0001, 1'b0, "SLT: 1 < 2 = 1 (true)");

        alu_op = `ALU_SLT; a = 16'h0002; b = 16'h0001; #1;
        check(16'h0000, 1'b1, "SLT: 2 < 1 = 0 (false, zero flag)");

        alu_op = `ALU_SLT; a = 16'h0001; b = 16'h0001; #1;
        check(16'h0000, 1'b1, "SLT: 1 < 1 = 0 (equal)");

        // Signed comparisons: negative numbers
        alu_op = `ALU_SLT; a = 16'hFFFF; b = 16'h0001; #1;  // -1 < 1
        check(16'h0001, 1'b0, "SLT: -1 < 1 = 1 (true, signed)");

        alu_op = `ALU_SLT; a = 16'h0001; b = 16'hFFFF; #1;  // 1 < -1
        check(16'h0000, 1'b1, "SLT: 1 < -1 = 0 (false, signed)");

        alu_op = `ALU_SLT; a = 16'h8000; b = 16'h7FFF; #1;  // -32768 < 32767
        check(16'h0001, 1'b0, "SLT: -32768 < 32767 = 1 (signed extremes)");

        alu_op = `ALU_SLT; a = 16'hFFFE; b = 16'hFFFF; #1;  // -2 < -1
        check(16'h0001, 1'b0, "SLT: -2 < -1 = 1 (both negative)");

        // ---------------------------------------------------------------------
        // SLTU Tests (Unsigned)
        // ---------------------------------------------------------------------
        $display("");
        $display("--- SLTU Tests (Unsigned) ---");

        alu_op = `ALU_SLTU; a = 16'h0001; b = 16'h0002; #1;
        check(16'h0001, 1'b0, "SLTU: 1 < 2 = 1 (true)");

        alu_op = `ALU_SLTU; a = 16'h0002; b = 16'h0001; #1;
        check(16'h0000, 1'b1, "SLTU: 2 < 1 = 0 (false)");

        // Unsigned: 0xFFFF is 65535, not -1
        alu_op = `ALU_SLTU; a = 16'hFFFF; b = 16'h0001; #1;
        check(16'h0000, 1'b1, "SLTU: 65535 < 1 = 0 (unsigned)");

        alu_op = `ALU_SLTU; a = 16'h0001; b = 16'hFFFF; #1;
        check(16'h0001, 1'b0, "SLTU: 1 < 65535 = 1 (unsigned)");

        alu_op = `ALU_SLTU; a = 16'h8000; b = 16'h7FFF; #1;
        check(16'h0000, 1'b1, "SLTU: 32768 < 32767 = 0 (unsigned)");

        // ---------------------------------------------------------------------
        // LUI Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- LUI Tests ---");

        alu_op = `ALU_LUI; a = 16'h0000; b = 16'h003F; #1;  // imm6 = 0x3F
        check(16'hFC00, 1'b0, "LUI: 0x3F << 10 = 0xFC00");

        alu_op = `ALU_LUI; a = 16'h1234; b = 16'h0020; #1;  // imm6 = 0x20
        check(16'h8000, 1'b0, "LUI: 0x20 << 10 = 0x8000 (ignores A)");

        alu_op = `ALU_LUI; a = 16'h0000; b = 16'h0000; #1;
        check(16'h0000, 1'b1, "LUI: 0x00 << 10 = 0x0000 (zero flag)");

        alu_op = `ALU_LUI; a = 16'h0000; b = 16'h0001; #1;
        check(16'h0400, 1'b0, "LUI: 0x01 << 10 = 0x0400");

        // ---------------------------------------------------------------------
        // PASS_A Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- PASS_A Tests ---");

        alu_op = `ALU_PASS_A; a = 16'h1234; b = 16'hABCD; #1;
        check(16'h1234, 1'b0, "PASS_A: passes A unchanged");

        alu_op = `ALU_PASS_A; a = 16'h0000; b = 16'hFFFF; #1;
        check(16'h0000, 1'b1, "PASS_A: passes 0 (zero flag)");

        // ---------------------------------------------------------------------
        // PASS_B Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- PASS_B Tests ---");

        alu_op = `ALU_PASS_B; a = 16'h1234; b = 16'hABCD; #1;
        check(16'hABCD, 1'b0, "PASS_B: passes B unchanged");

        alu_op = `ALU_PASS_B; a = 16'hFFFF; b = 16'h0000; #1;
        check(16'h0000, 1'b1, "PASS_B: passes 0 (zero flag)");

        // ---------------------------------------------------------------------
        // Default/Unknown Operation
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Default Operation ---");

        alu_op = 4'b1111; a = 16'hFFFF; b = 16'hFFFF; #1;
        check(16'h0000, 1'b1, "Unknown op: returns 0");

        // ---------------------------------------------------------------------
        // Summary
        // ---------------------------------------------------------------------
        $display("");
        $display("=== Test Summary ===");
        $display("Passed: %0d", tests_passed);
        $display("Failed: %0d", tests_failed);

        if (tests_failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
