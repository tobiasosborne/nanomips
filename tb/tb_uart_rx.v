// =============================================================================
// UART RX Testbench
// =============================================================================
// Verifies:
// - Start bit detection
// - Mid-bit sampling
// - Data bit capture (LSB first)
// - Stop bit verification
// - RX_VALID signal behavior
// - Overrun/read clearing
// =============================================================================

`timescale 1ns/1ps

module tb_uart_rx;

    // Clock period (12 MHz = 83.33 ns)
    localparam CLK_PERIOD = 83;

    // Baud divisor for faster simulation
    localparam BAUD_DIV = 8;

    // Clock and reset
    reg clk = 0;
    reg rst_n = 0;

    // RX interface
    wire [7:0]  rx_data;
    wire        rx_valid;
    reg         rx_read;
    reg  [15:0] baud_div;
    reg         rx;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // DUT
    uart_rx dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .rx_data  (rx_data),
        .rx_valid (rx_valid),
        .rx_read  (rx_read),
        .baud_div (baud_div),
        .rx       (rx)
    );

    // Clock generation
    always #(CLK_PERIOD/2) clk = ~clk;

    // Task: Check condition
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

    // Task: Send one bit on RX line
    task send_bit;
        input bit_val;
    begin
        rx = bit_val;
        repeat (BAUD_DIV + 1) @(posedge clk);
    end
    endtask

    // Task: Send a complete byte (start + 8 data + stop)
    task send_byte;
        input [7:0] data;
        integer j;
    begin
        // Start bit (low)
        send_bit(1'b0);

        // 8 data bits (LSB first)
        for (j = 0; j < 8; j = j + 1) begin
            send_bit(data[j]);
        end

        // Stop bit (high)
        send_bit(1'b1);
    end
    endtask

    // Task: Send byte with invalid stop bit
    task send_byte_bad_stop;
        input [7:0] data;
        integer j;
    begin
        // Start bit (low)
        send_bit(1'b0);

        // 8 data bits (LSB first)
        for (j = 0; j < 8; j = j + 1) begin
            send_bit(data[j]);
        end

        // Invalid stop bit (low instead of high)
        send_bit(1'b0);

        // Return to idle
        rx = 1'b1;
        repeat (5) @(posedge clk);
    end
    endtask

    initial begin
        $dumpfile("build/tb_uart_rx.vcd");
        $dumpvars(0, tb_uart_rx);

        $display("=== UART RX Testbench ===");
        $display("Baud divisor: %0d", BAUD_DIV);
        $display("");

        // Initialize
        rx = 1'b1;  // Idle high
        rx_read = 0;
        baud_div = BAUD_DIV;

        // Reset
        #(CLK_PERIOD * 10);
        rst_n = 1;
        #(CLK_PERIOD * 5);

        // -------------------------------------------------------
        // Test 1: Idle state
        // -------------------------------------------------------
        check(rx_valid == 1'b0, "Idle state: RX not valid");

        // -------------------------------------------------------
        // Test 2: Receive 0x55 (alternating bits)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Receive 0x55 ---");

        send_byte(8'h55);

        // Wait for processing
        repeat (5) @(posedge clk);

        check(rx_valid == 1'b1, "RX valid after receive");
        check(rx_data == 8'h55, "Received data is 0x55");

        // Clear valid by reading
        rx_read = 1;
        @(posedge clk);
        rx_read = 0;
        @(posedge clk);

        check(rx_valid == 1'b0, "RX valid cleared after read");

        // -------------------------------------------------------
        // Test 3: Receive 0xAA (alternating bits)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Receive 0xAA ---");

        send_byte(8'hAA);
        repeat (5) @(posedge clk);

        check(rx_valid == 1'b1, "RX valid after receive");
        check(rx_data == 8'hAA, "Received data is 0xAA");

        rx_read = 1;
        @(posedge clk);
        rx_read = 0;
        @(posedge clk);

        // -------------------------------------------------------
        // Test 4: Receive 0x00 (all zeros)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Receive 0x00 ---");

        send_byte(8'h00);
        repeat (5) @(posedge clk);

        check(rx_valid == 1'b1, "RX valid after receive");
        check(rx_data == 8'h00, "Received data is 0x00");

        rx_read = 1;
        @(posedge clk);
        rx_read = 0;
        @(posedge clk);

        // -------------------------------------------------------
        // Test 5: Receive 0xFF (all ones)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Receive 0xFF ---");

        send_byte(8'hFF);
        repeat (5) @(posedge clk);

        check(rx_valid == 1'b1, "RX valid after receive");
        check(rx_data == 8'hFF, "Received data is 0xFF");

        rx_read = 1;
        @(posedge clk);
        rx_read = 0;
        @(posedge clk);

        // -------------------------------------------------------
        // Test 6: Receive 0x41 ('A')
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Receive 0x41 ('A') ---");

        send_byte(8'h41);
        repeat (5) @(posedge clk);

        check(rx_valid == 1'b1, "RX valid after receive");
        check(rx_data == 8'h41, "Received data is 0x41 ('A')");

        rx_read = 1;
        @(posedge clk);
        rx_read = 0;
        @(posedge clk);

        // -------------------------------------------------------
        // Test 7: Invalid stop bit (framing error)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Invalid stop bit ---");

        // Save current rx_data for comparison
        send_byte_bad_stop(8'h99);
        repeat (5) @(posedge clk);

        // With invalid stop bit, rx_valid should not be set
        // (or previous value retained, depending on implementation)
        check(rx_valid == 1'b0, "RX not valid with bad stop bit");

        // -------------------------------------------------------
        // Test 8: Receive after framing error
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Receive after framing error ---");

        send_byte(8'h77);
        repeat (5) @(posedge clk);

        check(rx_valid == 1'b1, "RX valid after recovery");
        check(rx_data == 8'h77, "Received data is 0x77");

        rx_read = 1;
        @(posedge clk);
        rx_read = 0;
        @(posedge clk);

        // -------------------------------------------------------
        // Test 9: Back-to-back receives without reading
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Overwrite without read ---");

        send_byte(8'hAB);
        repeat (5) @(posedge clk);
        check(rx_valid == 1'b1, "First byte valid");
        check(rx_data == 8'hAB, "First byte is 0xAB");

        // Don't read, send another
        send_byte(8'hCD);
        repeat (5) @(posedge clk);
        check(rx_valid == 1'b1, "Second byte overwrites");
        check(rx_data == 8'hCD, "Data updated to 0xCD");

        rx_read = 1;
        @(posedge clk);
        rx_read = 0;
        @(posedge clk);

        // -------------------------------------------------------
        // Test 10: Glitch/noise rejection (short pulse)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Noise rejection ---");

        // Short glitch (less than half bit time)
        rx = 1'b0;
        repeat (2) @(posedge clk);  // Very short low pulse
        rx = 1'b1;
        repeat (10) @(posedge clk);

        check(rx_valid == 1'b0, "Noise pulse rejected");

        // -------------------------------------------------------
        // Summary
        // -------------------------------------------------------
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
