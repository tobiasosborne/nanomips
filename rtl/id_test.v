// =============================================================================
// ID Stage Hardware Test - Simplified
// =============================================================================
// Directly shows instruction opcode from memory without pipeline complexity
// =============================================================================

`include "nanomips_defs.vh"

module id_test (
    output wire led_r,
    output wire led_g,
    output wire led_b
);

    // Internal oscillator (12 MHz)
    wire clk;
    SB_HFOSC #(
        .CLKHF_DIV("0b10")
    ) hfosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    // Reset generator
    reg [3:0] reset_cnt = 0;
    wire rst_n = (reset_cnt == 4'hF);
    always @(posedge clk) begin
        if (!rst_n) reset_cnt <= reset_cnt + 1;
    end

    // Slow counter for visible stepping (~6 Hz)
    reg [20:0] div = 0;
    always @(posedge clk) div <= div + 1;

    // Use upper bits as instruction address (cycles through 0-17)
    wire [4:0] instr_num = div[20:16];  // 0-31, but we only have 18 instructions

    // Hardcoded instruction memory - combinational read
    reg [15:0] instruction;
    always @(*) begin
        case (instr_num)
            5'd0:  instruction = 16'h0000;  // NOP      - opcode 0000
            5'd1:  instruction = 16'h0848;  // ADD      - opcode 0000
            5'd2:  instruction = 16'h0849;  // SUB      - opcode 0000
            5'd3:  instruction = 16'h1208;  // ADDI     - opcode 0001
            5'd4:  instruction = 16'h2210;  // ANDI     - opcode 0010
            5'd5:  instruction = 16'h3220;  // ORI      - opcode 0011
            5'd6:  instruction = 16'h4208;  // XORI     - opcode 0100
            5'd7:  instruction = 16'h5208;  // SLTI     - opcode 0101
            5'd8:  instruction = 16'h6208;  // SLTIU    - opcode 0110
            5'd9:  instruction = 16'h7208;  // LUI      - opcode 0111
            5'd10: instruction = 16'h8208;  // LW       - opcode 1000
            5'd11: instruction = 16'h9208;  // SW       - opcode 1001
            5'd12: instruction = 16'hA208;  // LB       - opcode 1010
            5'd13: instruction = 16'hB208;  // LBU      - opcode 1011
            5'd14: instruction = 16'hC208;  // SB       - opcode 1100
            5'd15: instruction = 16'hD200;  // BEQ      - opcode 1101
            5'd16: instruction = 16'hE200;  // BNE      - opcode 1110
            5'd17: instruction = 16'hF000;  // J        - opcode 1111
            default: instruction = 16'h0000;
        endcase
    end

    // Decode instruction through control unit
    wire [3:0] opcode = instruction[15:12];
    wire [2:0] func = instruction[2:0];
    wire link_bit = instruction[11];

    wire [3:0] alu_op;
    wire alu_src, mem_read, mem_write, mem_byte, mem_unsigned;
    wire reg_write, mem_to_reg, branch, branch_ne, jump, jump_reg, link;

    control u_ctrl (
        .opcode(opcode),
        .func(func),
        .link_bit(link_bit),
        .alu_op(alu_op),
        .alu_src(alu_src),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_byte(mem_byte),
        .mem_unsigned(mem_unsigned),
        .reg_write(reg_write),
        .mem_to_reg(mem_to_reg),
        .branch(branch),
        .branch_ne(branch_ne),
        .jump(jump),
        .jump_reg(jump_reg),
        .link(link)
    );

    // Classify instruction type
    wire is_mem = mem_read | mem_write;
    wire is_alu = reg_write & ~mem_to_reg & ~link;
    wire is_ctrl = branch | jump | jump_reg;

    // RGB LED driver
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),
        .RGB0_CURRENT("0b000001"),
        .RGB1_CURRENT("0b000001"),
        .RGB2_CURRENT("0b000001")
    ) rgb_driver (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(is_ctrl),  // Blue  = control flow
        .RGB1PWM(is_alu),   // Green = ALU
        .RGB2PWM(is_mem),   // Red   = memory
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );

endmodule
