// =============================================================================
// Nano MIPS Instruction Decode Stage
// =============================================================================
// Decodes instruction and reads register file
// - Extracts instruction fields
// - Sign/zero extends immediate
// - Calculates jump target (for J/JAL)
// - Generates control signals via control unit
// =============================================================================

`include "nanomips_defs.vh"

module stage_id (
    input  wire        clk,
    input  wire        rst_n,

    // From IF/ID register
    input  wire [15:0] id_instr,      // Current instruction
    input  wire [15:0] id_pc_plus_2,  // PC+2 for branch/jump calculation

    // Register file write port (from WB stage)
    input  wire [2:0]  wb_rd_addr,
    input  wire [15:0] wb_rd_data,
    input  wire        wb_reg_write,

    // Outputs: Decoded instruction fields
    output wire [2:0]  id_rs_addr,    // Source register 1 address
    output wire [2:0]  id_rt_addr,    // Source register 2 address (R-type) / Store data reg
    output wire [2:0]  id_rd_addr,    // Destination register address

    // Outputs: Register values
    output wire [15:0] id_rs_val,     // Value from rs
    output wire [15:0] id_rt_val,     // Value from rt (for R-type and stores)

    // Outputs: Immediate value (sign/zero extended)
    output wire [15:0] id_imm_ext,    // Extended immediate

    // Outputs: Jump targets
    output wire [15:0] id_jump_target,// J/JAL target address
    output wire [15:0] id_jr_target,  // JR target (just rs value)
    output wire [15:0] id_branch_offset, // Signed branch offset (words -> bytes)

    // Outputs: Control signals (directly from control unit)
    output wire [3:0]  id_alu_op,
    output wire        id_alu_src,
    output wire        id_mem_read,
    output wire        id_mem_write,
    output wire        id_mem_byte,
    output wire        id_mem_unsigned,
    output wire        id_reg_write,
    output wire        id_mem_to_reg,
    output wire        id_branch,
    output wire        id_branch_ne,
    output wire        id_jump,
    output wire        id_jump_reg,
    output wire        id_link
);

    // =========================================================================
    // Instruction Field Extraction
    // =========================================================================
    wire [3:0]  opcode   = id_instr[15:12];
    wire [2:0]  rd_field = id_instr[11:9];
    wire [2:0]  rs_field = id_instr[8:6];
    wire [2:0]  rt_field = id_instr[5:3];
    wire [2:0]  func     = id_instr[2:0];
    wire [5:0]  imm6     = id_instr[5:0];
    wire [10:0] target11 = id_instr[10:0];
    wire        link_bit = id_instr[11];

    // Detect store instructions (SW/SB)
    // For stores, the data source register is in rd_field (bits[11:9]), not rt_field
    wire is_store = (opcode == `OP_SW) || (opcode == `OP_SB);

    // Detect branch instructions (BEQ/BNE)
    // For branches, the second comparison register is in rd_field (bits[11:9]), not rt_field
    // BEQ/BNE format: oooo ddd sss iiiiii where comparison is rs vs rd (not rt!)
    wire is_branch = (opcode == `OP_BEQ) || (opcode == `OP_BNE);

    // Register addresses
    assign id_rs_addr = rs_field;
    // For stores and branches, "rt" (data source/compare) is in rd_field; for others it's in rt_field
    assign id_rt_addr = (is_store || is_branch) ? rd_field : rt_field;

    // Destination register:
    // - JAL: r7 (return address register)
    // - Others: rd_field
    assign id_rd_addr = id_link ? `REG_RA : rd_field;

    // =========================================================================
    // Register File
    // =========================================================================
    // For stores and branches, read data register from rd_field; others use rt_field
    wire [2:0] rt_read_addr = (is_store || is_branch) ? rd_field : rt_field;

    regfile u_regfile (
        .clk(clk),
        .rst_n(rst_n),
        .rs_addr(rs_field),
        .rs_data(id_rs_val),
        .rt_addr(rt_read_addr),
        .rt_data(id_rt_val),
        .rd_addr(wb_rd_addr),
        .rd_data(wb_rd_data),
        .reg_write(wb_reg_write)
    );

    // =========================================================================
    // Immediate Extension
    // =========================================================================
    // Determine extension type based on opcode:
    // - Sign extend: ADDI, SLTI, SLTIU, LW, SW, LB, LBU, SB, BEQ, BNE
    // - Zero extend: ANDI, ORI, XORI
    // - LUI extend: LUI (imm << 10)

    wire use_zero_ext = (opcode == `OP_ANDI) ||
                        (opcode == `OP_ORI)  ||
                        (opcode == `OP_XORI);

    wire use_lui_ext  = (opcode == `OP_LUI);

    wire [15:0] sign_extended = {{10{imm6[5]}}, imm6};
    wire [15:0] zero_extended = {10'b0, imm6};
    wire [15:0] lui_extended  = {imm6, 10'b0};

    assign id_imm_ext = use_lui_ext  ? lui_extended  :
                        use_zero_ext ? zero_extended :
                                       sign_extended;

    // =========================================================================
    // Jump Target Calculation
    // =========================================================================
    // J/JAL target: { PC[15:12], target11, 1'b0 }
    // The PC used is the PC of the instruction in the delay slot = id_pc_plus_2
    assign id_jump_target = {id_pc_plus_2[15:12], target11, 1'b0};

    // JR target: rs value
    assign id_jr_target = id_rs_val;

    // Branch offset: sign-extended imm6 * 2 (word offset -> byte offset)
    // Branch target will be: (PC of delay slot) + offset
    // = id_pc_plus_2 + (sign_extend(imm6) << 1)
    assign id_branch_offset = {{9{imm6[5]}}, imm6, 1'b0};

    // =========================================================================
    // Control Unit
    // =========================================================================
    control u_control (
        .opcode(opcode),
        .func(func),
        .link_bit(link_bit),
        .alu_op(id_alu_op),
        .alu_src(id_alu_src),
        .mem_read(id_mem_read),
        .mem_write(id_mem_write),
        .mem_byte(id_mem_byte),
        .mem_unsigned(id_mem_unsigned),
        .reg_write(id_reg_write),
        .mem_to_reg(id_mem_to_reg),
        .branch(id_branch),
        .branch_ne(id_branch_ne),
        .jump(id_jump),
        .jump_reg(id_jump_reg),
        .link(id_link)
    );

endmodule
