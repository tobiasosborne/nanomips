// =============================================================================
// UART Controller Testbench
// =============================================================================
// Verifies:
// - Register read/write access
// - TX data register (write triggers transmit)
// - RX data register (read clears valid)
// - Status register (TX_READY, RX_VALID)
// - Baud rate register
// - Loopback test (TX -> RX)
// =============================================================================

`timescale 1ns/1ps

module tb_uart;

    // Clock period (12 MHz = 83.33 ns)
    localparam CLK_PERIOD = 83;

    // Baud divisor for faster simulation
    localparam BAUD_DIV = 8;

    // Clock and reset
    reg clk = 0;
    reg rst_n = 0;

    // Memory bus interface
    reg  [3:0]  addr;
    reg  [15:0] wdata;
    wire [15:0] rdata;
    reg         we;
    reg         re;
    reg         cs;

    // Serial I/O (loopback)
    wire        uart_tx;
    wire        uart_rx_in;

    // Loopback: connect TX to RX
    assign uart_rx_in = uart_tx;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // DUT
    uart dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .addr     (addr),
        .wdata    (wdata),
        .rdata    (rdata),
        .we       (we),
        .re       (re),
        .cs       (cs),
        .uart_rx  (uart_rx_in),
        .uart_tx  (uart_tx)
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

    // Task: Write to register
    task write_reg;
        input [3:0] offset;
        input [15:0] data;
    begin
        @(negedge clk);
        addr = offset;
        wdata = data;
        cs = 1;
        we = 1;
        re = 0;
        @(negedge clk);
        cs = 0;
        we = 0;
    end
    endtask

    // Task: Read from register
    task read_reg;
        input [3:0] offset;
        output [15:0] data;
    begin
        @(negedge clk);
        addr = offset;
        cs = 1;
        we = 0;
        re = 1;
        @(negedge clk);
        data = rdata;
        cs = 0;
        re = 0;
    end
    endtask

    // Task: Wait for TX to complete (poll status)
    task wait_tx_ready;
        reg [15:0] status;
    begin
        status = 16'd0;
        while (!(status & 16'h0001)) begin
            read_reg(4'h2, status);  // STATUS register
        end
    end
    endtask

    // Task: Wait for RX valid (poll status)
    task wait_rx_valid;
        reg [15:0] status;
    begin
        status = 16'd0;
        while (!(status & 16'h0002)) begin
            read_reg(4'h2, status);  // STATUS register
        end
    end
    endtask

    reg [15:0] read_data;

    initial begin
        $dumpfile("build/tb_uart.vcd");
        $dumpvars(0, tb_uart);

        $display("=== UART Controller Testbench ===");
        $display("");

        // Initialize
        addr = 0;
        wdata = 0;
        we = 0;
        re = 0;
        cs = 0;

        // Reset
        #(CLK_PERIOD * 10);
        rst_n = 1;
        #(CLK_PERIOD * 5);

        // -------------------------------------------------------
        // Test 1: Read default baud rate
        // -------------------------------------------------------
        $display("--- Test: Default baud rate ---");
        read_reg(4'h4, read_data);  // BAUD register
        check(read_data == 16'd104, "Default baud divisor is 104");

        // -------------------------------------------------------
        // Test 2: Write baud rate
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Write baud rate ---");
        write_reg(4'h4, BAUD_DIV);
        read_reg(4'h4, read_data);
        check(read_data == BAUD_DIV, "Baud divisor updated");

        // -------------------------------------------------------
        // Test 3: Check initial status (TX ready, RX not valid)
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Initial status ---");
        read_reg(4'h2, read_data);
        check((read_data & 16'h0001) == 16'h0001, "TX ready initially");
        check((read_data & 16'h0002) == 16'h0000, "RX not valid initially");

        // -------------------------------------------------------
        // Test 4: Loopback test - transmit and receive
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Loopback 0x55 ---");

        // Write to TX data register
        write_reg(4'h0, 16'h0055);

        // Wait for RX valid (loopback)
        wait_rx_valid();

        // Read RX data
        read_reg(4'h0, read_data);
        check(read_data == 16'h0055, "Loopback received 0x55");

        // Check RX valid cleared after read
        read_reg(4'h2, read_data);
        check((read_data & 16'h0002) == 16'h0000, "RX valid cleared after read");

        // -------------------------------------------------------
        // Test 5: Loopback 0xAA
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Loopback 0xAA ---");

        wait_tx_ready();
        write_reg(4'h0, 16'h00AA);
        wait_rx_valid();
        read_reg(4'h0, read_data);
        check(read_data == 16'h00AA, "Loopback received 0xAA");

        // -------------------------------------------------------
        // Test 6: Loopback ASCII character
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Loopback 'H' (0x48) ---");

        wait_tx_ready();
        write_reg(4'h0, 16'h0048);
        wait_rx_valid();
        read_reg(4'h0, read_data);
        check(read_data == 16'h0048, "Loopback received 'H'");

        // -------------------------------------------------------
        // Test 7: Multiple bytes in sequence
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Multiple bytes ---");

        wait_tx_ready();
        write_reg(4'h0, 16'h0012);
        wait_rx_valid();
        read_reg(4'h0, read_data);
        check(read_data == 16'h0012, "Byte 1: 0x12");

        wait_tx_ready();
        write_reg(4'h0, 16'h0034);
        wait_rx_valid();
        read_reg(4'h0, read_data);
        check(read_data == 16'h0034, "Byte 2: 0x34");

        wait_tx_ready();
        write_reg(4'h0, 16'h0056);
        wait_rx_valid();
        read_reg(4'h0, read_data);
        check(read_data == 16'h0056, "Byte 3: 0x56");

        // -------------------------------------------------------
        // Test 8: Status register during transmission
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Status during TX ---");

        wait_tx_ready();
        write_reg(4'h0, 16'h00FF);

        // Immediately check status - TX should be busy
        @(posedge clk);
        read_reg(4'h2, read_data);
        check((read_data & 16'h0001) == 16'h0000, "TX busy during transmission");

        // Wait and verify completes
        wait_rx_valid();
        read_reg(4'h0, read_data);
        check(read_data == 16'h00FF, "Final byte received");

        // -------------------------------------------------------
        // Test 9: Upper bits of data register read as zero
        // -------------------------------------------------------
        $display("");
        $display("--- Test: Upper bits read as zero ---");

        wait_tx_ready();
        write_reg(4'h0, 16'hFF00);  // Only upper byte set (should be ignored)
        wait_rx_valid();
        read_reg(4'h0, read_data);
        check(read_data == 16'h0000, "Upper bits ignored, received 0x00");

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
