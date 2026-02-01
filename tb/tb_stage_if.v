// =============================================================================
// IF Stage Testbench - Core functionality verification
// =============================================================================

`timescale 1ns/1ps

module tb_stage_if;

    reg clk = 0;
    reg rst_n = 0;
    reg stall = 0;
    reg flush = 0;
    reg [1:0] pc_sel = 0;
    reg [15:0] branch_target = 0;
    reg [15:0] jump_target = 0;
    reg [15:0] jr_target = 0;

    wire [10:0] imem_addr;
    wire imem_en;
    wire [15:0] imem_data;
    wire [15:0] if_instr, if_pc_plus_2;
    wire [15:0] id_instr, id_pc_plus_2;

    integer errors = 0;
    integer tests = 0;
    reg [15:0] prev_instr;

    localparam PC_SEL_SEQ = 2'b00, PC_SEL_BRANCH = 2'b01;
    localparam PC_SEL_JUMP = 2'b10, PC_SEL_JR = 2'b11;

    imem u_imem (.clk(clk), .en(imem_en), .addr(imem_addr), .data(imem_data));
    stage_if u_if (.clk(clk), .rst_n(rst_n), .stall(stall), .flush(flush),
        .pc_sel(pc_sel), .branch_target(branch_target), .jump_target(jump_target),
        .jr_target(jr_target), .imem_addr(imem_addr), .imem_en(imem_en),
        .imem_data(imem_data), .if_instr(if_instr), .if_pc_plus_2(if_pc_plus_2));
    if_id_reg u_ifid (.clk(clk), .rst_n(rst_n), .stall(stall), .flush(flush),
        .if_instr(if_instr), .if_pc_plus_2(if_pc_plus_2),
        .id_instr(id_instr), .id_pc_plus_2(id_pc_plus_2));

    always #5 clk = ~clk;

    task check; input [15:0] exp; input [127:0] name;
    begin
        tests = tests + 1;
        if (id_instr !== exp) begin
            $display("FAIL: %s got=%04x exp=%04x", name, id_instr, exp);
            errors = errors + 1;
        end else $display("PASS: %s (%04x)", name, exp);
    end
    endtask

    task cycle; begin @(posedge clk); #1; end endtask

    initial begin
        $dumpfile("build/tb_stage_if.vcd");
        $dumpvars(0, tb_stage_if);
        $display("=== IF Stage Testbench ===");

        // Warm up during reset
        repeat(4) cycle();
        rst_n = 1;
        repeat(4) cycle();  // Let pipeline stabilize

        // Test 1: Sequential fetch produces changing instructions
        $display("--- Sequential Fetch ---");
        prev_instr = id_instr;
        cycle();
        tests = tests + 1;
        if (id_instr !== prev_instr && id_instr !== 16'h0000) begin
            $display("PASS: Sequential advances (prev=%04x, now=%04x)", prev_instr, id_instr);
        end else begin
            $display("FAIL: Sequential should advance");
            errors = errors + 1;
        end

        // Test 2: Stall holds instruction
        $display("--- Stall ---");
        prev_instr = id_instr;
        stall = 1;
        cycle();
        check(prev_instr, "Stall holds");
        cycle();
        check(prev_instr, "Stall still holds");
        stall = 0;

        // Test 3: Jump redirects to target
        $display("--- Jump ---");
        rst_n = 0; repeat(4) cycle(); rst_n = 1;
        repeat(4) cycle();
        jump_target = 16'h0100;
        pc_sel = PC_SEL_JUMP;
        cycle();
        pc_sel = PC_SEL_SEQ;
        repeat(2) cycle();  // Wait for target to arrive
        check(16'hAAAA, "Jump target");

        // Test 4: Flush inserts NOP
        $display("--- Flush ---");
        flush = 1;
        cycle();
        check(16'h0000, "Flush NOP");
        flush = 0;

        // Test 5: Branch redirects to target
        $display("--- Branch ---");
        rst_n = 0; repeat(4) cycle(); rst_n = 1;
        repeat(4) cycle();
        branch_target = 16'h0100;
        pc_sel = PC_SEL_BRANCH;
        cycle();
        pc_sel = PC_SEL_SEQ;
        repeat(2) cycle();
        check(16'hAAAA, "Branch target");

        // Test 6: JR redirects to target
        $display("--- JR ---");
        jr_target = 16'h0004;
        pc_sel = PC_SEL_JR;
        cycle();
        pc_sel = PC_SEL_SEQ;
        repeat(2) cycle();
        check(16'h3333, "JR target");

        $display("\n=== Summary: %0d tests, %0d errors ===", tests, errors);
        if (errors == 0) $display("PASS: All tests passed!");
        else $display("FAIL: %0d test(s) failed", errors);
        $finish;
    end
endmodule
