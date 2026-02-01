// =============================================================================
// Register File Testbench
// =============================================================================

`timescale 1ns/1ps

module tb_regfile;

    // Clock and reset
    reg clk = 0;
    reg rst_n = 0;

    // Read ports
    reg  [2:0]  rs_addr;
    wire [15:0] rs_data;
    reg  [2:0]  rt_addr;
    wire [15:0] rt_data;

    // Write port
    reg  [2:0]  rd_addr;
    reg  [15:0] rd_data;
    reg         reg_write;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // DUT
    regfile dut (
        .clk(clk),
        .rst_n(rst_n),
        .rs_addr(rs_addr),
        .rs_data(rs_data),
        .rt_addr(rt_addr),
        .rt_data(rt_data),
        .rd_addr(rd_addr),
        .rd_data(rd_data),
        .reg_write(reg_write)
    );

    // Clock generation (10ns period)
    always #5 clk = ~clk;

    // Check helper
    task check;
        input [15:0] expected_rs;
        input [15:0] expected_rt;
        input [127:0] test_name;
    begin
        tests = tests + 1;
        if (rs_data !== expected_rs || rt_data !== expected_rt) begin
            $display("FAIL: %s", test_name);
            $display("  rs[%d] = %04x (expected %04x)", rs_addr, rs_data, expected_rs);
            $display("  rt[%d] = %04x (expected %04x)", rt_addr, rt_data, expected_rt);
            errors = errors + 1;
        end else begin
            $display("PASS: %s", test_name);
        end
    end
    endtask

    initial begin
        $dumpfile("build/tb_regfile.vcd");
        $dumpvars(0, tb_regfile);

        $display("=== Register File Testbench ===");
        $display("");

        // Initialize
        rs_addr = 0;
        rt_addr = 0;
        rd_addr = 0;
        rd_data = 0;
        reg_write = 0;

        // Release reset
        #20 rst_n = 1;
        #10;

        // -------------------------------------------------------
        // Test 1: r0 always reads zero
        // -------------------------------------------------------
        rs_addr = 3'd0;
        rt_addr = 3'd0;
        #1;
        check(16'h0000, 16'h0000, "r0 reads zero initially");

        // -------------------------------------------------------
        // Test 2: Write to r0 should be ignored
        // -------------------------------------------------------
        rd_addr = 3'd0;
        rd_data = 16'hDEAD;
        reg_write = 1;
        @(posedge clk); #1;
        reg_write = 0;
        #1;
        check(16'h0000, 16'h0000, "Write to r0 ignored");

        // -------------------------------------------------------
        // Test 3: Write to r1, read back
        // -------------------------------------------------------
        rd_addr = 3'd1;
        rd_data = 16'hCAFE;
        reg_write = 1;
        @(posedge clk); #1;
        reg_write = 0;

        rs_addr = 3'd1;
        rt_addr = 3'd0;
        #1;
        check(16'hCAFE, 16'h0000, "Write r1=CAFE, read back");

        // -------------------------------------------------------
        // Test 4: Write to multiple registers
        // -------------------------------------------------------
        // Write r2
        rd_addr = 3'd2;
        rd_data = 16'h1234;
        reg_write = 1;
        @(posedge clk); #1;

        // Write r3
        rd_addr = 3'd3;
        rd_data = 16'h5678;
        @(posedge clk); #1;

        // Write r7 (ra)
        rd_addr = 3'd7;
        rd_data = 16'hABCD;
        @(posedge clk); #1;
        reg_write = 0;

        // Read r2 and r3 simultaneously
        rs_addr = 3'd2;
        rt_addr = 3'd3;
        #1;
        check(16'h1234, 16'h5678, "Dual read r2 and r3");

        // Read r7
        rs_addr = 3'd7;
        rt_addr = 3'd1;
        #1;
        check(16'hABCD, 16'hCAFE, "Read r7 and r1");

        // -------------------------------------------------------
        // Test 5: Write-first forwarding
        // When reading same register being written, get new value
        // -------------------------------------------------------
        rd_addr = 3'd5;
        rd_data = 16'hBEEF;
        reg_write = 1;
        rs_addr = 3'd5;
        rt_addr = 3'd5;
        #1;
        check(16'hBEEF, 16'hBEEF, "Write-first forwarding (same cycle)");
        @(posedge clk); #1;
        reg_write = 0;

        // Verify it was actually written
        #1;
        check(16'hBEEF, 16'hBEEF, "Value persisted after write");

        // -------------------------------------------------------
        // Test 6: Write-first with r0 read
        // Writing r5 while reading r0 should still give 0 for r0
        // -------------------------------------------------------
        rd_addr = 3'd5;
        rd_data = 16'hFACE;
        reg_write = 1;
        rs_addr = 3'd0;
        rt_addr = 3'd5;
        #1;
        check(16'h0000, 16'hFACE, "Write-first: r0 still zero, rt forwarded");
        @(posedge clk); #1;
        reg_write = 0;

        // -------------------------------------------------------
        // Test 7: All registers (except r0) can store values
        // -------------------------------------------------------
        // Write different values to r1-r7
        // Set values on negedge to give setup time before posedge
        @(negedge clk);
        reg_write = 1;
        rd_addr = 3'd1; rd_data = 16'h1111;
        @(negedge clk); rd_addr = 3'd2; rd_data = 16'h2222;
        @(negedge clk); rd_addr = 3'd3; rd_data = 16'h3333;
        @(negedge clk); rd_addr = 3'd4; rd_data = 16'h4444;
        @(negedge clk); rd_addr = 3'd5; rd_data = 16'h5555;
        @(negedge clk); rd_addr = 3'd6; rd_data = 16'h6666;
        @(negedge clk); rd_addr = 3'd7; rd_data = 16'h7777;
        @(negedge clk); reg_write = 0;
        #1;

        // Verify each register
        rs_addr = 3'd1; rt_addr = 3'd2; #1;
        check(16'h1111, 16'h2222, "r1=1111, r2=2222");

        rs_addr = 3'd3; rt_addr = 3'd4; #1;
        check(16'h3333, 16'h4444, "r3=3333, r4=4444");

        rs_addr = 3'd5; rt_addr = 3'd6; #1;
        check(16'h5555, 16'h6666, "r5=5555, r6=6666");

        rs_addr = 3'd7; rt_addr = 3'd0; #1;
        check(16'h7777, 16'h0000, "r7=7777, r0=0000");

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
