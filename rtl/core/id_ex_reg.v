// =============================================================================
// Nano MIPS ID/EX Pipeline Register
// =============================================================================
// Holds decoded instruction and control signals between ID and EX stages
// - Supports flush (insert bubble on branch taken or hazard)
// =============================================================================

`include "nanomips_defs.vh"

module id_ex_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        flush,         // Insert bubble (branch taken, stall)

    // From ID stage: register addresses (for hazard detection)
    input  wire [2:0]  id_rs_addr,
    input  wire [2:0]  id_rt_addr,
    input  wire [2:0]  id_rd_addr,

    // From ID stage: register values
    input  wire [15:0] id_rs_val,
    input  wire [15:0] id_rt_val,

    // From ID stage: immediate and targets
    input  wire [15:0] id_imm_ext,
    input  wire [15:0] id_pc_plus_2,
    input  wire [15:0] id_branch_offset,

    // From ID stage: control signals
    input  wire [3:0]  id_alu_op,
    input  wire        id_alu_src,
    input  wire        id_mem_read,
    input  wire        id_mem_write,
    input  wire        id_mem_byte,
    input  wire        id_mem_unsigned,
    input  wire        id_reg_write,
    input  wire        id_mem_to_reg,
    input  wire        id_branch,
    input  wire        id_branch_ne,
    input  wire        id_link,

    // To EX stage: register addresses
    output reg  [2:0]  ex_rs_addr,
    output reg  [2:0]  ex_rt_addr,
    output reg  [2:0]  ex_rd_addr,

    // To EX stage: register values
    output reg  [15:0] ex_rs_val,
    output reg  [15:0] ex_rt_val,

    // To EX stage: immediate and targets
    output reg  [15:0] ex_imm_ext,
    output reg  [15:0] ex_pc_plus_2,
    output reg  [15:0] ex_branch_offset,

    // To EX stage: control signals
    output reg  [3:0]  ex_alu_op,
    output reg         ex_alu_src,
    output reg         ex_mem_read,
    output reg         ex_mem_write,
    output reg         ex_mem_byte,
    output reg         ex_mem_unsigned,
    output reg         ex_reg_write,
    output reg         ex_mem_to_reg,
    output reg         ex_branch,
    output reg         ex_branch_ne,
    output reg         ex_link
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset: clear all (insert NOP)
            ex_rs_addr      <= 3'd0;
            ex_rt_addr      <= 3'd0;
            ex_rd_addr      <= 3'd0;
            ex_rs_val       <= 16'd0;
            ex_rt_val       <= 16'd0;
            ex_imm_ext      <= 16'd0;
            ex_pc_plus_2    <= 16'd0;
            ex_branch_offset<= 16'd0;
            ex_alu_op       <= `ALU_ADD;
            ex_alu_src      <= 1'b0;
            ex_mem_read     <= 1'b0;
            ex_mem_write    <= 1'b0;
            ex_mem_byte     <= 1'b0;
            ex_mem_unsigned <= 1'b0;
            ex_reg_write    <= 1'b0;
            ex_mem_to_reg   <= 1'b0;
            ex_branch       <= 1'b0;
            ex_branch_ne    <= 1'b0;
            ex_link         <= 1'b0;
        end else if (flush) begin
            // Flush: insert bubble (clear control signals, keep addresses for debug)
            ex_rs_addr      <= 3'd0;
            ex_rt_addr      <= 3'd0;
            ex_rd_addr      <= 3'd0;
            ex_rs_val       <= 16'd0;
            ex_rt_val       <= 16'd0;
            ex_imm_ext      <= 16'd0;
            ex_pc_plus_2    <= 16'd0;
            ex_branch_offset<= 16'd0;
            ex_alu_op       <= `ALU_ADD;
            ex_alu_src      <= 1'b0;
            ex_mem_read     <= 1'b0;
            ex_mem_write    <= 1'b0;
            ex_mem_byte     <= 1'b0;
            ex_mem_unsigned <= 1'b0;
            ex_reg_write    <= 1'b0;
            ex_mem_to_reg   <= 1'b0;
            ex_branch       <= 1'b0;
            ex_branch_ne    <= 1'b0;
            ex_link         <= 1'b0;
        end else begin
            // Normal operation: pass through
            ex_rs_addr      <= id_rs_addr;
            ex_rt_addr      <= id_rt_addr;
            ex_rd_addr      <= id_rd_addr;
            ex_rs_val       <= id_rs_val;
            ex_rt_val       <= id_rt_val;
            ex_imm_ext      <= id_imm_ext;
            ex_pc_plus_2    <= id_pc_plus_2;
            ex_branch_offset<= id_branch_offset;
            ex_alu_op       <= id_alu_op;
            ex_alu_src      <= id_alu_src;
            ex_mem_read     <= id_mem_read;
            ex_mem_write    <= id_mem_write;
            ex_mem_byte     <= id_mem_byte;
            ex_mem_unsigned <= id_mem_unsigned;
            ex_reg_write    <= id_reg_write;
            ex_mem_to_reg   <= id_mem_to_reg;
            ex_branch       <= id_branch;
            ex_branch_ne    <= id_branch_ne;
            ex_link         <= id_link;
        end
    end

endmodule
