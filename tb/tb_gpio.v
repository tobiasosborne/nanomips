// =============================================================================
// GPIO Controller Testbench
// =============================================================================
// Tests:
// 1. Reset state (all outputs and direction = 0)
// 2. Write and read GPIO_OUT register
// 3. Write and read GPIO_DIR register
// 4. GPIO_IN register (read-only, samples external inputs)
// 5. GPIO_IN write is ignored
// 6. Direction control behavior
// =============================================================================

`timescale 1ns/1ps

`include "nanomips_defs.vh"

module tb_gpio;

    // Clock and reset
    reg clk = 0;
    reg rst_n = 0;

    // Memory interface
    reg        sel;
    reg [2:0]  addr;
    reg        we;
    reg [15:0] wdata;
    wire [15:0] rdata;

    // External GPIO pins
    reg  [15:0] gpio_in;
    wire [15:0] gpio_out;
    wire [15:0] gpio_dir;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // DUT
    gpio dut (
        .clk(clk),
        .rst_n(rst_n),
        .sel(sel),
        .addr(addr),
        .we(we),
        .wdata(wdata),
        .rdata(rdata),
        .gpio_in(gpio_in),
        .gpio_out(gpio_out),
        .gpio_dir(gpio_dir)
    );

    // Clock generation (10ns period = 100 MHz)
    always #5 clk = ~clk;

    // Address constants (lower bits of 0xF010, 0xF012, 0xF014)
    localparam [2:0] ADDR_OUT = 3'b000;  // 0xF010 -> addr[2:0] = 0
    localparam [2:0] ADDR_IN  = 3'b010;  // 0xF012 -> addr[2:0] = 2
    localparam [2:0] ADDR_DIR = 3'b100;  // 0xF014 -> addr[2:0] = 4

    // Helper task: check a 16-bit value
    task check16;
        input [15:0] actual;
        input [15:0] expected;
        input [255:0] test_name;
    begin
        tests = tests + 1;
        if (actual !== expected) begin
            $display("FAIL: %s", test_name);
            $display("  Actual: %04x, Expected: %04x", actual, expected);
            errors = errors + 1;
        end else begin
            $display("PASS: %s", test_name);
        end
    end
    endtask

    // Helper task: write a register
    task write_reg;
        input [2:0]  reg_addr;
        input [15:0] data;
    begin
        @(negedge clk);
        sel = 1;
        addr = reg_addr;
        we = 1;
        wdata = data;
        @(negedge clk);
        sel = 0;
        we = 0;
    end
    endtask

    // Helper task: read a register
    task read_reg;
        input [2:0]  reg_addr;
    begin
        @(negedge clk);
        sel = 1;
        addr = reg_addr;
        we = 0;
        #1;  // Small delay for combinational read
    end
    endtask

    initial begin
        $dumpfile("build/tb_gpio.vcd");
        $dumpvars(0, tb_gpio);

        $display("");
        $display("=== GPIO Controller Testbench ===");
        $display("");

        // Initialize
        sel = 0;
        addr = 0;
        we = 0;
        wdata = 0;
        gpio_in = 16'h0000;

        // Release reset
        #20 rst_n = 1;
        #10;

        // -----------------------------------------------------------------
        // Test 1: Reset state
        // -----------------------------------------------------------------
        $display("--- Test 1: Reset state ---");
        check16(gpio_out, 16'h0000, "GPIO_OUT reset to 0");
        check16(gpio_dir, 16'h0000, "GPIO_DIR reset to 0 (all inputs)");

        read_reg(ADDR_OUT);
        check16(rdata, 16'h0000, "GPIO_OUT read after reset");

        read_reg(ADDR_DIR);
        check16(rdata, 16'h0000, "GPIO_DIR read after reset");

        // -----------------------------------------------------------------
        // Test 2: Write and read GPIO_OUT
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 2: GPIO_OUT register ---");
        write_reg(ADDR_OUT, 16'hCAFE);
        check16(gpio_out, 16'hCAFE, "GPIO_OUT output matches written value");

        read_reg(ADDR_OUT);
        check16(rdata, 16'hCAFE, "GPIO_OUT read back");

        write_reg(ADDR_OUT, 16'h1234);
        check16(gpio_out, 16'h1234, "GPIO_OUT second write");

        // -----------------------------------------------------------------
        // Test 3: Write and read GPIO_DIR
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 3: GPIO_DIR register ---");
        write_reg(ADDR_DIR, 16'hFFFF);
        check16(gpio_dir, 16'hFFFF, "GPIO_DIR all outputs");

        read_reg(ADDR_DIR);
        check16(rdata, 16'hFFFF, "GPIO_DIR read back");

        write_reg(ADDR_DIR, 16'h00FF);
        check16(gpio_dir, 16'h00FF, "GPIO_DIR lower byte outputs");

        // -----------------------------------------------------------------
        // Test 4: GPIO_IN samples external inputs
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 4: GPIO_IN register (read-only) ---");
        gpio_in = 16'hBEEF;
        read_reg(ADDR_IN);
        check16(rdata, 16'hBEEF, "GPIO_IN samples external input");

        gpio_in = 16'hDEAD;
        read_reg(ADDR_IN);
        check16(rdata, 16'hDEAD, "GPIO_IN tracks changes");

        gpio_in = 16'h5A5A;
        read_reg(ADDR_IN);
        check16(rdata, 16'h5A5A, "GPIO_IN pattern test");

        // -----------------------------------------------------------------
        // Test 5: GPIO_IN is read-only
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 5: GPIO_IN write ignored ---");
        gpio_in = 16'hAAAA;
        write_reg(ADDR_IN, 16'h0000);  // Attempt to write GPIO_IN
        read_reg(ADDR_IN);
        check16(rdata, 16'hAAAA, "GPIO_IN write ignored, still reads external");

        // -----------------------------------------------------------------
        // Test 6: Chip select behavior
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 6: Chip select behavior ---");
        // Write with sel=0 should be ignored
        write_reg(ADDR_OUT, 16'hFFFF);  // First write to set a known value
        check16(gpio_out, 16'hFFFF, "Setup for sel test");

        @(negedge clk);
        sel = 0;  // Deselected
        addr = ADDR_OUT;
        we = 1;
        wdata = 16'h0000;
        @(negedge clk);
        we = 0;

        check16(gpio_out, 16'hFFFF, "Write with sel=0 ignored");

        // Read with sel=0 should return 0
        @(negedge clk);
        sel = 0;
        addr = ADDR_OUT;
        #1;
        check16(rdata, 16'h0000, "Read with sel=0 returns 0");

        // -----------------------------------------------------------------
        // Test 7: Multiple register independence
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 7: Register independence ---");
        write_reg(ADDR_OUT, 16'h1111);
        write_reg(ADDR_DIR, 16'h2222);
        gpio_in = 16'h3333;

        read_reg(ADDR_OUT);
        check16(rdata, 16'h1111, "GPIO_OUT independent");

        read_reg(ADDR_DIR);
        check16(rdata, 16'h2222, "GPIO_DIR independent");

        read_reg(ADDR_IN);
        check16(rdata, 16'h3333, "GPIO_IN independent");

        // Verify output wires
        check16(gpio_out, 16'h1111, "gpio_out wire");
        check16(gpio_dir, 16'h2222, "gpio_dir wire");

        // -----------------------------------------------------------------
        // Test 8: Reserved address reads as zero
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 8: Reserved address behavior ---");
        @(negedge clk);
        sel = 1;
        addr = 3'b110;  // Reserved address 0xF016
        we = 0;
        #1;
        check16(rdata, 16'h0000, "Reserved address reads as zero");

        // -----------------------------------------------------------------
        // Summary
        // -----------------------------------------------------------------
        $display("");
        $display("=== Test Summary ===");
        $display("Tests: %0d, Errors: %0d", tests, errors);
        if (errors == 0) begin
            $display("PASS: All tests passed!");
        end else begin
            $display("FAIL: %0d test(s) failed", errors);
        end

        $finish;
    end

endmodule
