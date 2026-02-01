// =============================================================================
// Nano MIPS Execute Stage
// =============================================================================
// Performs ALU operations, handles forwarding, and resolves branches
// - Forwarding muxes for data hazards
// - Branch target and condition evaluation
// - Jump target calculation
// =============================================================================

`include "nanomips_defs.vh"

module stage_ex (
    // From ID/EX pipeline register
    input  wire [15:0] rs_val,           // rs register value
    input  wire [15:0] rt_val,           // rt register value
    input  wire [15:0] imm_ext,          // Sign/zero extended immediate
    input  wire [15:0] pc_plus_2,        // PC + 2 (for link address)
    input  wire [15:0] branch_offset,    // Pre-calculated branch offset

    // Control signals from ID/EX
    input  wire [3:0]  alu_op,           // ALU operation
    input  wire        alu_src,          // 0=rt_val, 1=immediate
    input  wire        branch,           // Branch instruction
    input  wire        branch_ne,        // 0=BEQ, 1=BNE
    input  wire        link,             // JAL - use PC+2 as result

    // Forwarding inputs (from later pipeline stages)
    input  wire [15:0] fwd_ex_mem,       // Forwarded from EX/MEM (ALU result)
    input  wire [15:0] fwd_mem_wb,       // Forwarded from MEM/WB (ALU or mem data)

    // Forwarding control (from hazard unit)
    input  wire [1:0]  fwd_a_sel,        // 00=rs_val, 01=ex_mem, 10=mem_wb
    input  wire [1:0]  fwd_b_sel,        // 00=rt_val, 01=ex_mem, 10=mem_wb

    // Outputs
    output wire [15:0] alu_result,       // ALU result (or link address)
    output wire [15:0] store_data,       // Data for store (forwarded rt)
    output wire        branch_taken,     // Branch condition met
    output wire [15:0] branch_target,    // Branch target address
    output wire        zero              // ALU zero flag
);

    // -------------------------------------------------------------------------
    // Forwarding Muxes
    // -------------------------------------------------------------------------
    // Select rs operand
    reg [15:0] rs_fwd;
    always @(*) begin
        case (fwd_a_sel)
            2'b00:   rs_fwd = rs_val;
            2'b01:   rs_fwd = fwd_ex_mem;
            2'b10:   rs_fwd = fwd_mem_wb;
            default: rs_fwd = rs_val;
        endcase
    end

    // Select rt operand
    reg [15:0] rt_fwd;
    always @(*) begin
        case (fwd_b_sel)
            2'b00:   rt_fwd = rt_val;
            2'b01:   rt_fwd = fwd_ex_mem;
            2'b10:   rt_fwd = fwd_mem_wb;
            default: rt_fwd = rt_val;
        endcase
    end

    // -------------------------------------------------------------------------
    // ALU Operand Selection
    // -------------------------------------------------------------------------
    wire [15:0] alu_a = rs_fwd;
    wire [15:0] alu_b = alu_src ? imm_ext : rt_fwd;

    // -------------------------------------------------------------------------
    // ALU Instance
    // -------------------------------------------------------------------------
    wire [15:0] alu_out;

    alu alu_inst (
        .alu_op (alu_op),
        .a      (alu_a),
        .b      (alu_b),
        .result (alu_out),
        .zero   (zero)
    );

    // -------------------------------------------------------------------------
    // Result Selection (ALU result or link address)
    // -------------------------------------------------------------------------
    // For JAL, the result is PC+2 (return address), not ALU output
    assign alu_result = link ? pc_plus_2 : alu_out;

    // -------------------------------------------------------------------------
    // Store Data (forwarded rt value for SW/SB)
    // -------------------------------------------------------------------------
    assign store_data = rt_fwd;

    // -------------------------------------------------------------------------
    // Branch Logic
    // -------------------------------------------------------------------------
    // Compare forwarded rs and rt for equality
    wire rs_eq_rt = (rs_fwd == rt_fwd);

    // Branch taken when:
    // - BEQ (branch && !branch_ne): rs == rt
    // - BNE (branch && branch_ne):  rs != rt
    assign branch_taken = branch && (branch_ne ? !rs_eq_rt : rs_eq_rt);

    // Branch target: PC + 2 + offset (offset already sign-extended and shifted)
    assign branch_target = pc_plus_2 + branch_offset;

endmodule
