// =============================================================================
// Nano MIPS Control Unit Testbench
// =============================================================================
// Tests all 24 instruction decodes
// =============================================================================

`timescale 1ns/1ps

`include "nanomips_defs.vh"

module tb_control;

    // Inputs
    reg  [3:0]  opcode;
    reg  [2:0]  func;
    reg         link_bit;

    // Outputs
    wire [3:0]  alu_op;
    wire        alu_src;
    wire        mem_read;
    wire        mem_write;
    wire        mem_byte;
    wire        mem_unsigned;
    wire        reg_write;
    wire        mem_to_reg;
    wire        branch;
    wire        branch_ne;
    wire        jump;
    wire        jump_reg;
    wire        link;

    // Instantiate control unit
    control uut (
        .opcode(opcode),
        .func(func),
        .link_bit(link_bit),
        .alu_op(alu_op),
        .alu_src(alu_src),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_byte(mem_byte),
        .mem_unsigned(mem_unsigned),
        .reg_write(reg_write),
        .mem_to_reg(mem_to_reg),
        .branch(branch),
        .branch_ne(branch_ne),
        .jump(jump),
        .jump_reg(jump_reg),
        .link(link)
    );

    // Test counters
    integer pass_count = 0;
    integer fail_count = 0;

    // Test task
    task check_control;
        input [63:0] test_name;
        input [3:0]  exp_alu_op;
        input        exp_alu_src;
        input        exp_mem_read;
        input        exp_mem_write;
        input        exp_mem_byte;
        input        exp_mem_unsigned;
        input        exp_reg_write;
        input        exp_mem_to_reg;
        input        exp_branch;
        input        exp_branch_ne;
        input        exp_jump;
        input        exp_jump_reg;
        input        exp_link;
    begin
        #1; // Allow combinational logic to settle
        if (alu_op === exp_alu_op &&
            alu_src === exp_alu_src &&
            mem_read === exp_mem_read &&
            mem_write === exp_mem_write &&
            mem_byte === exp_mem_byte &&
            mem_unsigned === exp_mem_unsigned &&
            reg_write === exp_reg_write &&
            mem_to_reg === exp_mem_to_reg &&
            branch === exp_branch &&
            branch_ne === exp_branch_ne &&
            jump === exp_jump &&
            jump_reg === exp_jump_reg &&
            link === exp_link) begin
            $display("PASS: %s", test_name);
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL: %s", test_name);
            $display("  Expected: alu_op=%b alu_src=%b mem_read=%b mem_write=%b mem_byte=%b mem_unsigned=%b",
                     exp_alu_op, exp_alu_src, exp_mem_read, exp_mem_write, exp_mem_byte, exp_mem_unsigned);
            $display("           reg_write=%b mem_to_reg=%b branch=%b branch_ne=%b jump=%b jump_reg=%b link=%b",
                     exp_reg_write, exp_mem_to_reg, exp_branch, exp_branch_ne, exp_jump, exp_jump_reg, exp_link);
            $display("  Got:      alu_op=%b alu_src=%b mem_read=%b mem_write=%b mem_byte=%b mem_unsigned=%b",
                     alu_op, alu_src, mem_read, mem_write, mem_byte, mem_unsigned);
            $display("           reg_write=%b mem_to_reg=%b branch=%b branch_ne=%b jump=%b jump_reg=%b link=%b",
                     reg_write, mem_to_reg, branch, branch_ne, jump, jump_reg, link);
            fail_count = fail_count + 1;
        end
    end
    endtask

    initial begin
        $display("=== Control Unit Testbench ===");
        $display("");

        // Default inputs
        func = 3'b000;
        link_bit = 1'b0;

        // =====================================================================
        // R-Type Instructions (opcode = 0000)
        // =====================================================================
        $display("--- R-Type Instructions ---");

        // ADD: rd <- rs + rt
        opcode = `OP_RTYPE; func = `FUNC_ADD;
        //                          alu_op    src  mr  mw  mb  mu  rw  mtr br  bne jmp jr  lnk
        check_control("ADD       ", `ALU_ADD, 0,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // SUB: rd <- rs - rt
        func = `FUNC_SUB;
        check_control("SUB       ", `ALU_SUB, 0,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // AND: rd <- rs & rt
        func = `FUNC_AND;
        check_control("AND       ", `ALU_AND, 0,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // OR: rd <- rs | rt
        func = `FUNC_OR;
        check_control("OR        ", `ALU_OR,  0,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // XOR: rd <- rs ^ rt
        func = `FUNC_XOR;
        check_control("XOR       ", `ALU_XOR, 0,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // SLT: rd <- (rs < rt) signed
        func = `FUNC_SLT;
        check_control("SLT       ", `ALU_SLT, 0,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // SLTU: rd <- (rs < rt) unsigned
        func = `FUNC_SLTU;
        check_control("SLTU      ", `ALU_SLTU,0,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // JR: PC <- rs
        func = `FUNC_JR;
        check_control("JR        ", `ALU_PASS_A,0, 0,  0,  0,  0,  0,  0,  0,  0,  0,  1,  0);

        // =====================================================================
        // I-Type ALU Instructions
        // =====================================================================
        $display("");
        $display("--- I-Type ALU Instructions ---");

        // ADDI: rd <- rs + sign_ext(imm)
        opcode = `OP_ADDI; func = 3'b000;
        check_control("ADDI      ", `ALU_ADD, 1,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // ANDI: rd <- rs & zero_ext(imm)
        opcode = `OP_ANDI;
        check_control("ANDI      ", `ALU_AND, 1,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // ORI: rd <- rs | zero_ext(imm)
        opcode = `OP_ORI;
        check_control("ORI       ", `ALU_OR,  1,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // XORI: rd <- rs ^ zero_ext(imm)
        opcode = `OP_XORI;
        check_control("XORI      ", `ALU_XOR, 1,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // SLTI: rd <- (rs < sign_ext(imm)) signed
        opcode = `OP_SLTI;
        check_control("SLTI      ", `ALU_SLT, 1,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // SLTIU: rd <- (rs < sign_ext(imm)) unsigned
        opcode = `OP_SLTIU;
        check_control("SLTIU     ", `ALU_SLTU,1,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // LUI: rd <- imm << 10
        opcode = `OP_LUI;
        check_control("LUI       ", `ALU_LUI, 1,   0,  0,  0,  0,  1,  0,  0,  0,  0,  0,  0);

        // =====================================================================
        // Load/Store Instructions
        // =====================================================================
        $display("");
        $display("--- Load/Store Instructions ---");

        // LW: rd <- mem[rs + sign_ext(imm)]
        opcode = `OP_LW;
        check_control("LW        ", `ALU_ADD, 1,   1,  0,  0,  0,  1,  1,  0,  0,  0,  0,  0);

        // SW: mem[rs + sign_ext(imm)] <- rd
        opcode = `OP_SW;
        check_control("SW        ", `ALU_ADD, 1,   0,  1,  0,  0,  0,  0,  0,  0,  0,  0,  0);

        // LB: rd <- sign_ext(mem8[rs + sign_ext(imm)])
        opcode = `OP_LB;
        check_control("LB        ", `ALU_ADD, 1,   1,  0,  1,  0,  1,  1,  0,  0,  0,  0,  0);

        // LBU: rd <- zero_ext(mem8[rs + sign_ext(imm)])
        opcode = `OP_LBU;
        check_control("LBU       ", `ALU_ADD, 1,   1,  0,  1,  1,  1,  1,  0,  0,  0,  0,  0);

        // SB: mem8[rs + sign_ext(imm)] <- rd[7:0]
        opcode = `OP_SB;
        check_control("SB        ", `ALU_ADD, 1,   0,  1,  1,  0,  0,  0,  0,  0,  0,  0,  0);

        // =====================================================================
        // Branch Instructions
        // =====================================================================
        $display("");
        $display("--- Branch Instructions ---");

        // BEQ: if (rs == rd) PC <- PC + offset
        opcode = `OP_BEQ;
        check_control("BEQ       ", `ALU_SUB, 0,   0,  0,  0,  0,  0,  0,  1,  0,  0,  0,  0);

        // BNE: if (rs != rd) PC <- PC + offset
        opcode = `OP_BNE;
        check_control("BNE       ", `ALU_SUB, 0,   0,  0,  0,  0,  0,  0,  1,  1,  0,  0,  0);

        // =====================================================================
        // Jump Instructions
        // =====================================================================
        $display("");
        $display("--- Jump Instructions ---");

        // J: PC <- target
        opcode = `OP_JUMP; link_bit = 1'b0;
        check_control("J         ", `ALU_ADD, 0,   0,  0,  0,  0,  0,  0,  0,  0,  1,  0,  0);

        // JAL: r7 <- PC+4, PC <- target
        opcode = `OP_JUMP; link_bit = 1'b1;
        check_control("JAL       ", `ALU_ADD, 0,   0,  0,  0,  0,  1,  0,  0,  0,  1,  0,  1);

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
