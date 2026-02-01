// =============================================================================
// Nano MIPS ID Stage Testbench
// =============================================================================
// Tests instruction decode, register read, immediate extension, targets
// =============================================================================

`timescale 1ns/1ps

`include "nanomips_defs.vh"

module tb_stage_id;

    // Clock and reset
    reg         clk;
    reg         rst_n;

    // IF/ID inputs
    reg  [15:0] id_instr;
    reg  [15:0] id_pc_plus_2;

    // WB stage inputs (for register file writeback)
    reg  [2:0]  wb_rd_addr;
    reg  [15:0] wb_rd_data;
    reg         wb_reg_write;

    // Outputs
    wire [2:0]  id_rs_addr;
    wire [2:0]  id_rt_addr;
    wire [2:0]  id_rd_addr;
    wire [15:0] id_rs_val;
    wire [15:0] id_rt_val;
    wire [15:0] id_imm_ext;
    wire [15:0] id_jump_target;
    wire [15:0] id_jr_target;
    wire [15:0] id_branch_offset;
    wire [3:0]  id_alu_op;
    wire        id_alu_src;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_mem_byte;
    wire        id_mem_unsigned;
    wire        id_reg_write;
    wire        id_mem_to_reg;
    wire        id_branch;
    wire        id_branch_ne;
    wire        id_jump;
    wire        id_jump_reg;
    wire        id_link;

    // Instantiate DUT
    stage_id uut (
        .clk(clk),
        .rst_n(rst_n),
        .id_instr(id_instr),
        .id_pc_plus_2(id_pc_plus_2),
        .wb_rd_addr(wb_rd_addr),
        .wb_rd_data(wb_rd_data),
        .wb_reg_write(wb_reg_write),
        .id_rs_addr(id_rs_addr),
        .id_rt_addr(id_rt_addr),
        .id_rd_addr(id_rd_addr),
        .id_rs_val(id_rs_val),
        .id_rt_val(id_rt_val),
        .id_imm_ext(id_imm_ext),
        .id_jump_target(id_jump_target),
        .id_jr_target(id_jr_target),
        .id_branch_offset(id_branch_offset),
        .id_alu_op(id_alu_op),
        .id_alu_src(id_alu_src),
        .id_mem_read(id_mem_read),
        .id_mem_write(id_mem_write),
        .id_mem_byte(id_mem_byte),
        .id_mem_unsigned(id_mem_unsigned),
        .id_reg_write(id_reg_write),
        .id_mem_to_reg(id_mem_to_reg),
        .id_branch(id_branch),
        .id_branch_ne(id_branch_ne),
        .id_jump(id_jump),
        .id_jump_reg(id_jump_reg),
        .id_link(id_link)
    );

    // Test counters
    integer pass_count = 0;
    integer fail_count = 0;

    // Clock generation
    initial clk = 0;
    always #5 clk = ~clk;

    // Helper tasks
    task check;
        input [63:0] msg;
        input [15:0] expected;
        input [15:0] actual;
    begin
        if (expected === actual) begin
            $display("PASS: %s = %04h", msg, actual);
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: %s expected %04h, got %04h", msg, expected, actual);
            fail_count = fail_count + 1;
        end
    end
    endtask

    task check3;
        input [63:0] msg;
        input [2:0] expected;
        input [2:0] actual;
    begin
        if (expected === actual) begin
            $display("PASS: %s = %0d", msg, actual);
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: %s expected %0d, got %0d", msg, expected, actual);
            fail_count = fail_count + 1;
        end
    end
    endtask

    task check1;
        input [63:0] msg;
        input expected;
        input actual;
    begin
        if (expected === actual) begin
            $display("PASS: %s = %b", msg, actual);
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: %s expected %b, got %b", msg, expected, actual);
            fail_count = fail_count + 1;
        end
    end
    endtask

    initial begin
        $display("=== ID Stage Testbench ===");
        $display("");

        // Initialize
        rst_n = 0;
        id_instr = 16'h0000;
        id_pc_plus_2 = 16'h0002;
        wb_rd_addr = 3'd0;
        wb_rd_data = 16'h0000;
        wb_reg_write = 1'b0;

        // Reset
        #20;
        rst_n = 1;
        #10;

        // =====================================================================
        // Test 1: Write values to registers via WB port
        // =====================================================================
        $display("--- Setup: Write to registers ---");

        // Write 0x1234 to r1
        @(negedge clk);
        wb_rd_addr = 3'd1;
        wb_rd_data = 16'h1234;
        wb_reg_write = 1'b1;
        @(posedge clk);
        @(negedge clk);

        // Write 0x5678 to r2
        wb_rd_addr = 3'd2;
        wb_rd_data = 16'h5678;
        @(posedge clk);
        @(negedge clk);

        // Write 0xABCD to r3
        wb_rd_addr = 3'd3;
        wb_rd_data = 16'hABCD;
        @(posedge clk);
        @(negedge clk);

        // Write 0xFFFF to r7 (ra)
        wb_rd_addr = 3'd7;
        wb_rd_data = 16'hFFFF;
        @(posedge clk);
        @(negedge clk);

        wb_reg_write = 1'b0;
        #10;

        // =====================================================================
        // Test 2: R-type instruction field extraction
        // =====================================================================
        $display("");
        $display("--- Test: R-type field extraction ---");

        // ADD r4, r1, r2  =>  0000 100 001 010 000  => 0x0850
        id_instr = 16'b0000_100_001_010_000;
        #1;
        check3("rs_addr       ", 3'd1, id_rs_addr);
        check3("rt_addr       ", 3'd2, id_rt_addr);
        check3("rd_addr       ", 3'd4, id_rd_addr);
        check("rs_val        ", 16'h1234, id_rs_val);
        check("rt_val        ", 16'h5678, id_rt_val);
        check1("reg_write     ", 1'b1, id_reg_write);
        check1("alu_src       ", 1'b0, id_alu_src);

        // =====================================================================
        // Test 3: I-type instruction - ADDI with positive immediate
        // =====================================================================
        $display("");
        $display("--- Test: ADDI positive immediate ---");

        // ADDI r5, r1, 10  =>  0001 101 001 001010  => 0x168A
        id_instr = 16'b0001_101_001_001010;
        #1;
        check3("rs_addr       ", 3'd1, id_rs_addr);
        check3("rd_addr       ", 3'd5, id_rd_addr);
        check("rs_val        ", 16'h1234, id_rs_val);
        check("imm_ext (pos) ", 16'h000A, id_imm_ext);  // Sign extended +10
        check1("alu_src       ", 1'b1, id_alu_src);

        // =====================================================================
        // Test 4: I-type instruction - ADDI with negative immediate
        // =====================================================================
        $display("");
        $display("--- Test: ADDI negative immediate ---");

        // ADDI r5, r2, -5  =>  0001 101 010 111011  => 0x16BB
        // imm6 = 111011 = -5 (two's complement)
        id_instr = 16'b0001_101_010_111011;
        #1;
        check("imm_ext (neg) ", 16'hFFFB, id_imm_ext);  // Sign extended -5

        // =====================================================================
        // Test 5: I-type instruction - ANDI (zero extension)
        // =====================================================================
        $display("");
        $display("--- Test: ANDI zero extension ---");

        // ANDI r5, r2, 63  =>  0010 101 010 111111  => 0x2ABF
        id_instr = 16'b0010_101_010_111111;
        #1;
        check("imm_ext (zero)", 16'h003F, id_imm_ext);  // Zero extended 63

        // =====================================================================
        // Test 6: LUI extension
        // =====================================================================
        $display("");
        $display("--- Test: LUI extension ---");

        // LUI r5, 0x3F  =>  0111 101 000 111111  => 0x743F
        id_instr = 16'b0111_101_000_111111;
        #1;
        check("imm_ext (LUI) ", 16'hFC00, id_imm_ext);  // 0x3F << 10 = 0xFC00

        // =====================================================================
        // Test 7: Jump target calculation
        // =====================================================================
        $display("");
        $display("--- Test: Jump target ---");

        // J 0x100  =>  1111 0 00100000000  => 0xF100
        // target11 = 0x100
        // PC+2 = 0x0002, so PC[15:12] = 0x0
        // target = { 0, 0x100, 0 } = 0x0200
        id_instr = 16'b1111_0_00100000000;
        id_pc_plus_2 = 16'h0002;
        #1;
        check("jump_target   ", 16'h0200, id_jump_target);
        check1("jump          ", 1'b1, id_jump);
        check1("link          ", 1'b0, id_link);

        // =====================================================================
        // Test 8: JAL target and link
        // =====================================================================
        $display("");
        $display("--- Test: JAL target and link ---");

        // JAL 0x100  =>  1111 1 00100000000  => 0xF900
        id_instr = 16'b1111_1_00100000000;
        #1;
        check("jump_target   ", 16'h0200, id_jump_target);
        check1("jump          ", 1'b1, id_jump);
        check1("link          ", 1'b1, id_link);
        check3("rd_addr (r7)  ", 3'd7, id_rd_addr);  // JAL writes to r7

        // =====================================================================
        // Test 9: Branch offset calculation
        // =====================================================================
        $display("");
        $display("--- Test: Branch offset ---");

        // BEQ r1, r2, +5  =>  1101 010 001 000101  => 0xD245
        // offset = 5 words = 10 bytes
        id_instr = 16'b1101_010_001_000101;
        #1;
        check("branch_offset ", 16'h000A, id_branch_offset);  // +5 words = +10 bytes
        check1("branch        ", 1'b1, id_branch);
        check1("branch_ne     ", 1'b0, id_branch_ne);

        // BNE r1, r2, -3  =>  1110 010 001 111101  => 0xE27D
        // offset = -3 words = -6 bytes
        id_instr = 16'b1110_010_001_111101;
        #1;
        check("branch_offset ", 16'hFFFA, id_branch_offset);  // -3 words = -6 bytes
        check1("branch        ", 1'b1, id_branch);
        check1("branch_ne     ", 1'b1, id_branch_ne);

        // =====================================================================
        // Test 10: JR target
        // =====================================================================
        $display("");
        $display("--- Test: JR target ---");

        // JR r7  =>  0000 000 111 000 111  => 0x01C7
        id_instr = 16'b0000_000_111_000_111;
        #1;
        check("jr_target     ", 16'hFFFF, id_jr_target);  // r7 value
        check1("jump_reg      ", 1'b1, id_jump_reg);

        // =====================================================================
        // Test 11: Load instruction
        // =====================================================================
        $display("");
        $display("--- Test: Load instruction ---");

        // LW r4, 4(r1)  =>  1000 100 001 000100  => 0x8444
        id_instr = 16'b1000_100_001_000100;
        #1;
        check3("rs_addr       ", 3'd1, id_rs_addr);
        check3("rd_addr       ", 3'd4, id_rd_addr);
        check("imm_ext       ", 16'h0004, id_imm_ext);
        check1("mem_read      ", 1'b1, id_mem_read);
        check1("mem_to_reg    ", 1'b1, id_mem_to_reg);
        check1("reg_write     ", 1'b1, id_reg_write);

        // =====================================================================
        // Test 12: Store instruction
        // =====================================================================
        $display("");
        $display("--- Test: Store instruction ---");

        // SW r3, -2(r1)  =>  1001 011 001 111110  => 0x967E
        id_instr = 16'b1001_011_001_111110;
        #1;
        check3("rs_addr       ", 3'd1, id_rs_addr);
        check3("rd_addr       ", 3'd3, id_rd_addr);  // Store data source
        check("imm_ext       ", 16'hFFFE, id_imm_ext);  // -2
        check1("mem_write     ", 1'b1, id_mem_write);
        check1("reg_write     ", 1'b0, id_reg_write);

        // =====================================================================
        // Test 13: Byte load/store
        // =====================================================================
        $display("");
        $display("--- Test: Byte operations ---");

        // LB r4, 1(r1)  =>  1010 100 001 000001  => 0xA441
        id_instr = 16'b1010_100_001_000001;
        #1;
        check1("mem_byte (LB) ", 1'b1, id_mem_byte);
        check1("mem_unsigned  ", 1'b0, id_mem_unsigned);

        // LBU r4, 1(r1)  =>  1011 100 001 000001  => 0xB441
        id_instr = 16'b1011_100_001_000001;
        #1;
        check1("mem_byte (LBU)", 1'b1, id_mem_byte);
        check1("mem_unsigned  ", 1'b1, id_mem_unsigned);

        // =====================================================================
        // Test 14: r0 always reads as zero
        // =====================================================================
        $display("");
        $display("--- Test: r0 reads zero ---");

        // ADD r4, r0, r1  =>  0000 100 000 001 000  => 0x0808
        id_instr = 16'b0000_100_000_001_000;
        #1;
        check("rs_val (r0)   ", 16'h0000, id_rs_val);  // r0 is zero

        // =====================================================================
        // Summary
        // =====================================================================
        $display("");
        $display("=== Test Summary ===");
        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);
        $display("");

        if (fail_count == 0) begin
            $display("All tests PASSED!");
        end else begin
            $display("Some tests FAILED!");
        end

        $finish;
    end

endmodule
