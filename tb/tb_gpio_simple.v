// =============================================================================
// Simple GPIO Test - Full Pipeline Trace
// =============================================================================
// Simulates the simplest possible LED test program and traces every signal
// to identify where the bug is in the CPU → GPIO → LED path
// =============================================================================

`timescale 1ns/1ps

module tb_gpio_simple;

    // =========================================================================
    // Clock and Reset
    // =========================================================================
    reg clk;
    reg rst_n;

    initial begin
        clk = 0;
        forever #41.667 clk = ~clk;  // 12 MHz clock
    end

    // =========================================================================
    // DUT - Using standalone modules (not nanomips_top to avoid SB_* primitives)
    // =========================================================================

    // CPU Core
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
        .rst_n      (rst_n),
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

    // Instruction Memory
    imem u_imem (
        .clk    (clk),
        .addr   (imem_addr),
        .en     (imem_en),
        .data   (imem_data)
    );

    // Memory Bus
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

    // Data Memory
    dmem u_dmem (
        .clk     (clk),
        .addr    (bus_dmem_addr),
        .wdata   (bus_dmem_wdata),
        .we      (bus_dmem_we),
        .byte_en (bus_dmem_byte_en),
        .en      (bus_dmem_en),
        .rdata   (bus_dmem_rdata)
    );

    // GPIO
    wire [15:0] gpio_out;
    wire [15:0] gpio_dir;

    gpio u_gpio (
        .clk      (clk),
        .rst_n    (rst_n),
        .sel      (bus_gpio_sel),
        .addr     (bus_gpio_addr[2:0]),
        .we       (bus_gpio_we),
        .wdata    (bus_gpio_wdata),
        .rdata    (bus_gpio_rdata),
        .gpio_in  (16'h0000),
        .gpio_out (gpio_out),
        .gpio_dir (gpio_dir)
    );

    // =========================================================================
    // Hierarchical Signal Access for Debugging
    // =========================================================================
    wire [15:0] pc = u_core.u_stage_if.u_pc_reg.pc;  // PC register
    wire [15:0] instr_if = u_core.if_instr;
    wire [15:0] instr_id = u_core.id_instr;

    // Register values
    wire [15:0] r1_val = u_core.u_stage_id.u_regfile.regs[1];
    wire [15:0] r2_val = u_core.u_stage_id.u_regfile.regs[2];

    // Pipeline control signals
    wire [1:0] fwd_a = u_core.fwd_a_sel;
    wire [1:0] fwd_b = u_core.fwd_b_sel;
    wire stall = u_core.stall_pc;

    // Memory stage signals
    wire [15:0] mem_addr = u_core.dmem_addr;
    wire [15:0] mem_wdata = u_core.dmem_wdata;
    wire mem_we = u_core.dmem_we;

    // =========================================================================
    // Test
    // =========================================================================
    integer cycle;

    initial begin
        $dumpfile("tb_gpio_simple.vcd");
        $dumpvars(0, tb_gpio_simple);

        // Initialize
        rst_n = 0;
        cycle = 0;

        // Hold reset for a few cycles
        repeat (5) @(posedge clk);
        rst_n = 1;

        $display("=== GPIO Simple Test Starting ===");
        $display("Expected: GPIO_OUT should become 7 (0x0007)");
        $display("");

        // Run for enough cycles to execute the program
        repeat (50) begin
            @(posedge clk);
            cycle = cycle + 1;

            // Print key signals each cycle
            $display("Cycle %3d: PC=%04x IF_instr=%04x ID_instr=%04x | r1=%04x r2=%04x | dmem_addr=%04x dmem_we=%b dmem_wdata=%04x | gpio_sel=%b gpio_we=%b gpio_out=%04x gpio_dir=%04x",
                cycle, pc, instr_if, instr_id,
                r1_val, r2_val,
                dmem_addr, dmem_we, dmem_wdata,
                bus_gpio_sel, bus_gpio_we, gpio_out, gpio_dir);

            // Check for GPIO write
            if (bus_gpio_sel && bus_gpio_we) begin
                $display("  >>> GPIO WRITE: addr=%04x data=%04x", dmem_addr, bus_gpio_wdata);
            end

            // Check if LED is on
            if (gpio_out != 0) begin
                $display("  >>> LED ON! gpio_out=%04x", gpio_out);
            end
        end

        $display("");
        $display("=== Final State ===");
        $display("gpio_out = %04x (expected 0007)", gpio_out);
        $display("gpio_dir = %04x (expected 0007)", gpio_dir);
        $display("r1 = %04x (expected F000)", r1_val);
        $display("r2 = %04x (expected 0007)", r2_val);

        if (gpio_out == 16'h0007 && gpio_dir == 16'h0007) begin
            $display("PASS: GPIO outputs correct!");
        end else begin
            $display("FAIL: GPIO outputs incorrect!");
        end

        $finish;
    end

endmodule
