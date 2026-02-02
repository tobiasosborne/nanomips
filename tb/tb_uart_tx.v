// =============================================================================
// UART TX Testbench
// =============================================================================
// Verifies:
// - Idle state (line high)
// - Start bit timing
// - Data bit timing and ordering (LSB first)
// - Stop bit timing
// - TX_READY signal behavior
// =============================================================================

`timescale 1ns/1ps

module tb_uart_tx;

    // Clock period (12 MHz = 83.33 ns)
    localparam CLK_PERIOD = 83;

    // Baud divisor for faster simulation (use small divisor)
    // Real: 104 for 115200 baud at 12 MHz
    // Test: 8 cycles per bit for faster sim
    localparam BAUD_DIV = 8;

    // Clock and reset
    reg clk = 0;
    reg rst_n = 0;

    // TX interface
    reg  [7:0]  tx_data;
    reg         tx_start;
    wire        tx_ready;
    reg  [15:0] baud_div;
    wire        tx;

    // Test tracking
    integer errors = 0;
    integer tests = 0;
    integer i;

    // Captured serial data
    reg [7:0] captured_byte;

    // DUT
    uart_tx dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .tx_data  (tx_data),
        .tx_start (tx_start),
        .tx_ready (tx_ready),
        .baud_div (baud_div),
        .tx       (tx)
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

    // Task: Wait one bit time
    task wait_bit;
    begin
        repeat (BAUD_DIV + 1) @(posedge clk);
    end
    endtask

    // Task: Sample bit at mid-point
    task sample_bit;
        output sampled;
    begin
        repeat ((BAUD_DIV + 1) / 2) @(posedge clk);
        sampled = tx;
        repeat ((BAUD_DIV + 1) - (BAUD_DIV + 1) / 2) @(posedge clk);
    end
    endtask

    // Task: Capture a transmitted byte (includes start and stop)
    task capture_byte;
        output [7:0] data;
        reg start_bit, stop_bit;
        reg bit_val;
        integer j;
    begin
        // Wait for start bit (falling edge)
        wait (tx == 1'b0);

        // Sample start bit at mid-point
        repeat ((BAUD_DIV + 1) / 2) @(posedge clk);
        start_bit = tx;
        repeat ((BAUD_DIV + 1) - (BAUD_DIV + 1) / 2) @(posedge clk);

        // Sample 8 data bits
        for (j = 0; j < 8; j = j + 1) begin
            repeat ((BAUD_DIV + 1) / 2) @(posedge clk);
            data[j] = tx;  // LSB first
            repeat ((BAUD_DIV + 1) - (BAUD_DIV + 1) / 2) @(posedge clk);
        end

        // Sample stop bit at mid-point
        repeat ((BAUD_DIV + 1) / 2) @(posedge clk);
        stop_bit = tx;
        repeat ((BAUD_DIV + 1) - (BAUD_DIV + 1) / 2) @(posedge clk);

        check(start_bit == 1'b0, "Start bit is low");
        check(stop_bit == 1'b1, "Stop bit is high");
    end
    endtask

    initial begin
        $dumpfile("build/tb_uart_tx.vcd");
        $dumpvars(0, tb_uart_tx);

        $display("=== UART TX Testbench ===");
        $display("Baud divisor: %0d", BAUD_DIV);
        $display("");

        // Initialize
        tx_data = 8'd0;
        tx_start = 0;
        baud_div = BAUD_DIV;

        // Reset
        #(CLK_PERIOD * 10);
        rst_n = 1;
        #(CLK_PERIOD * 5);

        // -------------------------------------------------------
        // Test 1: Idle state - line should be high
        // -------------------------------------------------------
        check(tx == 1'b1, "Idle state: TX line high");
        check(tx_ready == 1'b1, "Idle state: TX ready");

        // -------------------------------------------------------
        // Test 2: Transmit 0x55 (alternating bits: 01010101)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Transmit 0x55 ---");

        @(negedge clk);
        tx_data = 8'h55;
        tx_start = 1;
        @(posedge clk);  // State transitions here
        #1;  // Allow combinational logic to settle
        tx_start = 0;

        check(tx_ready == 1'b0, "TX busy after start");

        capture_byte(captured_byte);
        check(captured_byte == 8'h55, "Captured byte is 0x55");

        // Wait for TX to become ready
        repeat (5) @(posedge clk);
        check(tx_ready == 1'b1, "TX ready after transmission");

        // -------------------------------------------------------
        // Test 3: Transmit 0xAA (alternating bits: 10101010)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Transmit 0xAA ---");

        tx_data = 8'hAA;
        tx_start = 1;
        @(posedge clk);
        tx_start = 0;

        capture_byte(captured_byte);
        check(captured_byte == 8'hAA, "Captured byte is 0xAA");

        repeat (5) @(posedge clk);

        // -------------------------------------------------------
        // Test 4: Transmit 0x00 (all zeros)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Transmit 0x00 ---");

        tx_data = 8'h00;
        tx_start = 1;
        @(posedge clk);
        tx_start = 0;

        capture_byte(captured_byte);
        check(captured_byte == 8'h00, "Captured byte is 0x00");

        repeat (5) @(posedge clk);

        // -------------------------------------------------------
        // Test 5: Transmit 0xFF (all ones)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Transmit 0xFF ---");

        tx_data = 8'hFF;
        tx_start = 1;
        @(posedge clk);
        tx_start = 0;

        capture_byte(captured_byte);
        check(captured_byte == 8'hFF, "Captured byte is 0xFF");

        repeat (5) @(posedge clk);

        // -------------------------------------------------------
        // Test 6: Transmit 0x41 ('A')
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Transmit 0x41 ('A') ---");

        tx_data = 8'h41;
        tx_start = 1;
        @(posedge clk);
        tx_start = 0;

        capture_byte(captured_byte);
        check(captured_byte == 8'h41, "Captured byte is 0x41 ('A')");

        repeat (5) @(posedge clk);

        // -------------------------------------------------------
        // Test 7: Back-to-back transmissions
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Back-to-back transmissions ---");

        tx_data = 8'h12;
        tx_start = 1;
        @(posedge clk);
        tx_start = 0;

        capture_byte(captured_byte);
        check(captured_byte == 8'h12, "First byte is 0x12");

        // Start next byte immediately when ready
        wait (tx_ready == 1'b1);
        tx_data = 8'h34;
        tx_start = 1;
        @(posedge clk);
        tx_start = 0;

        capture_byte(captured_byte);
        check(captured_byte == 8'h34, "Second byte is 0x34");

        repeat (10) @(posedge clk);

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
