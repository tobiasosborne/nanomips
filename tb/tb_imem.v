// =============================================================================
// Instruction Memory Testbench
// =============================================================================

`timescale 1ns/1ps

// Define test program file
`define IMEM_INIT_FILE "tb/test_program.hex"

module tb_imem;

    // Clock and control
    reg clk = 0;
    reg en = 0;

    // Memory interface
    reg  [10:0] addr;
    wire [15:0] data;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // DUT
    imem dut (
        .clk(clk),
        .en(en),
        .addr(addr),
        .data(data)
    );

    // Clock generation (10ns period)
    always #5 clk = ~clk;

    // Check helper
    task check;
        input [15:0] expected;
        input [127:0] test_name;
    begin
        tests = tests + 1;
        if (data !== expected) begin
            $display("FAIL: %s", test_name);
            $display("  addr=%03x, got=%04x, expected=%04x", addr, data, expected);
            errors = errors + 1;
        end else begin
            $display("PASS: %s (addr=%03x, data=%04x)", test_name, addr, expected);
        end
    end
    endtask

    // Read and check helper - performs read cycle
    task read_check;
        input [10:0] read_addr;
        input [15:0] expected;
        input [127:0] test_name;
    begin
        addr = read_addr;
        @(posedge clk);  // Start read
        @(posedge clk);  // Data available (1-cycle latency)
        #1;
        check(expected, test_name);
    end
    endtask

    initial begin
        $dumpfile("build/tb_imem.vcd");
        $dumpvars(0, tb_imem);

        $display("=== Instruction Memory Testbench ===");
        $display("");

        // Initialize
        addr = 0;
        en = 1;

        // Wait for reset settling
        #20;

        // -------------------------------------------------------
        // Test reads from test program
        // Test program contains:
        //   0x0000: 0x1234
        //   0x0002: 0x5678
        //   0x0004: 0xABCD
        //   0x0006: 0xEF01
        //   Rest:   0x0000 (NOPs)
        // -------------------------------------------------------

        read_check(11'h000, 16'h1234, "Read word 0");
        read_check(11'h002, 16'h5678, "Read word 1");
        read_check(11'h004, 16'hABCD, "Read word 2");
        read_check(11'h006, 16'hEF01, "Read word 3");

        // -------------------------------------------------------
        // Test address decoding (word alignment)
        // Address 0x002 and 0x003 should both read word 1
        // -------------------------------------------------------
        read_check(11'h003, 16'h5678, "Odd addr reads same word");

        // -------------------------------------------------------
        // Test uninitialized memory (should be NOP = 0x0000)
        // -------------------------------------------------------
        read_check(11'h100, 16'h0000, "Uninitialized memory is NOP");
        read_check(11'h7FE, 16'h0000, "Last word is NOP");

        // -------------------------------------------------------
        // Test enable signal
        // -------------------------------------------------------
        en = 0;
        addr = 11'h000;
        @(posedge clk);  // Clock with en=0
        @(posedge clk);  // Another clock
        #1;
        // Data should hold last value (0x0000 from previous read)
        tests = tests + 1;
        if (data !== 16'h0000) begin
            $display("FAIL: Enable=0 holds data");
            errors = errors + 1;
        end else begin
            $display("PASS: Enable=0 holds data");
        end

        // -------------------------------------------------------
        // Summary
        // -------------------------------------------------------
        $display("");
        $display("=== Test Summary ===");
        $display("Tests: %0d, Errors: %0d", tests, errors);
        if (errors == 0) begin
            $display("PASS: All tests passed!");
        end else begin
            $display("FAIL: %0d test(s) failed", errors);
        end

        $finish;
    end

endmodule
