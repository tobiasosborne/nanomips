// =============================================================================
// CPU Test with Hardcoded IMEM
// =============================================================================
// Uses hardcoded instruction memory to verify CPU works when IMEM is definitely
// initialized. If this works, the issue is $readmemh not working in synthesis.
// =============================================================================

module test_cpu_hardcoded (
    input  wire rst_n,
    output wire led_r,
    output wire led_g,
    output wire led_b
);

    // =========================================================================
    // Clock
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

    reg [2:0] rst_sync;
    wire rst_n_sync = rst_sync[2];

    always @(posedge clk or negedge por_done) begin
        if (!por_done)
            rst_sync <= 3'b000;
        else
            rst_sync <= {rst_sync[1:0], rst_n};
    end

    // =========================================================================
    // CPU Core
    // =========================================================================
    wire [10:0] imem_addr;
    wire        imem_en;
    wire [15:0] imem_data;
    wire [15:0] dmem_addr;
    wire [15:0] dmem_wdata;
    wire        dmem_we;
    wire [1:0]  dmem_byte_en;
    wire        dmem_en;
    wire [15:0] dmem_rdata;

    nanomips_core u_core (
        .clk        (clk),
        .rst_n      (rst_n_sync),
        .imem_addr  (imem_addr),
        .imem_en    (imem_en),
        .imem_data  (imem_data),
        .dmem_addr  (dmem_addr),
        .dmem_wdata (dmem_wdata),
        .dmem_we    (dmem_we),
        .dmem_byte_en(dmem_byte_en),
        .dmem_en    (dmem_en),
        .dmem_rdata (dmem_rdata)
    );

    // =========================================================================
    // Hardcoded Instruction Memory
    // =========================================================================
    // Program:
    //   0x0000: LUI r1, 60      (0x723C)  ; r1 = 0xF000
    //   0x0002: ADDI r2, r0, 7  (0x1407)  ; r2 = 7
    //   0x0004: SW r2, 20(r1)   (0x9454)  ; GPIO_DIR = 7
    //   0x0006: SW r2, 16(r1)   (0x9450)  ; GPIO_OUT = 7
    //   0x0008: J 0x0008        (0xF004)  ; infinite loop
    //   0x000A: NOP             (0x0000)

    reg [15:0] imem_data_reg;

    always @(posedge clk) begin
        if (imem_en) begin
            case (imem_addr[10:1])  // Word address
                10'd0:  imem_data_reg <= 16'h723C;  // LUI r1, 60
                10'd1:  imem_data_reg <= 16'h1407;  // ADDI r2, r0, 7
                10'd2:  imem_data_reg <= 16'h9454;  // SW r2, 20(r1)
                10'd3:  imem_data_reg <= 16'h9450;  // SW r2, 16(r1)
                10'd4:  imem_data_reg <= 16'hF004;  // J 0x0008
                10'd5:  imem_data_reg <= 16'h0000;  // NOP
                default: imem_data_reg <= 16'h0000; // NOP for all else
            endcase
        end
    end

    assign imem_data = imem_data_reg;

    // =========================================================================
    // GPIO (directly, no membus needed for this simple test)
    // =========================================================================
    wire gpio_sel = (dmem_addr >= 16'hF010) && (dmem_addr <= 16'hF01F);
    wire gpio_we = dmem_we && gpio_sel;

    wire [15:0] gpio_out;
    wire [15:0] gpio_dir;

    gpio u_gpio (
        .clk      (clk),
        .rst_n    (rst_n_sync),
        .sel      (gpio_sel),
        .addr     (dmem_addr[2:0]),
        .we       (gpio_we),
        .wdata    (dmem_wdata),
        .rdata    (),
        .gpio_in  (16'h0000),
        .gpio_out (gpio_out),
        .gpio_dir (gpio_dir)
    );

    // Provide read data (GPIO or 0)
    assign dmem_rdata = gpio_sel ? gpio_out : 16'h0000;

    // =========================================================================
    // RGB LED Driver
    // =========================================================================
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),
        .RGB0_CURRENT("0b000011"),
        .RGB1_CURRENT("0b000011"),
        .RGB2_CURRENT("0b000011")
    ) u_rgb_drv (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(gpio_out[2]),
        .RGB1PWM(gpio_out[1]),
        .RGB2PWM(gpio_out[0]),
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );

endmodule
