// =============================================================================
// Nano MIPS Program Counter
// =============================================================================
// 16-bit PC register with next-PC selection logic
// - Resets to 0x0000
// - Increments by 2 (word-aligned)
// - Supports branch/jump/jr target selection
// - Stall input freezes PC
// =============================================================================

`include "nanomips_defs.vh"

module pc_reg (
    input  wire        clk,
    input  wire        rst_n,        // Active-low reset
    input  wire        stall,        // Stall PC (load-use hazard)
    input  wire [1:0]  pc_sel,       // PC source select
    input  wire [15:0] branch_target,// From EX stage
    input  wire [15:0] jump_target,  // From ID stage (J/JAL)
    input  wire [15:0] jr_target,    // From register (JR)
    output reg  [15:0] pc,           // Current PC
    output wire [15:0] pc_plus_2     // PC + 2 (for pipeline)
);

    // PC source selection
    localparam PC_SEL_SEQ    = 2'b00;  // Sequential (PC + 2)
    localparam PC_SEL_BRANCH = 2'b01;  // Branch target
    localparam PC_SEL_JUMP   = 2'b10;  // Jump target (J/JAL)
    localparam PC_SEL_JR     = 2'b11;  // Jump register target

    // PC + 2 for sequential execution
    assign pc_plus_2 = pc + 16'd2;

    // Next PC selection mux
    reg [15:0] pc_next;
    always @(*) begin
        case (pc_sel)
            PC_SEL_SEQ:    pc_next = pc_plus_2;
            PC_SEL_BRANCH: pc_next = branch_target;
            PC_SEL_JUMP:   pc_next = jump_target;
            PC_SEL_JR:     pc_next = jr_target;
            default:       pc_next = pc_plus_2;
        endcase
    end

    // PC register with synchronous reset
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pc <= 16'h0000;
        end else if (!stall) begin
            pc <= pc_next;
        end
        // If stall, PC holds current value
    end

endmodule
