// =============================================================================
// Nano MIPS ISA Definitions
// =============================================================================
// Auto-generated from nanomips-spec.md v0.1
// Target: Lattice iCE40UP5K (UPduino v3.1)
// =============================================================================

`ifndef NANOMIPS_DEFS_VH
`define NANOMIPS_DEFS_VH

// -----------------------------------------------------------------------------
// Architecture Parameters
// -----------------------------------------------------------------------------
`define DATA_WIDTH      16
`define ADDR_WIDTH      16
`define REG_ADDR_WIDTH  3
`define NUM_REGS        8
`define INSTR_WIDTH     16

// -----------------------------------------------------------------------------
// Opcodes (4 bits) [15:12]
// -----------------------------------------------------------------------------
`define OP_RTYPE    4'b0000     // R-type (func determines operation)
`define OP_ADDI     4'b0001     // Add immediate
`define OP_ANDI     4'b0010     // AND immediate
`define OP_ORI      4'b0011     // OR immediate
`define OP_XORI     4'b0100     // XOR immediate
`define OP_SLTI     4'b0101     // Set less than immediate (signed)
`define OP_SLTIU    4'b0110     // Set less than immediate (unsigned)
`define OP_LUI      4'b0111     // Load upper immediate
`define OP_LW       4'b1000     // Load word
`define OP_SW       4'b1001     // Store word
`define OP_LB       4'b1010     // Load byte (sign-extended)
`define OP_LBU      4'b1011     // Load byte (zero-extended)
`define OP_SB       4'b1100     // Store byte
`define OP_BEQ      4'b1101     // Branch if equal
`define OP_BNE      4'b1110     // Branch if not equal
`define OP_JUMP     4'b1111     // J (bit 11=0) / JAL (bit 11=1)

// -----------------------------------------------------------------------------
// R-type Function Codes (3 bits) [2:0]
// -----------------------------------------------------------------------------
`define FUNC_ADD    3'b000     // rd <- rs + rt
`define FUNC_SUB    3'b001     // rd <- rs - rt
`define FUNC_AND    3'b010     // rd <- rs & rt
`define FUNC_OR     3'b011     // rd <- rs | rt
`define FUNC_XOR    3'b100     // rd <- rs ^ rt
`define FUNC_SLT    3'b101     // rd <- (rs < rt) ? 1 : 0 (signed)
`define FUNC_SLTU   3'b110     // rd <- (rs < rt) ? 1 : 0 (unsigned)
`define FUNC_JR     3'b111     // PC <- rs

// -----------------------------------------------------------------------------
// ALU Operations (internal control signals)
// -----------------------------------------------------------------------------
`define ALU_ADD     4'b0000
`define ALU_SUB     4'b0001
`define ALU_AND     4'b0010
`define ALU_OR      4'b0011
`define ALU_XOR     4'b0100
`define ALU_SLT     4'b0101    // Signed less than
`define ALU_SLTU    4'b0110    // Unsigned less than
`define ALU_LUI     4'b0111    // Load upper immediate (imm << 10)
`define ALU_PASS_A  4'b1000    // Pass rs through (for JR target)
`define ALU_PASS_B  4'b1001    // Pass rt/imm through

// -----------------------------------------------------------------------------
// Register Names (for readability)
// -----------------------------------------------------------------------------
`define REG_ZERO    3'd0       // r0 - hardwired zero
`define REG_AT      3'd1       // r1 - assembler temporary
`define REG_V0      3'd2       // r2 - return value / argument 0
`define REG_A1      3'd3       // r3 - argument 1
`define REG_A2      3'd4       // r4 - argument 2
`define REG_T0      3'd5       // r5 - temporary
`define REG_SP      3'd6       // r6 - stack pointer
`define REG_RA      3'd7       // r7 - return address

// -----------------------------------------------------------------------------
// Memory Map
// -----------------------------------------------------------------------------
// Instruction Memory (2KB)
`define IMEM_BASE   16'h0000
`define IMEM_END    16'h07FF
`define IMEM_SIZE   2048       // 2KB = 1024 words

// Data Memory (32KB)
`define DMEM_BASE   16'h1000
`define DMEM_END    16'h8FFF
`define DMEM_SIZE   32768      // 32KB = 16384 words

// UART Registers
`define UART_BASE   16'hF000
`define UART_DATA   16'hF000   // R/W: TX/RX data (8 bits)
`define UART_STATUS 16'hF002   // R:   Status register
`define UART_BAUD   16'hF004   // R/W: Baud rate divisor

// UART Status Bits
`define UART_TX_READY  0       // Bit 0: TX ready for new byte
`define UART_RX_VALID  1       // Bit 1: RX byte available

// GPIO Registers
`define GPIO_BASE   16'hF010
`define GPIO_OUT    16'hF010   // R/W: Output data
`define GPIO_IN     16'hF012   // R:   Input data
`define GPIO_DIR    16'hF014   // R/W: Direction (1=output, 0=input)

// -----------------------------------------------------------------------------
// Instruction Field Extraction Macros
// -----------------------------------------------------------------------------
// R-type: 0000 ddd sss ttt fff
// I-type: oooo ddd sss iiiiii
// J-type: 1111 x ttttttttttt

`define GET_OPCODE(instr)   instr[15:12]
`define GET_RD(instr)       instr[11:9]
`define GET_RS(instr)       instr[8:6]
`define GET_RT(instr)       instr[5:3]
`define GET_FUNC(instr)     instr[2:0]
`define GET_IMM6(instr)     instr[5:0]
`define GET_TARGET11(instr) instr[10:0]
`define GET_LINK_BIT(instr) instr[11]      // J=0, JAL=1

// Sign extension
`define SIGN_EXT_6(imm)     {{10{imm[5]}}, imm}
`define ZERO_EXT_6(imm)     {10'b0, imm}

// LUI: place imm6 in bits [15:10]
`define LUI_EXT(imm)        {imm, 10'b0}

// -----------------------------------------------------------------------------
// Pipeline Control Defaults
// -----------------------------------------------------------------------------
`define NOP_INSTR   16'h0000   // ADD r0, r0, r0 = NOP

// -----------------------------------------------------------------------------
// Clock and Timing
// -----------------------------------------------------------------------------
`define CLK_FREQ_HZ     12_000_000   // 12 MHz (UPduino oscillator)

// UART default baud rate divisor (12MHz / 115200 = 104)
`define UART_BAUD_115200  16'd104

`endif // NANOMIPS_DEFS_VH
