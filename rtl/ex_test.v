// =============================================================================
// EX Stage Hardware Test
// =============================================================================
// Cycles through ALU operations and shows results on RGB LED
// - Green: arithmetic ops (ADD/SUB)
// - Red: logic ops (AND/OR/XOR)
// - Blue: comparison ops (SLT/SLTU)
// - White (all): LUI
// - Blink rate indicates operation number
// =============================================================================

`include "nanomips_defs.vh"

module ex_test (
    output wire led_r,
    output wire led_g,
    output wire led_b
);

    // Internal oscillator (12 MHz)
    wire clk;
    SB_HFOSC #(
        .CLKHF_DIV("0b10")  // 12 MHz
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

    // Slow counter for visible stepping (~1.5 Hz per test)
    reg [22:0] div = 0;
    always @(posedge clk) div <= div + 1;

    // Use upper bits as test case selector (8 test cases)
    wire [2:0] test_num = div[22:20];

    // Blink rate based on lower bits
    wire blink = div[19];

    // Test vectors: operand A, operand B, ALU op, expected result
    reg [15:0] op_a, op_b, expected;
    reg [3:0]  alu_op;

    always @(*) begin
        case (test_num)
            3'd0: begin  // ADD: 100 + 50 = 150
                op_a = 16'd100; op_b = 16'd50;
                alu_op = `ALU_ADD; expected = 16'd150;
            end
            3'd1: begin  // SUB: 200 - 75 = 125
                op_a = 16'd200; op_b = 16'd75;
                alu_op = `ALU_SUB; expected = 16'd125;
            end
            3'd2: begin  // AND: 0xFF0F & 0x0FFF = 0x0F0F
                op_a = 16'hFF0F; op_b = 16'h0FFF;
                alu_op = `ALU_AND; expected = 16'h0F0F;
            end
            3'd3: begin  // OR: 0xF000 | 0x00FF = 0xF0FF
                op_a = 16'hF000; op_b = 16'h00FF;
                alu_op = `ALU_OR; expected = 16'hF0FF;
            end
            3'd4: begin  // XOR: 0xAAAA ^ 0x5555 = 0xFFFF
                op_a = 16'hAAAA; op_b = 16'h5555;
                alu_op = `ALU_XOR; expected = 16'hFFFF;
            end
            3'd5: begin  // SLT: -1 < 1 = 1 (signed)
                op_a = 16'hFFFF; op_b = 16'h0001;
                alu_op = `ALU_SLT; expected = 16'd1;
            end
            3'd6: begin  // SLTU: 1 < 65535 = 1 (unsigned)
                op_a = 16'h0001; op_b = 16'hFFFF;
                alu_op = `ALU_SLTU; expected = 16'd1;
            end
            3'd7: begin  // LUI: 0x3F << 10 = 0xFC00
                op_a = 16'd0; op_b = 16'h003F;
                alu_op = `ALU_LUI; expected = 16'hFC00;
            end
            default: begin
                op_a = 16'd0; op_b = 16'd0;
                alu_op = `ALU_ADD; expected = 16'd0;
            end
        endcase
    end

    // ALU instance
    wire [15:0] alu_result;
    wire        zero;

    alu u_alu (
        .alu_op (alu_op),
        .a      (op_a),
        .b      (op_b),
        .result (alu_result),
        .zero   (zero)
    );

    // Check if result matches expected
    wire pass = (alu_result == expected);

    // Classify operation type for LED color
    wire is_arith = (alu_op == `ALU_ADD) || (alu_op == `ALU_SUB);
    wire is_logic = (alu_op == `ALU_AND) || (alu_op == `ALU_OR) || (alu_op == `ALU_XOR);
    wire is_cmp   = (alu_op == `ALU_SLT) || (alu_op == `ALU_SLTU);
    wire is_lui   = (alu_op == `ALU_LUI);

    // LED output: show type with blink, solid if pass
    // If fail, rapid blink red
    wire show_r = pass ? (is_logic | is_lui) & blink : div[17];
    wire show_g = pass ? (is_arith | is_lui) & blink : 1'b0;
    wire show_b = pass ? (is_cmp | is_lui) & blink   : 1'b0;

    // RGB LED driver
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),
        .RGB0_CURRENT("0b000001"),
        .RGB1_CURRENT("0b000001"),
        .RGB2_CURRENT("0b000001")
    ) rgb_driver (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(show_b),   // Blue  = comparison
        .RGB1PWM(show_g),   // Green = arithmetic
        .RGB2PWM(show_r),   // Red   = logic (or fail)
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );

endmodule
