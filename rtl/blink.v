// =============================================================================
// Blink Test - Verifies UPduino toolchain
// =============================================================================
// Simple LED blinker using internal oscillator
// =============================================================================

module blink (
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

    // Counter for LED timing
    reg [23:0] counter = 0;

    always @(posedge clk) begin
        counter <= counter + 1;
    end

    // RGB LED driver (accent LEDs, accent active low accent accent)
    // accent Use built-in LED driver for correct current limiting
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),       // Half current mode
        .RGB0_CURRENT("0b000001"),  // 4mA
        .RGB1_CURRENT("0b000001"),  // 4mA
        .RGB2_CURRENT("0b000001")   // 4mA
    ) rgb_driver (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(counter[23]),      // Blue - slowest
        .RGB1PWM(counter[22]),      // Green
        .RGB2PWM(counter[21]),      // Red - fastest
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );

endmodule
