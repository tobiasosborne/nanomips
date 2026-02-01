// =============================================================================
// IF Stage Hardware Test
// =============================================================================
// Verifies IF stage on FPGA - RGB LED shows PC bits
// Red=PC[9], Green=PC[8], Blue=PC[7] (visible counting at ~23Hz per bit)
// =============================================================================

`include "nanomips_defs.vh"

module if_test (
    output wire led_r,
    output wire led_g,
    output wire led_b
);

    // Internal oscillator (12 MHz)
    wire clk;
    SB_HFOSC #(
        .CLKHF_DIV("0b10")  // Divide by 4 = 12 MHz
    ) hfosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    // Reset generator (hold reset for first few cycles)
    reg [3:0] reset_cnt = 0;
    wire rst_n = (reset_cnt == 4'hF);
    always @(posedge clk) begin
        if (!rst_n) reset_cnt <= reset_cnt + 1;
    end

    // Slow clock divider (12MHz / 2^19 = ~23 Hz)
    reg [18:0] div = 0;
    wire slow_clk_en = (div == 0);
    always @(posedge clk) div <= div + 1;

    // IF stage signals
    wire [10:0] imem_addr;
    wire imem_en;
    wire [15:0] imem_data;
    wire [15:0] if_instr, if_pc_plus_2;

    // Stall the pipeline except on slow clock ticks
    wire stall = !slow_clk_en;

    // Instruction memory
    imem u_imem (
        .clk(clk),
        .en(imem_en),
        .addr(imem_addr),
        .data(imem_data)
    );

    // IF stage (sequential only - no branches for this test)
    stage_if u_if (
        .clk(clk),
        .rst_n(rst_n),
        .stall(stall),
        .flush(1'b0),
        .pc_sel(2'b00),        // Always sequential
        .branch_target(16'h0),
        .jump_target(16'h0),
        .jr_target(16'h0),
        .imem_addr(imem_addr),
        .imem_en(imem_en),
        .imem_data(imem_data),
        .if_instr(if_instr),
        .if_pc_plus_2(if_pc_plus_2)
    );

    // Extract PC from pc_plus_2 (PC = pc_plus_2 - 2)
    wire [15:0] pc = if_pc_plus_2 - 16'd2;

    // RGB LED driver - shows PC bits
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),
        .RGB0_CURRENT("0b000001"),
        .RGB1_CURRENT("0b000001"),
        .RGB2_CURRENT("0b000001")
    ) rgb_driver (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(pc[7]),   // Blue  - bit 7
        .RGB1PWM(pc[8]),   // Green - bit 8
        .RGB2PWM(pc[9]),   // Red   - bit 9
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );

endmodule
