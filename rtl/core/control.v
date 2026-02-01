// =============================================================================
// Nano MIPS Control Unit
// =============================================================================
// Decodes instruction opcode/func to generate control signals
// - Purely combinational
// - Outputs control signals for ID, EX, MEM, and WB stages
// =============================================================================

`include "nanomips_defs.vh"

module control (
    input  wire [3:0]  opcode,        // Instruction opcode [15:12]
    input  wire [2:0]  func,          // R-type function code [2:0]
    input  wire        link_bit,      // J-type bit [11] - 0=J, 1=JAL

    // EX stage control
    output reg  [3:0]  alu_op,        // ALU operation
    output reg         alu_src,       // 0=rt_val, 1=immediate

    // MEM stage control
    output reg         mem_read,      // Memory read enable
    output reg         mem_write,     // Memory write enable
    output reg         mem_byte,      // Byte access (vs word)
    output reg         mem_unsigned,  // Zero-extend loaded byte (LBU)

    // WB stage control
    output reg         reg_write,     // Register write enable
    output reg         mem_to_reg,    // 0=ALU result, 1=memory data

    // Branch/Jump control
    output reg         branch,        // Branch instruction (BEQ/BNE)
    output reg         branch_ne,     // 0=BEQ, 1=BNE
    output reg         jump,          // Jump instruction (J/JAL)
    output reg         jump_reg,      // Jump register (JR)
    output reg         link           // JAL - save return address to r7
);

    always @(*) begin
        // Default: no operation (safe defaults)
        alu_op       = `ALU_ADD;
        alu_src      = 1'b0;
        mem_read     = 1'b0;
        mem_write    = 1'b0;
        mem_byte     = 1'b0;
        mem_unsigned = 1'b0;
        reg_write    = 1'b0;
        mem_to_reg   = 1'b0;
        branch       = 1'b0;
        branch_ne    = 1'b0;
        jump         = 1'b0;
        jump_reg     = 1'b0;
        link         = 1'b0;

        case (opcode)
            `OP_RTYPE: begin
                // R-type: operation determined by func field
                reg_write = 1'b1;
                case (func)
                    `FUNC_ADD:  alu_op = `ALU_ADD;
                    `FUNC_SUB:  alu_op = `ALU_SUB;
                    `FUNC_AND:  alu_op = `ALU_AND;
                    `FUNC_OR:   alu_op = `ALU_OR;
                    `FUNC_XOR:  alu_op = `ALU_XOR;
                    `FUNC_SLT:  alu_op = `ALU_SLT;
                    `FUNC_SLTU: alu_op = `ALU_SLTU;
                    `FUNC_JR: begin
                        // JR: no register write, just jump
                        alu_op    = `ALU_PASS_A;
                        reg_write = 1'b0;
                        jump_reg  = 1'b1;
                    end
                    default: begin
                        // Unknown func - treat as NOP
                        reg_write = 1'b0;
                    end
                endcase
            end

            `OP_ADDI: begin
                alu_op    = `ALU_ADD;
                alu_src   = 1'b1;  // Use immediate
                reg_write = 1'b1;
            end

            `OP_ANDI: begin
                alu_op    = `ALU_AND;
                alu_src   = 1'b1;
                reg_write = 1'b1;
            end

            `OP_ORI: begin
                alu_op    = `ALU_OR;
                alu_src   = 1'b1;
                reg_write = 1'b1;
            end

            `OP_XORI: begin
                alu_op    = `ALU_XOR;
                alu_src   = 1'b1;
                reg_write = 1'b1;
            end

            `OP_SLTI: begin
                alu_op    = `ALU_SLT;
                alu_src   = 1'b1;
                reg_write = 1'b1;
            end

            `OP_SLTIU: begin
                alu_op    = `ALU_SLTU;
                alu_src   = 1'b1;
                reg_write = 1'b1;
            end

            `OP_LUI: begin
                alu_op    = `ALU_LUI;
                alu_src   = 1'b1;
                reg_write = 1'b1;
            end

            `OP_LW: begin
                alu_op     = `ALU_ADD;  // Address calculation
                alu_src    = 1'b1;
                mem_read   = 1'b1;
                reg_write  = 1'b1;
                mem_to_reg = 1'b1;
            end

            `OP_SW: begin
                alu_op    = `ALU_ADD;  // Address calculation
                alu_src   = 1'b1;
                mem_write = 1'b1;
            end

            `OP_LB: begin
                alu_op     = `ALU_ADD;
                alu_src    = 1'b1;
                mem_read   = 1'b1;
                mem_byte   = 1'b1;
                reg_write  = 1'b1;
                mem_to_reg = 1'b1;
            end

            `OP_LBU: begin
                alu_op       = `ALU_ADD;
                alu_src      = 1'b1;
                mem_read     = 1'b1;
                mem_byte     = 1'b1;
                mem_unsigned = 1'b1;
                reg_write    = 1'b1;
                mem_to_reg   = 1'b1;
            end

            `OP_SB: begin
                alu_op    = `ALU_ADD;
                alu_src   = 1'b1;
                mem_write = 1'b1;
                mem_byte  = 1'b1;
            end

            `OP_BEQ: begin
                alu_op    = `ALU_SUB;  // Compare rs - rt
                branch    = 1'b1;
                branch_ne = 1'b0;
            end

            `OP_BNE: begin
                alu_op    = `ALU_SUB;
                branch    = 1'b1;
                branch_ne = 1'b1;
            end

            `OP_JUMP: begin
                jump = 1'b1;
                if (link_bit) begin
                    // JAL: write return address to r7
                    link      = 1'b1;
                    reg_write = 1'b1;
                end
            end

            default: begin
                // Unknown opcode - all control signals stay at defaults (NOP)
            end
        endcase
    end

endmodule
