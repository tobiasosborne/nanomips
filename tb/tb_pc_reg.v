// =============================================================================
// PC Register Testbench
// =============================================================================

`timescale 1ns/1ps

module tb_pc_reg;

    // Clock and reset
    reg clk = 0;
    reg rst_n = 0;

    // Control signals
    reg        stall;
    reg [1:0]  pc_sel;
    reg [15:0] branch_target;
    reg [15:0] jump_target;
    reg [15:0] jr_target;

    // Outputs
    wire [15:0] pc;
    wire [15:0] pc_plus_2;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // PC select values
    localparam PC_SEL_SEQ    = 2'b00;
    localparam PC_SEL_BRANCH = 2'b01;
    localparam PC_SEL_JUMP   = 2'b10;
    localparam PC_SEL_JR     = 2'b11;

    // DUT
    pc_reg dut (
        .clk(clk),
        .rst_n(rst_n),
        .stall(stall),
        .pc_sel(pc_sel),
        .branch_target(branch_target),
        .jump_target(jump_target),
        .jr_target(jr_target),
        .pc(pc),
        .pc_plus_2(pc_plus_2)
    );

    // Clock generation (10ns period)
    always #5 clk = ~clk;

    // Check helper
    task check_pc;
        input [15:0] expected_pc;
        input [127:0] test_name;
    begin
        tests = tests + 1;
        if (pc !== expected_pc) begin
            $display("FAIL: %s", test_name);
            $display("  got PC=%04x, expected=%04x", pc, expected_pc);
            errors = errors + 1;
        end else begin
            $display("PASS: %s (PC=%04x)", test_name, pc);
        end
    end
    endtask

    // Advance one clock
    task cycle;
    begin
        @(posedge clk);
        #1;
    end
    endtask

    initial begin
        $dumpfile("build/tb_pc_reg.vcd");
        $dumpvars(0, tb_pc_reg);

        $display("=== PC Register Testbench ===");
        $display("");

        // Initialize
        stall = 0;
        pc_sel = PC_SEL_SEQ;
        branch_target = 16'h0000;
        jump_target = 16'h0000;
        jr_target = 16'h0000;

        // -------------------------------------------------------
        // Test 1: Reset
        // -------------------------------------------------------
        $display("--- Test: Reset ---");
        #20;
        rst_n = 1;
        cycle();
        check_pc(16'h0002, "After reset, first increment");

        // Verify pc_plus_2
        tests = tests + 1;
        if (pc_plus_2 !== 16'h0004) begin
            $display("FAIL: pc_plus_2 should be PC+2");
            errors = errors + 1;
        end else begin
            $display("PASS: pc_plus_2 = %04x", pc_plus_2);
        end

        // -------------------------------------------------------
        // Test 2: Sequential increment
        // -------------------------------------------------------
        $display("--- Test: Sequential ---");
        cycle();
        check_pc(16'h0004, "Sequential PC=0x0004");
        cycle();
        check_pc(16'h0006, "Sequential PC=0x0006");
        cycle();
        check_pc(16'h0008, "Sequential PC=0x0008");

        // -------------------------------------------------------
        // Test 3: Stall
        // -------------------------------------------------------
        $display("--- Test: Stall ---");
        stall = 1;
        cycle();
        check_pc(16'h0008, "Stall holds PC");
        cycle();
        check_pc(16'h0008, "Stall still holds PC");
        stall = 0;
        cycle();
        check_pc(16'h000A, "After stall, PC advances");

        // -------------------------------------------------------
        // Test 4: Branch
        // -------------------------------------------------------
        $display("--- Test: Branch ---");
        branch_target = 16'h0100;
        pc_sel = PC_SEL_BRANCH;
        cycle();
        check_pc(16'h0100, "Branch to 0x0100");
        pc_sel = PC_SEL_SEQ;
        cycle();
        check_pc(16'h0102, "Sequential after branch");

        // -------------------------------------------------------
        // Test 5: Jump
        // -------------------------------------------------------
        $display("--- Test: Jump ---");
        jump_target = 16'h0200;
        pc_sel = PC_SEL_JUMP;
        cycle();
        check_pc(16'h0200, "Jump to 0x0200");
        pc_sel = PC_SEL_SEQ;
        cycle();
        check_pc(16'h0202, "Sequential after jump");

        // -------------------------------------------------------
        // Test 6: Jump Register
        // -------------------------------------------------------
        $display("--- Test: JR ---");
        jr_target = 16'h0400;
        pc_sel = PC_SEL_JR;
        cycle();
        check_pc(16'h0400, "JR to 0x0400");
        pc_sel = PC_SEL_SEQ;
        cycle();
        check_pc(16'h0402, "Sequential after JR");

        // -------------------------------------------------------
        // Test 7: Stall during branch
        // -------------------------------------------------------
        $display("--- Test: Stall During Branch ---");
        branch_target = 16'h0500;
        pc_sel = PC_SEL_BRANCH;
        stall = 1;
        cycle();
        check_pc(16'h0402, "Stall prevents branch");
        stall = 0;
        cycle();
        check_pc(16'h0500, "Branch after stall released");
        pc_sel = PC_SEL_SEQ;

        // -------------------------------------------------------
        // Test 8: Reset during operation
        // -------------------------------------------------------
        $display("--- Test: Reset During Operation ---");
        cycle();
        cycle();
        rst_n = 0;
        #10;
        check_pc(16'h0000, "Reset clears PC");
        rst_n = 1;
        cycle();
        check_pc(16'h0002, "PC advances after reset");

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
