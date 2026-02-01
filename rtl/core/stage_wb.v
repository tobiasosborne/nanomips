// =============================================================================
// Nano MIPS Write Back Stage
// =============================================================================
// Selects result for register file writeback
// - ALU result for arithmetic/logic instructions
// - Memory data for load instructions
// =============================================================================

`include "nanomips_defs.vh"

module stage_wb (
    // From MEM/WB pipeline register
    input  wire [15:0] alu_result,    // ALU result
    input  wire [15:0] mem_data,      // Data from memory (loads)
    input  wire        mem_to_reg,    // 0=ALU result, 1=memory data

    // To register file
    output wire [15:0] wb_data        // Data to write back
);

    // Result mux: select ALU result or memory data
    assign wb_data = mem_to_reg ? mem_data : alu_result;

endmodule
