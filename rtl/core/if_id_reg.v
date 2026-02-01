// =============================================================================
// Nano MIPS IF/ID Pipeline Register
// =============================================================================
// Holds instruction and PC between IF and ID stages
// - Supports stall (hold values)
// - Supports flush (insert NOP)
// =============================================================================

`include "nanomips_defs.vh"

module if_id_reg (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        stall,        // Hold current values (load-use hazard)
    input  wire        flush,        // Insert NOP (branch taken before delay slot)
    input  wire [15:0] if_instr,     // Instruction from IF stage
    input  wire [15:0] if_pc_plus_2, // PC+2 from IF stage
    output reg  [15:0] id_instr,     // Instruction to ID stage
    output reg  [15:0] id_pc_plus_2  // PC+2 to ID stage
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // Reset: clear pipeline register
            id_instr     <= `NOP_INSTR;
            id_pc_plus_2 <= 16'h0002;  // Next PC after reset
        end else if (flush) begin
            // Flush: insert bubble (NOP)
            id_instr     <= `NOP_INSTR;
            id_pc_plus_2 <= 16'h0000;
        end else if (!stall) begin
            // Normal: pass values through
            id_instr     <= if_instr;
            id_pc_plus_2 <= if_pc_plus_2;
        end
        // If stall (and not flush), hold current values
    end

endmodule
