// =============================================================================
// Nano MIPS Top-Level for UPduino v3.1
// =============================================================================
// Integrates: Core + IMEM + DMEM + GPIO -> RGB LED
// =============================================================================

module nanomips_top (
    input  wire        rst_n,      // External reset (directly active low)

    // RGB LED outputs
    output wire        led_r,
    output wire        led_g,
    output wire        led_b,

    // Debug outputs on GPIO pins for oscilloscope probing
    output wire [15:0] dbg_gpio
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
    // Power-On Reset Counter (handles floating rst_n pin)
    // =========================================================================
    // Count up from 0 on power-on, release reset after counter saturates
    // This ensures clean startup even if external reset pin is floating
    reg [7:0] por_count = 8'd0;
    wire por_done = por_count[7];  // Done after 128 cycles (~10us at 12MHz)

    always @(posedge clk) begin
        if (!por_done)
            por_count <= por_count + 8'd1;
    end

    // =========================================================================
    // Reset Synchronizer
    // =========================================================================
    // Combine external reset with power-on reset
    wire rst_n_combined = rst_n && por_done;

    reg [2:0] rst_sync;
    wire rst_n_sync = rst_sync[2];

    always @(posedge clk or negedge rst_n_combined) begin
        if (!rst_n_combined)
            rst_sync <= 3'b000;
        else
            rst_sync <= {rst_sync[1:0], 1'b1};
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

    // Debug signals from core
    wire [15:0] dbg_pc;
    wire [15:0] dbg_instr;
    wire        dbg_branch_taken;
    wire        dbg_jump;
    wire        dbg_mem_write;
    wire        dbg_mem_read;
    wire        dbg_reg_write;
    wire        dbg_stall;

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
        .dmem_rdata (dmem_rdata),
        .dbg_pc           (dbg_pc),
        .dbg_instr        (dbg_instr),
        .dbg_branch_taken (dbg_branch_taken),
        .dbg_jump         (dbg_jump),
        .dbg_mem_write    (dbg_mem_write),
        .dbg_mem_read     (dbg_mem_read),
        .dbg_reg_write    (dbg_reg_write),
        .dbg_stall        (dbg_stall)
    );

    // =========================================================================
    // Instruction Memory (EBR)
    // =========================================================================
    imem u_imem (
        .clk    (clk),
        .addr   (imem_addr),
        .en     (imem_en),
        .data   (imem_data)
    );

    // =========================================================================
    // Memory Bus (Address Decoder)
    // =========================================================================
    wire        bus_dmem_sel, bus_uart_sel, bus_gpio_sel;
    wire [14:0] bus_dmem_addr;
    wire [15:0] bus_dmem_wdata;
    wire        bus_dmem_we;
    wire [1:0]  bus_dmem_byte_en;
    wire        bus_dmem_en;
    wire [15:0] bus_dmem_rdata;

    wire [3:0]  bus_gpio_addr;
    wire [15:0] bus_gpio_wdata;
    wire        bus_gpio_we;
    wire        bus_gpio_re;
    wire [15:0] bus_gpio_rdata;

    // Core outputs full 16-bit address for peripheral routing
    membus u_membus (
        .addr       (dmem_addr),
        .write_data (dmem_wdata),
        .write_en   (dmem_we),
        .byte_en    (dmem_byte_en),
        .mem_read   (dmem_en && !dmem_we),
        .read_data  (dmem_rdata),
        .dmem_sel   (bus_dmem_sel),
        .uart_sel   (bus_uart_sel),
        .gpio_sel   (bus_gpio_sel),
        .dmem_addr  (bus_dmem_addr),
        .dmem_wdata (bus_dmem_wdata),
        .dmem_we    (bus_dmem_we),
        .dmem_byte_en(bus_dmem_byte_en),
        .dmem_en    (bus_dmem_en),
        .dmem_rdata (bus_dmem_rdata),
        .uart_addr  (),
        .uart_wdata (),
        .uart_we    (),
        .uart_re    (),
        .uart_rdata (16'h0000),
        .gpio_addr  (bus_gpio_addr),
        .gpio_wdata (bus_gpio_wdata),
        .gpio_we    (bus_gpio_we),
        .gpio_re    (bus_gpio_re),
        .gpio_rdata (bus_gpio_rdata)
    );

    // =========================================================================
    // Data Memory (SPRAM)
    // =========================================================================
    dmem u_dmem (
        .clk     (clk),
        .addr    (bus_dmem_addr),
        .wdata   (bus_dmem_wdata),
        .we      (bus_dmem_we),
        .byte_en (bus_dmem_byte_en),
        .en      (bus_dmem_en),
        .rdata   (bus_dmem_rdata)
    );

    // =========================================================================
    // GPIO Controller
    // =========================================================================
    wire [15:0] gpio_out;
    wire [15:0] gpio_dir;

    gpio u_gpio (
        .clk      (clk),
        .rst_n    (rst_n_sync),
        .sel      (bus_gpio_sel),
        .addr     (bus_gpio_addr[2:0]),  // Lower 3 bits; gpio uses [2:1] for register select
        .we       (bus_gpio_we),
        .wdata    (bus_gpio_wdata),
        .rdata    (bus_gpio_rdata),
        .gpio_in  (16'h0000),
        .gpio_out (gpio_out),
        .gpio_dir (gpio_dir)
    );

    // =========================================================================
    // RGB LED Driver (directly from GPIO bits 0-2)
    // =========================================================================
    // GPIO_OUT[0] = Red, [1] = Green, [2] = Blue
    wire pwm_r = gpio_out[0];
    wire pwm_g = gpio_out[1];
    wire pwm_b = gpio_out[2];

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

    // =========================================================================
    // Debug GPIO Outputs for Oscilloscope Probing
    // =========================================================================
    // Pin mapping (directly readable labels):
    //   dbg_gpio[0]  = clk_div     - Clock divided by 256 (~47kHz)
    //   dbg_gpio[1]  = PC[1]       - Program counter bit 1
    //   dbg_gpio[2]  = PC[2]       - Program counter bit 2
    //   dbg_gpio[3]  = PC[3]       - Program counter bit 3
    //   dbg_gpio[4]  = PC[4]       - Program counter bit 4
    //   dbg_gpio[5]  = PC[5]       - Program counter bit 5
    //   dbg_gpio[6]  = branch_taken - Branch executed
    //   dbg_gpio[7]  = jump        - Jump (J/JAL/JR) executed
    //   dbg_gpio[8]  = mem_write   - Store operation
    //   dbg_gpio[9]  = mem_read    - Load operation
    //   dbg_gpio[10] = reg_write   - Register writeback
    //   dbg_gpio[11] = stall       - Pipeline stall
    //   dbg_gpio[12] = instr[12]   - Instruction bit (opcode)
    //   dbg_gpio[13] = instr[13]   - Instruction bit (opcode)
    //   dbg_gpio[14] = instr[14]   - Instruction bit (opcode)
    //   dbg_gpio[15] = instr[15]   - Instruction bit (opcode)

    // Divided clock for easier scope triggering
    reg [7:0] clk_divider = 8'd0;
    always @(posedge clk) clk_divider <= clk_divider + 8'd1;

    assign dbg_gpio[0]  = clk_divider[7];   // ~47kHz clock
    assign dbg_gpio[1]  = dbg_pc[1];
    assign dbg_gpio[2]  = dbg_pc[2];
    assign dbg_gpio[3]  = dbg_pc[3];
    assign dbg_gpio[4]  = dbg_pc[4];
    assign dbg_gpio[5]  = dbg_pc[5];
    assign dbg_gpio[6]  = dbg_branch_taken;
    assign dbg_gpio[7]  = dbg_jump;
    assign dbg_gpio[8]  = dbg_mem_write;
    assign dbg_gpio[9]  = dbg_mem_read;
    assign dbg_gpio[10] = dbg_reg_write;
    assign dbg_gpio[11] = dbg_stall;
    assign dbg_gpio[12] = dbg_instr[12];
    assign dbg_gpio[13] = dbg_instr[13];
    assign dbg_gpio[14] = dbg_instr[14];
    assign dbg_gpio[15] = dbg_instr[15];

endmodule
