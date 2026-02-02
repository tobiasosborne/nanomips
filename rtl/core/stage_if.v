// =============================================================================
// Nano MIPS Instruction Fetch Stage
// =============================================================================
// Combines PC logic with instruction memory interface
// - Fetches instructions from imem
// - Provides PC+2 for branch offset calculation
// - Handles stall and flush control
// =============================================================================

`include "nanomips_defs.vh"

module stage_if (
    input  wire        clk,
    input  wire        rst_n,

    // Hazard control
    input  wire        stall,        // Stall IF stage (load-use hazard)
    input  wire        flush,        // Flush IF/ID register

    // PC control from later stages
    input  wire [1:0]  pc_sel,       // PC source: 00=seq, 01=branch, 10=jump, 11=jr
    input  wire [15:0] branch_target,// From EX stage
    input  wire [15:0] jump_target,  // From ID stage
    input  wire [15:0] jr_target,    // From ID stage (register value)

    // Instruction memory interface
    output wire [10:0] imem_addr,    // Address to instruction memory
    output wire        imem_en,      // Memory enable
    input  wire [15:0] imem_data,    // Instruction from memory

    // Outputs to ID stage (via IF/ID register)
    output wire [15:0] if_instr,     // Instruction (from memory)
    output wire [15:0] if_pc_plus_2  // PC + 2
);

    // Internal signals
    wire [15:0] pc;
    wire [15:0] pc_plus_2;

    // PC register
    pc_reg u_pc_reg (
        .clk(clk),
        .rst_n(rst_n),
        .stall(stall),
        .pc_sel(pc_sel),
        .branch_target(branch_target),
        .jump_target(jump_target),
        .jr_target(jr_target),
        .pc(pc),
        .pc_plus_2(pc_plus_2)
    );

    // Instruction memory interface
    // Address is word-aligned (use bits [10:0] of PC for 2KB imem)
    assign imem_addr = pc[10:0];
    assign imem_en = 1'b1;  // Always enabled (power gating handled externally)

    // Delay pc_plus_2 by 1 cycle to match IMEM latency
    // When IMEM outputs instruction from addr X, we need X+2 (not current PC+2)
    reg [15:0] pc_plus_2_delayed;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            pc_plus_2_delayed <= 16'h0002;
        else
            pc_plus_2_delayed <= pc_plus_2;
    end

    // Outputs to IF/ID register
    assign if_instr = imem_data;
    assign if_pc_plus_2 = pc_plus_2_delayed;

endmodule
