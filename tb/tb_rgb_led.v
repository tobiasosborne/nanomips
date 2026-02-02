// =============================================================================
// RGB LED Controller Testbench
// =============================================================================
// Tests the PWM generator and duty cycle registers
// Note: SB_RGBA_DRV primitive is bypassed in simulation
//
// Tests:
// 1. Reset state (all duty cycles = 0, LEDs off)
// 2. Write duty cycles
// 3. PWM output behavior at various duty cycles
// 4. PWM timing verification
// =============================================================================

`timescale 1ns/1ps

`include "nanomips_defs.vh"

module tb_rgb_led;

    // Clock and reset
    reg clk = 0;
    reg rst_n = 0;

    // Memory interface
    reg        sel;
    reg        we;
    reg [15:0] wdata;

    // Blue channel separate interface
    reg        sel_blue;
    reg [7:0]  wdata_blue;

    // LED outputs
    wire led_r;
    wire led_g;
    wire led_b;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // For PWM timing measurement
    integer pwm_high_count_r;
    integer pwm_high_count_g;
    integer pwm_high_count_b;
    integer cycle_count;

    // DUT
    rgb_led dut (
        .clk(clk),
        .rst_n(rst_n),
        .sel(sel),
        .we(we),
        .wdata(wdata),
        .sel_blue(sel_blue),
        .wdata_blue(wdata_blue),
        .led_r(led_r),
        .led_g(led_g),
        .led_b(led_b)
    );

    // Clock generation (10ns period = 100 MHz)
    always #5 clk = ~clk;

    // Helper task: check assertion
    task check;
        input condition;
        input [255:0] test_name;
    begin
        tests = tests + 1;
        if (!condition) begin
            $display("FAIL: %s", test_name);
            errors = errors + 1;
        end else begin
            $display("PASS: %s", test_name);
        end
    end
    endtask

    // Helper task: write R and G duty cycles
    task write_rg;
        input [7:0] red;
        input [7:0] green;
    begin
        @(negedge clk);
        sel = 1;
        we = 1;
        wdata = {green, red};
        @(negedge clk);
        sel = 0;
        we = 0;
    end
    endtask

    // Helper task: write B duty cycle
    task write_b;
        input [7:0] blue;
    begin
        @(negedge clk);
        sel_blue = 1;
        we = 1;
        wdata_blue = blue;
        @(negedge clk);
        sel_blue = 0;
        we = 0;
    end
    endtask

    // Helper task: count PWM high cycles over 256 clock cycles (one PWM period)
    task measure_pwm;
    begin
        pwm_high_count_r = 0;
        pwm_high_count_g = 0;
        pwm_high_count_b = 0;

        // Wait for start of PWM cycle (counter rolls over to 0)
        wait(dut.pwm_counter == 8'hFF);
        @(posedge clk);

        // Count high cycles for one full PWM period (256 clocks)
        for (cycle_count = 0; cycle_count < 256; cycle_count = cycle_count + 1) begin
            @(posedge clk);
            if (led_r) pwm_high_count_r = pwm_high_count_r + 1;
            if (led_g) pwm_high_count_g = pwm_high_count_g + 1;
            if (led_b) pwm_high_count_b = pwm_high_count_b + 1;
        end
    end
    endtask

    initial begin
        $dumpfile("build/tb_rgb_led.vcd");
        $dumpvars(0, tb_rgb_led);

        $display("");
        $display("=== RGB LED Controller Testbench ===");
        $display("");

        // Initialize
        sel = 0;
        we = 0;
        wdata = 0;
        sel_blue = 0;
        wdata_blue = 0;

        // Release reset
        #20 rst_n = 1;
        #10;

        // -----------------------------------------------------------------
        // Test 1: Reset state
        // -----------------------------------------------------------------
        $display("--- Test 1: Reset state ---");
        check(dut.duty_r == 8'h00, "Red duty cycle reset to 0");
        check(dut.duty_g == 8'h00, "Green duty cycle reset to 0");
        check(dut.duty_b == 8'h00, "Blue duty cycle reset to 0");

        // Wait for a full PWM period and check LEDs are off
        measure_pwm;
        check(pwm_high_count_r == 0, "Red LED off after reset");
        check(pwm_high_count_g == 0, "Green LED off after reset");
        check(pwm_high_count_b == 0, "Blue LED off after reset");

        // -----------------------------------------------------------------
        // Test 2: Write duty cycles
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 2: Write duty cycles ---");

        write_rg(8'h80, 8'h40);  // Red=128, Green=64
        write_b(8'hC0);          // Blue=192

        check(dut.duty_r == 8'h80, "Red duty written");
        check(dut.duty_g == 8'h40, "Green duty written");
        check(dut.duty_b == 8'hC0, "Blue duty written");

        // -----------------------------------------------------------------
        // Test 3: PWM output verification (50% duty cycle)
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 3: PWM 50%% duty cycle ---");

        write_rg(8'h80, 8'h80);  // Red=128 (50%), Green=128 (50%)
        write_b(8'h80);          // Blue=128 (50%)

        measure_pwm;
        $display("  Red high count: %0d/256", pwm_high_count_r);
        $display("  Green high count: %0d/256", pwm_high_count_g);
        $display("  Blue high count: %0d/256", pwm_high_count_b);

        check(pwm_high_count_r == 128, "Red PWM 50%% duty");
        check(pwm_high_count_g == 128, "Green PWM 50%% duty");
        check(pwm_high_count_b == 128, "Blue PWM 50%% duty");

        // -----------------------------------------------------------------
        // Test 4: PWM output verification (25% duty cycle)
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 4: PWM 25%% duty cycle ---");

        write_rg(8'h40, 8'h40);  // Red=64 (25%), Green=64 (25%)
        write_b(8'h40);          // Blue=64 (25%)

        measure_pwm;
        $display("  Red high count: %0d/256", pwm_high_count_r);
        $display("  Green high count: %0d/256", pwm_high_count_g);
        $display("  Blue high count: %0d/256", pwm_high_count_b);

        check(pwm_high_count_r == 64, "Red PWM 25%% duty");
        check(pwm_high_count_g == 64, "Green PWM 25%% duty");
        check(pwm_high_count_b == 64, "Blue PWM 25%% duty");

        // -----------------------------------------------------------------
        // Test 5: PWM output verification (100% duty cycle)
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 5: PWM 100%% duty cycle ---");

        write_rg(8'hFF, 8'hFF);  // Red=255, Green=255
        write_b(8'hFF);          // Blue=255

        measure_pwm;
        $display("  Red high count: %0d/256", pwm_high_count_r);
        $display("  Green high count: %0d/256", pwm_high_count_g);
        $display("  Blue high count: %0d/256", pwm_high_count_b);

        // Note: At duty=255, counter < 255 is true for 255 cycles, not 256
        check(pwm_high_count_r == 255, "Red PWM near-100%% duty");
        check(pwm_high_count_g == 255, "Green PWM near-100%% duty");
        check(pwm_high_count_b == 255, "Blue PWM near-100%% duty");

        // -----------------------------------------------------------------
        // Test 6: Independent channel control
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 6: Independent channels ---");

        write_rg(8'h20, 8'h40);  // Red=32, Green=64
        write_b(8'hA0);          // Blue=160

        measure_pwm;
        $display("  Red high count: %0d/256 (expected 32)", pwm_high_count_r);
        $display("  Green high count: %0d/256 (expected 64)", pwm_high_count_g);
        $display("  Blue high count: %0d/256 (expected 160)", pwm_high_count_b);

        check(pwm_high_count_r == 32, "Red PWM 12.5%% duty");
        check(pwm_high_count_g == 64, "Green PWM 25%% duty");
        check(pwm_high_count_b == 160, "Blue PWM 62.5%% duty");

        // -----------------------------------------------------------------
        // Test 7: PWM counter wraps correctly
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 7: PWM counter wrap ---");

        // Run for multiple PWM periods
        write_rg(8'h01, 8'h01);  // Minimum non-zero duty
        write_b(8'h01);

        // First period
        measure_pwm;
        check(pwm_high_count_r == 1, "Red minimum duty period 1");

        // Second period
        measure_pwm;
        check(pwm_high_count_r == 1, "Red minimum duty period 2");

        // Third period
        measure_pwm;
        check(pwm_high_count_r == 1, "Red minimum duty period 3");

        // -----------------------------------------------------------------
        // Test 8: Write enable gating
        // -----------------------------------------------------------------
        $display("");
        $display("--- Test 8: Write enable gating ---");

        write_rg(8'hAA, 8'hBB);
        check(dut.duty_r == 8'hAA, "Setup for WE test");

        // Attempt write with we=0
        @(negedge clk);
        sel = 1;
        we = 0;  // Write disabled
        wdata = 16'h0000;
        @(negedge clk);
        sel = 0;

        check(dut.duty_r == 8'hAA, "Write disabled, red unchanged");
        check(dut.duty_g == 8'hBB, "Write disabled, green unchanged");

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
