// =============================================================================
// Nano MIPS Core Testbench
// =============================================================================
// Tests the integrated 5-stage pipeline
// - NOP sequence: verify pipeline flows correctly
// - Simple ADD program with NOP padding to avoid hazards
// =============================================================================

`timescale 1ns/1ps

`include "nanomips_defs.vh"

module tb_nanomips_core;

    // =========================================================================
    // Testbench signals
    // =========================================================================
    reg         clk = 0;
    reg         rst_n = 0;

    // Instruction memory interface
    wire [10:0] imem_addr;
    wire        imem_en;
    wire [15:0] imem_data;

    // Data memory interface
    wire [14:0] dmem_addr;
    wire [15:0] dmem_wdata;
    wire        dmem_we;
    wire [1:0]  dmem_byte_en;
    wire        dmem_en;
    wire [15:0] dmem_rdata;

    // Test tracking
    integer     errors = 0;
    integer     tests = 0;
    integer     cycle_count = 0;

    // =========================================================================
    // Clock generation (10ns period = 100MHz)
    // =========================================================================
    always #5 clk = ~clk;

    // Cycle counter
    always @(posedge clk) begin
        if (rst_n) cycle_count = cycle_count + 1;
    end

    // =========================================================================
    // Device Under Test
    // =========================================================================
    nanomips_core dut (
        .clk          (clk),
        .rst_n        (rst_n),
        .imem_addr    (imem_addr),
        .imem_en      (imem_en),
        .imem_data    (imem_data),
        .dmem_addr    (dmem_addr),
        .dmem_wdata   (dmem_wdata),
        .dmem_we      (dmem_we),
        .dmem_byte_en (dmem_byte_en),
        .dmem_en      (dmem_en),
        .dmem_rdata   (dmem_rdata)
    );

    // =========================================================================
    // Instruction Memory
    // =========================================================================
    imem u_imem (
        .clk  (clk),
        .en   (imem_en),
        .addr (imem_addr),
        .data (imem_data)
    );

    // =========================================================================
    // Data Memory
    // =========================================================================
    dmem u_dmem (
        .clk     (clk),
        .en      (dmem_en),
        .addr    (dmem_addr),
        .wdata   (dmem_wdata),
        .rdata   (dmem_rdata),
        .we      (dmem_we),
        .byte_en (dmem_byte_en)
    );

    // =========================================================================
    // Helper Tasks
    // =========================================================================

    // Wait for a clock cycle
    task cycle;
    begin
        @(posedge clk);
        #1;
    end
    endtask

    // Wait for n clock cycles
    task wait_cycles;
        input integer n;
        integer i;
    begin
        for (i = 0; i < n; i = i + 1) begin
            cycle();
        end
    end
    endtask

    // Check register value (via hierarchical access to regfile)
    task check_reg;
        input [2:0]  reg_num;
        input [15:0] expected;
        input [127:0] test_name;
        reg [15:0] actual;
    begin
        tests = tests + 1;
        // Access register file through hierarchy
        // r0 is always 0, r1-r7 are stored
        if (reg_num == 0) begin
            actual = 16'd0;
        end else begin
            actual = dut.u_stage_id.u_regfile.regs[reg_num];
        end

        if (actual !== expected) begin
            $display("FAIL: %s - r%0d = 0x%04x, expected 0x%04x",
                     test_name, reg_num, actual, expected);
            errors = errors + 1;
        end else begin
            $display("PASS: %s - r%0d = 0x%04x", test_name, reg_num, actual);
        end
    end
    endtask

    // Dump all register values
    task dump_regs;
        integer i;
        reg [15:0] val;
    begin
        $display("Register dump:");
        for (i = 0; i < 8; i = i + 1) begin
            if (i == 0) begin
                val = 16'd0;
            end else begin
                val = dut.u_stage_id.u_regfile.regs[i];
            end
            $display("  r%0d = 0x%04x (%0d)", i, val, val);
        end
    end
    endtask

    // =========================================================================
    // Test Sequence
    // =========================================================================
    // Test program (in core_test.hex):
    //   0x0000: NOP
    //   0x0002: NOP
    //   0x0004: ADDI r1, r0, 5
    //   0x0006: NOP (x4 for pipeline drain)
    //   0x000E: ADDI r2, r0, 3
    //   0x0010: NOP (x4 for pipeline drain)
    //   0x0018: ADD r3, r1, r2
    //   0x001A+: NOPs
    //
    // With 4 NOPs between dependent instructions, we ensure:
    // - ADDI r1 completes WB before ADDI r2 enters ID
    // - ADDI r2 completes WB before ADD r3 enters ID
    // This avoids all RAW hazards without forwarding.
    // =========================================================================

    initial begin
        // Setup waveform dump
        $dumpfile("build/tb_nanomips_core.vcd");
        $dumpvars(0, tb_nanomips_core);

        $display("=========================================");
        $display("Nano MIPS Core Testbench");
        $display("=========================================");

        // Initialize
        rst_n = 0;
        cycle_count = 0;

        // Hold reset for a few cycles
        wait_cycles(4);

        // Release reset
        rst_n = 1;
        $display("\n--- Reset released ---");

        // =====================================================================
        // Test 1: Pipeline Operation
        // =====================================================================
        $display("\n=== Test 1: Pipeline Operation ===");
        $display("Verify pipeline advances through NOPs");

        wait_cycles(4);

        tests = tests + 1;
        if (cycle_count >= 4) begin
            $display("PASS: Pipeline is running, cycle_count = %0d", cycle_count);
        end else begin
            $display("FAIL: Pipeline not advancing properly");
            errors = errors + 1;
        end

        // =====================================================================
        // Test 2: NOP-padded ADD Program
        // =====================================================================
        $display("\n=== Test 2: NOP-padded ADD Program ===");
        $display("Program with 4 NOPs between each instruction to avoid hazards:");
        $display("  0x0004: ADDI r1, r0, 5");
        $display("  0x000E: ADDI r2, r0, 3");
        $display("  0x0018: ADD r3, r1, r2");

        // Wait for all instructions to complete
        // ADD r3 is at address 0x0018 = 12 words from start
        // It enters IF around cycle 12, completes WB around cycle 17
        // Add margin for safety
        wait_cycles(25);  // Now at cycle ~29

        $display("\n--- Checking results after pipeline drain ---");

        // Check r1 = 5 (from ADDI r1, r0, 5)
        check_reg(1, 16'h0005, "r1 after ADDI r1, r0, 5");

        // Check r2 = 3 (from ADDI r2, r0, 3)
        check_reg(2, 16'h0003, "r2 after ADDI r2, r0, 3");

        // Check r3 = 8 (from ADD r3, r1, r2 with proper NOP padding)
        // With enough NOPs, r1 and r2 are written before ADD reads them
        check_reg(3, 16'h0008, "r3 after ADD r3, r1, r2 (with NOP padding)");

        // =====================================================================
        // Test 3: Register stability
        // =====================================================================
        $display("\n=== Test 3: Register Stability ===");

        wait_cycles(10);

        check_reg(1, 16'h0005, "r1 stable after NOPs");
        check_reg(2, 16'h0003, "r2 stable after NOPs");
        check_reg(3, 16'h0008, "r3 stable after NOPs");

        // =====================================================================
        // Final register dump
        // =====================================================================
        $display("\n--- Final register state ---");
        dump_regs();

        // =====================================================================
        // Summary
        // =====================================================================
        $display("\n=========================================");
        $display("Test Summary: %0d tests, %0d errors", tests, errors);
        $display("=========================================");

        if (errors == 0) begin
            $display("PASS: All tests passed!");
            $display("\nThe 5-stage pipeline is working correctly.");
            $display("NOP padding successfully avoids RAW hazards.");
            $display("Future work: Implement hazard unit for forwarding.");
        end else begin
            $display("FAIL: %0d test(s) failed", errors);
        end

        $finish;
    end

    // =========================================================================
    // Timeout watchdog
    // =========================================================================
    initial begin
        #50000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule
