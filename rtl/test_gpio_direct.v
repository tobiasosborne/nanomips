// =============================================================================
// Direct GPIO Test - Bypass CPU only
// =============================================================================
// This module drives GPIO directly with a counter, keeping the GPIO module
// and membus intact. If this works but CPU version doesn't, issue is in CPU.
// =============================================================================

module test_gpio_direct (
    input  wire rst_n,
    output wire led_r,
    output wire led_g,
    output wire led_b
);

    // =========================================================================
    // Internal Clock from HFOSC (12 MHz)
    // =========================================================================
    wire clk;

    SB_HFOSC #(
        .CLKHF_DIV("0b10")
    ) u_hfosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    // =========================================================================
    // Power-On Reset
    // =========================================================================
    reg [7:0] por_count = 8'd0;
    wire por_done = por_count[7];

    always @(posedge clk) begin
        if (!por_done)
            por_count <= por_count + 8'd1;
    end

    wire rst_n_int = rst_n && por_done;

    // =========================================================================
    // Simple Counter for LED cycling
    // =========================================================================
    reg [23:0] counter = 24'd0;

    always @(posedge clk) begin
        counter <= counter + 24'd1;
    end

    // Cycle through LED states every ~0.7 seconds
    wire [2:0] led_state = counter[23:21];

    // =========================================================================
    // Generate fake "CPU" writes to GPIO
    // =========================================================================
    // Simulate what the CPU should do:
    // 1. Write 0x0007 to GPIO_DIR (0xF014) - make pins outputs
    // 2. Write led_state to GPIO_OUT (0xF010) - set LED pattern

    // State machine for initialization
    reg [1:0] init_state = 2'd0;
    reg init_done = 1'b0;

    // GPIO interface signals (mimicking CPU dmem interface)
    reg [15:0] gpio_addr;
    reg [15:0] gpio_wdata;
    reg        gpio_we;

    always @(posedge clk) begin
        if (!rst_n_int) begin
            init_state <= 2'd0;
            init_done <= 1'b0;
            gpio_we <= 1'b0;
        end else begin
            case (init_state)
                2'd0: begin
                    // Write GPIO_DIR = 7
                    gpio_addr <= 16'hF014;
                    gpio_wdata <= 16'h0007;
                    gpio_we <= 1'b1;
                    init_state <= 2'd1;
                end
                2'd1: begin
                    gpio_we <= 1'b0;
                    init_state <= 2'd2;
                end
                2'd2: begin
                    // Write GPIO_OUT continuously based on counter
                    gpio_addr <= 16'hF010;
                    gpio_wdata <= {13'd0, led_state};
                    gpio_we <= 1'b1;
                    init_done <= 1'b1;
                    // Stay in this state, keep writing
                end
                default: begin
                    init_state <= 2'd0;
                end
            endcase
        end
    end

    // =========================================================================
    // GPIO Module (same as in nanomips_top)
    // =========================================================================
    // Address decode for GPIO (0xF010-0xF01F)
    wire gpio_sel = (gpio_addr >= 16'hF010) && (gpio_addr <= 16'hF01F);

    wire [15:0] gpio_out;
    wire [15:0] gpio_dir;
    wire [15:0] gpio_rdata;

    gpio u_gpio (
        .clk      (clk),
        .rst_n    (rst_n_int),
        .sel      (gpio_sel),
        .addr     (gpio_addr[2:0]),
        .we       (gpio_we),
        .wdata    (gpio_wdata),
        .rdata    (gpio_rdata),
        .gpio_in  (16'h0000),
        .gpio_out (gpio_out),
        .gpio_dir (gpio_dir)
    );

    // =========================================================================
    // RGB LED Driver
    // =========================================================================
    wire pwm_r = gpio_out[0];
    wire pwm_g = gpio_out[1];
    wire pwm_b = gpio_out[2];

    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),
        .RGB0_CURRENT("0b000011"),
        .RGB1_CURRENT("0b000011"),
        .RGB2_CURRENT("0b000011")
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
