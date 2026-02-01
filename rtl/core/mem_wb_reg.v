// =============================================================================
// Nano MIPS MEM/WB Pipeline Register
// =============================================================================
// Holds memory access results and control signals between MEM and WB stages
// - Passes through ALU result for non-load instructions
// - Passes through loaded data for load instructions
// - Control signals determine writeback behavior
// =============================================================================

`include "nanomips_defs.vh"

module mem_wb_reg (
    input  wire        clk,
    input  wire        rst_n,

    // From MEM stage: addresses
    input  wire [2:0]  mem_rd_addr,      // Destination register address

    // From MEM stage: data
    input  wire [15:0] mem_alu_result,   // ALU result (for non-load instructions)
    input  wire [15:0] mem_mem_data,     // Data from memory (for load instructions)

    // From MEM stage: control signals for WB
    input  wire        mem_reg_write,    // Register write enable
    input  wire        mem_mem_to_reg,   // 0=ALU result, 1=memory data

    // To WB stage: addresses (also used for forwarding detection)
    output reg  [2:0]  wb_rd_addr,

    // To WB stage: data
    output reg  [15:0] wb_alu_result,
    output reg  [15:0] wb_mem_data,

    // To WB stage: control signals
    output reg         wb_reg_write,
    output reg         wb_mem_to_reg
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset: clear all
            wb_rd_addr     <= 3'd0;
            wb_alu_result  <= 16'd0;
            wb_mem_data    <= 16'd0;
            wb_reg_write   <= 1'b0;
            wb_mem_to_reg  <= 1'b0;
        end else begin
            // Normal operation: pass through
            wb_rd_addr     <= mem_rd_addr;
            wb_alu_result  <= mem_alu_result;
            wb_mem_data    <= mem_mem_data;
            wb_reg_write   <= mem_reg_write;
            wb_mem_to_reg  <= mem_mem_to_reg;
        end
    end

endmodule
