// =============================================================================
// Nano MIPS Write Back Stage Testbench
// =============================================================================

`timescale 1ns/1ps
`include "nanomips_defs.vh"

module tb_stage_wb;

    reg  [15:0] alu_result;
    reg  [15:0] mem_data;
    reg         mem_to_reg;
    wire [15:0] wb_data;

    stage_wb uut (
        .alu_result (alu_result),
        .mem_data   (mem_data),
        .mem_to_reg (mem_to_reg),
        .wb_data    (wb_data)
    );

    integer tests_passed = 0;
    integer tests_failed = 0;

    task check;
        input [15:0] expected;
        input [127:0] name;
        begin
            if (wb_data === expected) begin
                $display("PASS: %s = %04h", name, wb_data);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %04h, got %04h", name, expected, wb_data);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    initial begin
        $display("=== Write Back Stage Testbench ===");

        // Test ALU result selection (mem_to_reg = 0)
        alu_result = 16'h1234;
        mem_data = 16'hABCD;
        mem_to_reg = 1'b0;
        #1;
        check(16'h1234, "ALU result selected");

        alu_result = 16'hDEAD;
        #1;
        check(16'hDEAD, "ALU result 0xDEAD");

        // Test memory data selection (mem_to_reg = 1)
        mem_to_reg = 1'b1;
        #1;
        check(16'hABCD, "Memory data selected");

        mem_data = 16'hBEEF;
        #1;
        check(16'hBEEF, "Memory data 0xBEEF");

        // Edge cases
        alu_result = 16'h0000;
        mem_data = 16'hFFFF;
        mem_to_reg = 1'b0;
        #1;
        check(16'h0000, "ALU zero");

        mem_to_reg = 1'b1;
        #1;
        check(16'hFFFF, "Memory 0xFFFF");

        $display("");
        $display("=== Test Summary ===");
        $display("Passed: %0d", tests_passed);
        $display("Failed: %0d", tests_failed);
        if (tests_failed == 0) $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
