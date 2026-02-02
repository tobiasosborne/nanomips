// =============================================================================
// Nano MIPS ALU
// =============================================================================
// 16-bit ALU supporting arithmetic, logic, and comparison operations
// - Purely combinational
// - No overflow detection (wraps on overflow)
// =============================================================================

`include "nanomips_defs.vh"

module alu (
    input  wire [3:0]  alu_op,       // ALU operation select
    input  wire [15:0] a,            // Operand A (rs value or forwarded)
    input  wire [15:0] b,            // Operand B (rt value, immediate, or forwarded)
    output reg  [15:0] result,       // ALU result
    output wire        zero          // Zero flag (result == 0)
);

    // Zero flag for branch comparison
    assign zero = (result == 16'd0);

    always @(*) begin
        case (alu_op)
            `ALU_ADD:    result = a + b;
            `ALU_SUB:    result = a - b;
            `ALU_AND:    result = a & b;
            `ALU_OR:     result = a | b;
            `ALU_XOR:    result = a ^ b;
            `ALU_SLT:    result = ($signed(a) < $signed(b)) ? 16'd1 : 16'd0;
            `ALU_SLTU:   result = (a < b) ? 16'd1 : 16'd0;
            `ALU_LUI:    result = b;  // ID stage pre-computes LUI extension
            `ALU_PASS_A: result = a;                // For JR (pass rs)
            `ALU_PASS_B: result = b;                // Pass operand B
            default:     result = 16'd0;
        endcase
    end

endmodule
