// =============================================================================
// Counter Testbench - Verifies Icarus Verilog works
// =============================================================================

`timescale 1ns/1ps

module tb_counter;

    reg clk = 0;
    reg rst_n = 0;
    wire [7:0] count;

    // Simple counter for testing
    counter dut (
        .clk(clk),
        .rst_n(rst_n),
        .count(count)
    );

    // Clock generation (10ns period = 100MHz)
    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/sim.vcd");
        $dumpvars(0, tb_counter);

        $display("=== Counter Testbench ===");

        // Reset
        #20 rst_n = 1;

        // Run for a bit
        #200;

        // Check counter incremented
        if (count > 0) begin
            $display("PASS: Counter working, value = %d", count);
        end else begin
            $display("FAIL: Counter stuck at 0");
        end

        $finish;
    end

endmodule

// Simple counter module for testing
module counter (
    input wire clk,
    input wire rst_n,
    output reg [7:0] count
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            count <= 8'd0;
        else
            count <= count + 8'd1;
    end

endmodule
