// =============================================================================
// Nano MIPS EX/MEM Pipeline Register
// =============================================================================
// Holds execution results and control signals between EX and MEM stages
// - Supports flush (for exceptions or branch mispredictions)
// =============================================================================

`include "nanomips_defs.vh"

module ex_mem_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        flush,           // Insert bubble

    // From EX stage: addresses (for forwarding)
    input  wire [2:0]  ex_rd_addr,      // Destination register address

    // From EX stage: data
    input  wire [15:0] ex_alu_result,   // ALU result (or link address)
    input  wire [15:0] ex_store_data,   // Data for store instructions

    // From EX stage: control signals for MEM
    input  wire        ex_mem_read,     // Memory read enable
    input  wire        ex_mem_write,    // Memory write enable
    input  wire        ex_mem_byte,     // Byte access (vs word)
    input  wire        ex_mem_unsigned, // Zero-extend loaded byte (LBU)

    // From EX stage: control signals for WB
    input  wire        ex_reg_write,    // Register write enable
    input  wire        ex_mem_to_reg,   // 0=ALU result, 1=memory data

    // To MEM stage: addresses
    output reg  [2:0]  mem_rd_addr,

    // To MEM stage: data
    output reg  [15:0] mem_alu_result,
    output reg  [15:0] mem_store_data,

    // To MEM stage: control signals for MEM
    output reg         mem_mem_read,
    output reg         mem_mem_write,
    output reg         mem_mem_byte,
    output reg         mem_mem_unsigned,

    // To MEM stage: control signals for WB
    output reg         mem_reg_write,
    output reg         mem_mem_to_reg
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset: clear all
            mem_rd_addr      <= 3'd0;
            mem_alu_result   <= 16'd0;
            mem_store_data   <= 16'd0;
            mem_mem_read     <= 1'b0;
            mem_mem_write    <= 1'b0;
            mem_mem_byte     <= 1'b0;
            mem_mem_unsigned <= 1'b0;
            mem_reg_write    <= 1'b0;
            mem_mem_to_reg   <= 1'b0;
        end else if (flush) begin
            // Flush: insert bubble (clear control signals)
            mem_rd_addr      <= 3'd0;
            mem_alu_result   <= 16'd0;
            mem_store_data   <= 16'd0;
            mem_mem_read     <= 1'b0;
            mem_mem_write    <= 1'b0;
            mem_mem_byte     <= 1'b0;
            mem_mem_unsigned <= 1'b0;
            mem_reg_write    <= 1'b0;
            mem_mem_to_reg   <= 1'b0;
        end else begin
            // Normal operation: pass through
            mem_rd_addr      <= ex_rd_addr;
            mem_alu_result   <= ex_alu_result;
            mem_store_data   <= ex_store_data;
            mem_mem_read     <= ex_mem_read;
            mem_mem_write    <= ex_mem_write;
            mem_mem_byte     <= ex_mem_byte;
            mem_mem_unsigned <= ex_mem_unsigned;
            mem_reg_write    <= ex_reg_write;
            mem_mem_to_reg   <= ex_mem_to_reg;
        end
    end

endmodule
