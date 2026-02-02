// =============================================================================
// Direct LED Test - Bypass Everything
// =============================================================================
// This module directly drives the RGB LED with a simple counter.
// If this doesn't work, the clock or LED driver primitive is broken.
// If this works, the issue is in the CPU/GPIO path.
// =============================================================================

module test_led_direct (
    input  wire rst_n,      // External reset (directly active low)
    output wire led_r,
    output wire led_g,
    output wire led_b
);

    // =========================================================================
    // Internal Clock from HFOSC (12 MHz)
    // =========================================================================
    wire clk;

    SB_HFOSC #(
        .CLKHF_DIV("0b10")  // Divide by 4 -> 12 MHz
    ) u_hfosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    // =========================================================================
    // Simple Counter (~0.7s per state at 12 MHz)
    // =========================================================================
    reg [23:0] counter = 24'd0;

    always @(posedge clk) begin
        counter <= counter + 24'd1;
    end

    // Use top 3 bits for LED state cycling
    wire [2:0] led_state = counter[23:21];

    // Decode LED pattern (cycle through colors)
    reg pwm_r, pwm_g, pwm_b;
    always @(*) begin
        case (led_state)
            3'd0: {pwm_r, pwm_g, pwm_b} = 3'b100;  // Red
            3'd1: {pwm_r, pwm_g, pwm_b} = 3'b010;  // Green
            3'd2: {pwm_r, pwm_g, pwm_b} = 3'b001;  // Blue
            3'd3: {pwm_r, pwm_g, pwm_b} = 3'b110;  // Yellow
            3'd4: {pwm_r, pwm_g, pwm_b} = 3'b101;  // Magenta
            3'd5: {pwm_r, pwm_g, pwm_b} = 3'b011;  // Cyan
            3'd6: {pwm_r, pwm_g, pwm_b} = 3'b111;  // White
            3'd7: {pwm_r, pwm_g, pwm_b} = 3'b000;  // Off
            default: {pwm_r, pwm_g, pwm_b} = 3'b000;
        endcase
    end

    // =========================================================================
    // RGB LED Driver
    // =========================================================================
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),       // Half current mode
        .RGB0_CURRENT("0b000011"),  // 8mA blue
        .RGB1_CURRENT("0b000011"),  // 8mA green
        .RGB2_CURRENT("0b000011")   // 8mA red
    ) u_rgb_drv (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(pwm_b),
        .RGB1PWM(pwm_g),
        .RGB2PWM(pwm_r),
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );

endmodule
