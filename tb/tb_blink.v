// =============================================================================
// Blink Testbench - Verifies Icarus Verilog works
// =============================================================================

`timescale 1ns/1ps

module tb_blink;

    wire led_r, led_g, led_b;

    // Instantiate DUT
    blink dut (
        .led_r(led_r),
        .led_g(led_g),
        .led_b(led_b)
    );

    // Note: Can't simulate SB_HFOSC/SB_RGBA_DRV directly
    // This just checks compilation works

    initial begin
        $display("=== Blink Testbench ===");
        $display("Note: iCE40 primitives can't be simulated directly");
        $display("This test verifies Icarus Verilog is working");
        #100;
        $display("PASS: Simulation infrastructure working");
        $finish;
    end

endmodule
