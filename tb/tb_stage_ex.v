// =============================================================================
// Nano MIPS Execute Stage Testbench
// =============================================================================
// Tests forwarding muxes, ALU operations, and branch logic
// =============================================================================

`timescale 1ns/1ps
`include "nanomips_defs.vh"

module tb_stage_ex;

    // Inputs from ID/EX
    reg  [15:0] rs_val;
    reg  [15:0] rt_val;
    reg  [15:0] imm_ext;
    reg  [15:0] pc_plus_2;
    reg  [15:0] branch_offset;

    // Control signals
    reg  [3:0]  alu_op;
    reg         alu_src;
    reg         branch;
    reg         branch_ne;
    reg         link;

    // Forwarding inputs
    reg  [15:0] fwd_ex_mem;
    reg  [15:0] fwd_mem_wb;
    reg  [1:0]  fwd_a_sel;
    reg  [1:0]  fwd_b_sel;

    // Outputs
    wire [15:0] alu_result;
    wire [15:0] store_data;
    wire        branch_taken;
    wire [15:0] branch_target;
    wire        zero;

    // Instantiate EX stage
    stage_ex uut (
        .rs_val        (rs_val),
        .rt_val        (rt_val),
        .imm_ext       (imm_ext),
        .pc_plus_2     (pc_plus_2),
        .branch_offset (branch_offset),
        .alu_op        (alu_op),
        .alu_src       (alu_src),
        .branch        (branch),
        .branch_ne     (branch_ne),
        .link          (link),
        .fwd_ex_mem    (fwd_ex_mem),
        .fwd_mem_wb    (fwd_mem_wb),
        .fwd_a_sel     (fwd_a_sel),
        .fwd_b_sel     (fwd_b_sel),
        .alu_result    (alu_result),
        .store_data    (store_data),
        .branch_taken  (branch_taken),
        .branch_target (branch_target),
        .zero          (zero)
    );

    // Test counters
    integer tests_passed = 0;
    integer tests_failed = 0;

    // Task to check ALU result
    task check_alu;
        input [15:0] expected_result;
        input [127:0] name;
        begin
            if (alu_result === expected_result) begin
                $display("PASS: %s - alu_result=%04h", name, alu_result);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %04h, got %04h",
                         name, expected_result, alu_result);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    // Task to check branch
    task check_branch;
        input        expected_taken;
        input [15:0] expected_target;
        input [127:0] name;
        begin
            if (branch_taken === expected_taken && branch_target === expected_target) begin
                $display("PASS: %s - taken=%b, target=%04h", name, branch_taken, branch_target);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected taken=%b target=%04h, got taken=%b target=%04h",
                         name, expected_taken, expected_target, branch_taken, branch_target);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    // Task to check store data
    task check_store;
        input [15:0] expected;
        input [127:0] name;
        begin
            if (store_data === expected) begin
                $display("PASS: %s - store_data=%04h", name, store_data);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %04h, got %04h",
                         name, expected, store_data);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    initial begin
        $display("=== Execute Stage Testbench ===");
        $display("");

        // Initialize signals
        rs_val = 16'h0000;
        rt_val = 16'h0000;
        imm_ext = 16'h0000;
        pc_plus_2 = 16'h0000;
        branch_offset = 16'h0000;
        alu_op = `ALU_ADD;
        alu_src = 1'b0;
        branch = 1'b0;
        branch_ne = 1'b0;
        link = 1'b0;
        fwd_ex_mem = 16'h0000;
        fwd_mem_wb = 16'h0000;
        fwd_a_sel = 2'b00;
        fwd_b_sel = 2'b00;

        // ---------------------------------------------------------------------
        // Basic ALU Operations (no forwarding)
        // ---------------------------------------------------------------------
        $display("--- Basic ALU Operations ---");

        // ADD r1 + r2
        rs_val = 16'h0010; rt_val = 16'h0005;
        alu_op = `ALU_ADD; alu_src = 1'b0;
        fwd_a_sel = 2'b00; fwd_b_sel = 2'b00;
        #1;
        check_alu(16'h0015, "ADD: rs + rt = 0x10 + 0x05 = 0x15");

        // ADDI r1 + imm
        rs_val = 16'h0100; imm_ext = 16'h0020;
        alu_op = `ALU_ADD; alu_src = 1'b1;  // Use immediate
        #1;
        check_alu(16'h0120, "ADDI: rs + imm = 0x100 + 0x20 = 0x120");

        // SUB
        rs_val = 16'h0020; rt_val = 16'h0005;
        alu_op = `ALU_SUB; alu_src = 1'b0;
        #1;
        check_alu(16'h001B, "SUB: rs - rt = 0x20 - 0x05 = 0x1B");

        // AND
        rs_val = 16'hFF0F; rt_val = 16'h0FFF;
        alu_op = `ALU_AND; alu_src = 1'b0;
        #1;
        check_alu(16'h0F0F, "AND: rs & rt = 0xFF0F & 0x0FFF = 0x0F0F");

        // ---------------------------------------------------------------------
        // Forwarding Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Forwarding Tests ---");

        // Forward A from EX/MEM
        rs_val = 16'h0001; rt_val = 16'h0002;
        fwd_ex_mem = 16'h1000; fwd_mem_wb = 16'h2000;
        alu_op = `ALU_ADD; alu_src = 1'b0;
        fwd_a_sel = 2'b01;  // Use EX/MEM forward
        fwd_b_sel = 2'b00;  // Use rt_val
        #1;
        check_alu(16'h1002, "Forward A from EX/MEM: 0x1000 + 0x0002 = 0x1002");

        // Forward A from MEM/WB
        fwd_a_sel = 2'b10;  // Use MEM/WB forward
        fwd_b_sel = 2'b00;
        #1;
        check_alu(16'h2002, "Forward A from MEM/WB: 0x2000 + 0x0002 = 0x2002");

        // Forward B from EX/MEM
        fwd_a_sel = 2'b00;  // Use rs_val
        fwd_b_sel = 2'b01;  // Use EX/MEM forward
        #1;
        check_alu(16'h1001, "Forward B from EX/MEM: 0x0001 + 0x1000 = 0x1001");

        // Forward B from MEM/WB
        fwd_b_sel = 2'b10;  // Use MEM/WB forward
        #1;
        check_alu(16'h2001, "Forward B from MEM/WB: 0x0001 + 0x2000 = 0x2001");

        // Forward both A and B
        fwd_a_sel = 2'b01;  // EX/MEM
        fwd_b_sel = 2'b10;  // MEM/WB
        #1;
        check_alu(16'h3000, "Forward both: 0x1000 + 0x2000 = 0x3000");

        // Reset forwarding
        fwd_a_sel = 2'b00;
        fwd_b_sel = 2'b00;

        // ---------------------------------------------------------------------
        // Store Data Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Store Data Tests ---");

        // Store data uses forwarded rt
        rt_val = 16'hABCD;
        fwd_b_sel = 2'b00;
        #1;
        check_store(16'hABCD, "Store data from rt_val");

        // Store data with forwarding
        fwd_b_sel = 2'b01;
        fwd_ex_mem = 16'h5678;
        #1;
        check_store(16'h5678, "Store data forwarded from EX/MEM");

        fwd_b_sel = 2'b10;
        fwd_mem_wb = 16'h9ABC;
        #1;
        check_store(16'h9ABC, "Store data forwarded from MEM/WB");

        fwd_b_sel = 2'b00;

        // ---------------------------------------------------------------------
        // Branch Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Branch Tests ---");

        pc_plus_2 = 16'h0100;
        branch_offset = 16'h0010;  // Branch forward +16

        // BEQ: rs == rt, should take branch
        rs_val = 16'h0005; rt_val = 16'h0005;
        branch = 1'b1; branch_ne = 1'b0;
        #1;
        check_branch(1'b1, 16'h0110, "BEQ: rs == rt (equal), taken");

        // BEQ: rs != rt, should not take branch
        rt_val = 16'h0006;
        #1;
        check_branch(1'b0, 16'h0110, "BEQ: rs != rt (not equal), not taken");

        // BNE: rs != rt, should take branch
        branch_ne = 1'b1;
        #1;
        check_branch(1'b1, 16'h0110, "BNE: rs != rt (not equal), taken");

        // BNE: rs == rt, should not take branch
        rt_val = 16'h0005;
        #1;
        check_branch(1'b0, 16'h0110, "BNE: rs == rt (equal), not taken");

        // Branch with negative offset (backwards branch)
        branch_offset = 16'hFFF0;  // -16 in two's complement
        rs_val = 16'h0005; rt_val = 16'h0005;
        branch = 1'b1; branch_ne = 1'b0;
        #1;
        check_branch(1'b1, 16'h00F0, "BEQ: backward branch, target = 0x100 - 0x10 = 0x0F0");

        // Branch not enabled
        branch = 1'b0;
        #1;
        check_branch(1'b0, 16'h00F0, "Branch disabled, not taken");

        // ---------------------------------------------------------------------
        // Branch with Forwarding
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Branch with Forwarding ---");

        pc_plus_2 = 16'h0200;
        branch_offset = 16'h0020;
        branch = 1'b1; branch_ne = 1'b0;

        // Forward rs, compare with rt
        rs_val = 16'h1111; rt_val = 16'h1111;
        fwd_ex_mem = 16'h2222;
        fwd_a_sel = 2'b01;  // rs from EX/MEM
        fwd_b_sel = 2'b00;  // rt from register
        #1;
        check_branch(1'b0, 16'h0220, "BEQ: forwarded rs (0x2222) != rt (0x1111), not taken");

        // Forward both to match
        fwd_mem_wb = 16'h2222;
        fwd_b_sel = 2'b10;  // rt from MEM/WB
        #1;
        check_branch(1'b1, 16'h0220, "BEQ: forwarded rs == forwarded rt (both 0x2222), taken");

        fwd_a_sel = 2'b00;
        fwd_b_sel = 2'b00;
        branch = 1'b0;

        // ---------------------------------------------------------------------
        // Link Address Tests (JAL)
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Link Address Tests (JAL) ---");

        pc_plus_2 = 16'h0300;
        rs_val = 16'h5000; imm_ext = 16'h0000;
        alu_op = `ALU_ADD; alu_src = 1'b1;
        link = 1'b0;
        #1;
        check_alu(16'h5000, "No link: ALU result = rs + imm = 0x5000");

        link = 1'b1;
        #1;
        check_alu(16'h0300, "Link: alu_result = pc_plus_2 = 0x0300");

        link = 1'b0;

        // ---------------------------------------------------------------------
        // LUI Test
        // ---------------------------------------------------------------------
        $display("");
        $display("--- LUI Test ---");

        imm_ext = 16'h003F;  // imm6 = 0x3F
        alu_op = `ALU_LUI; alu_src = 1'b1;
        #1;
        check_alu(16'hFC00, "LUI: 0x3F << 10 = 0xFC00");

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
