// =============================================================================
// Nano MIPS RGB LED Controller
// =============================================================================
// RGB LED controller using iCE40 SB_RGBA_DRV hard IP
//
// Memory-mapped interface:
//   Single 32-bit write address for all three color channels
//   Write format: { 8'bXXXX, B[7:0], G[7:0], R[7:0] }
//   - Bits [7:0]:   Red duty cycle (0-255)
//   - Bits [15:8]:  Green duty cycle (0-255)
//   - Bits [23:16]: Blue duty cycle (0-255)
//   (Only lower 16 bits accessible via 16-bit bus)
//
// PWM generator:
//   - 8-bit counter for 256-level PWM
//   - Output high when counter < duty cycle
//   - PWM frequency = clk_freq / 256
//     At 12 MHz: 12,000,000 / 256 = 46.875 kHz
//
// For simulation: SB_RGBA_DRV primitive is stubbed/bypassed
// For synthesis: Uses real iCE40 RGB LED driver with current limiting
// =============================================================================

`include "nanomips_defs.vh"

module rgb_led (
    input  wire        clk,
    input  wire        rst_n,

    // Memory-mapped interface
    input  wire        sel,          // Chip select (from address decode)
    input  wire        we,           // Write enable
    input  wire [15:0] wdata,        // Write data (R[7:0], G[15:8] packed into 16 bits)
    // Note: For full RGB control, use two consecutive writes:
    //   First write (addr+0): R[7:0] and G[7:0] in lower/upper bytes
    //   A separate register could hold B - but we'll use a simpler scheme:
    //   Write format for single 16-bit write:
    //     wdata[7:0]  = Red duty cycle
    //     wdata[15:8] = Green duty cycle
    //   Blue is written via a second address or separate mechanism

    // Additional write for blue channel
    input  wire        sel_blue,     // Select for blue channel write
    input  wire [7:0]  wdata_blue,   // Blue duty cycle

    // RGB LED outputs (directly from SB_RGBA_DRV or PWM for simulation)
    output wire        led_r,
    output wire        led_g,
    output wire        led_b
);

    // -------------------------------------------------------------------------
    // Duty Cycle Registers
    // -------------------------------------------------------------------------
    reg [7:0] duty_r;  // Red duty cycle (0-255)
    reg [7:0] duty_g;  // Green duty cycle (0-255)
    reg [7:0] duty_b;  // Blue duty cycle (0-255)

    // -------------------------------------------------------------------------
    // Register Write Logic
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            duty_r <= 8'h00;
            duty_g <= 8'h00;
            duty_b <= 8'h00;
        end else begin
            if (sel && we) begin
                duty_r <= wdata[7:0];
                duty_g <= wdata[15:8];
            end
            if (sel_blue && we) begin
                duty_b <= wdata_blue;
            end
        end
    end

    // -------------------------------------------------------------------------
    // PWM Generator
    // -------------------------------------------------------------------------
    reg [7:0] pwm_counter;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pwm_counter <= 8'h00;
        end else begin
            pwm_counter <= pwm_counter + 1'b1;
        end
    end

    // PWM outputs: high when counter < duty cycle
    wire pwm_r = (pwm_counter < duty_r);
    wire pwm_g = (pwm_counter < duty_g);
    wire pwm_b = (pwm_counter < duty_b);

    // -------------------------------------------------------------------------
    // iCE40 RGB LED Driver
    // -------------------------------------------------------------------------
    // For synthesis: use SB_RGBA_DRV hard IP with current limiting
    // For simulation: bypass the primitive and output PWM directly

`ifdef SYNTHESIS
    // Use iCE40 hard IP for RGB LED with current limiting
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),       // Half current mode
        .RGB0_CURRENT("0b000001"),  // 4mA
        .RGB1_CURRENT("0b000001"),  // 4mA
        .RGB2_CURRENT("0b000001")   // 4mA
    ) rgb_driver (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(pwm_b),            // Blue
        .RGB1PWM(pwm_g),            // Green
        .RGB2PWM(pwm_r),            // Red
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );
`else
    // Simulation: directly output PWM signals
    assign led_r = pwm_r;
    assign led_g = pwm_g;
    assign led_b = pwm_b;
`endif

endmodule
