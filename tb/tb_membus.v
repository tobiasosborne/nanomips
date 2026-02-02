// =============================================================================
// Nano MIPS Memory Bus Testbench
// =============================================================================
// Tests address decoding, read routing, write routing, and unmapped addresses
// =============================================================================

`timescale 1ns/1ps
`include "nanomips_defs.vh"

module tb_membus;

    // CPU interface
    reg  [15:0] addr;
    reg  [15:0] write_data;
    reg         write_en;
    reg  [1:0]  byte_en;
    reg         mem_read;

    // Read data output
    wire [15:0] read_data;

    // Device select signals
    wire        dmem_sel;
    wire        uart_sel;
    wire        gpio_sel;

    // DMEM interface
    wire [14:0] dmem_addr;
    wire [15:0] dmem_wdata;
    wire        dmem_we;
    wire [1:0]  dmem_byte_en;
    wire        dmem_en;
    reg  [15:0] dmem_rdata;

    // UART interface
    wire [3:0]  uart_addr;
    wire [15:0] uart_wdata;
    wire        uart_we;
    wire        uart_re;
    reg  [15:0] uart_rdata;

    // GPIO interface
    wire [3:0]  gpio_addr;
    wire [15:0] gpio_wdata;
    wire        gpio_we;
    wire        gpio_re;
    reg  [15:0] gpio_rdata;

    // Instantiate memory bus
    membus uut (
        .addr         (addr),
        .write_data   (write_data),
        .write_en     (write_en),
        .byte_en      (byte_en),
        .mem_read     (mem_read),
        .read_data    (read_data),
        .dmem_sel     (dmem_sel),
        .uart_sel     (uart_sel),
        .gpio_sel     (gpio_sel),
        .dmem_addr    (dmem_addr),
        .dmem_wdata   (dmem_wdata),
        .dmem_we      (dmem_we),
        .dmem_byte_en (dmem_byte_en),
        .dmem_en      (dmem_en),
        .dmem_rdata   (dmem_rdata),
        .uart_addr    (uart_addr),
        .uart_wdata   (uart_wdata),
        .uart_we      (uart_we),
        .uart_re      (uart_re),
        .uart_rdata   (uart_rdata),
        .gpio_addr    (gpio_addr),
        .gpio_wdata   (gpio_wdata),
        .gpio_we      (gpio_we),
        .gpio_re      (gpio_re),
        .gpio_rdata   (gpio_rdata)
    );

    // Test counters
    integer tests_passed = 0;
    integer tests_failed = 0;

    // Task to check a value
    task check_value;
        input [15:0] actual;
        input [15:0] expected;
        input [255:0] name;
        begin
            if (actual === expected) begin
                $display("PASS: %s = %04h", name, actual);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %04h, got %04h", name, expected, actual);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    // Task to check a single bit
    task check_bit;
        input actual;
        input expected;
        input [255:0] name;
        begin
            if (actual === expected) begin
                $display("PASS: %s = %b", name, actual);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %b, got %b", name, expected, actual);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    // Task to check 4-bit value
    task check_4bit;
        input [3:0] actual;
        input [3:0] expected;
        input [255:0] name;
        begin
            if (actual === expected) begin
                $display("PASS: %s = %01h", name, actual);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %01h, got %01h", name, expected, actual);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    // Task to check 2-bit value
    task check_2bit;
        input [1:0] actual;
        input [1:0] expected;
        input [255:0] name;
        begin
            if (actual === expected) begin
                $display("PASS: %s = %b", name, actual);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %b, got %b", name, expected, actual);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    // Task to check 15-bit value
    task check_15bit;
        input [14:0] actual;
        input [14:0] expected;
        input [255:0] name;
        begin
            if (actual === expected) begin
                $display("PASS: %s = %04h", name, actual);
                tests_passed = tests_passed + 1;
            end else begin
                $display("FAIL: %s - expected %04h, got %04h", name, expected, actual);
                tests_failed = tests_failed + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("build/tb_membus.vcd");
        $dumpvars(0, tb_membus);

        $display("=== Memory Bus Testbench ===");
        $display("");

        // Initialize signals
        addr = 16'h0000;
        write_data = 16'h0000;
        write_en = 1'b0;
        byte_en = 2'b00;
        mem_read = 1'b0;
        dmem_rdata = 16'h0000;
        uart_rdata = 16'h0000;
        gpio_rdata = 16'h0000;

        // ---------------------------------------------------------------------
        // Address Decode Tests - DMEM Region
        // ---------------------------------------------------------------------
        $display("--- DMEM Region Address Decode Tests ---");

        // Start of DMEM region (0x1000)
        addr = 16'h1000;
        #1;
        check_bit(dmem_sel, 1'b1, "DMEM select at 0x1000");
        check_bit(uart_sel, 1'b0, "Not UART at 0x1000");
        check_bit(gpio_sel, 1'b0, "Not GPIO at 0x1000");

        // End of DMEM region (0x8FFF)
        addr = 16'h8FFF;
        #1;
        check_bit(dmem_sel, 1'b1, "DMEM select at 0x8FFF");
        check_bit(uart_sel, 1'b0, "Not UART at 0x8FFF");
        check_bit(gpio_sel, 1'b0, "Not GPIO at 0x8FFF");

        // Middle of DMEM region
        addr = 16'h5000;
        #1;
        check_bit(dmem_sel, 1'b1, "DMEM select at 0x5000");

        // Just before DMEM (0x0FFF)
        addr = 16'h0FFF;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0x0FFF");

        // Just after DMEM (0x9000)
        addr = 16'h9000;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0x9000");

        // ---------------------------------------------------------------------
        // Address Decode Tests - UART Region
        // ---------------------------------------------------------------------
        $display("");
        $display("--- UART Region Address Decode Tests ---");

        // Start of UART region (0xF000)
        addr = 16'hF000;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0xF000");
        check_bit(uart_sel, 1'b1, "UART select at 0xF000");
        check_bit(gpio_sel, 1'b0, "Not GPIO at 0xF000");

        // End of UART region (0xF00F)
        addr = 16'hF00E;
        #1;
        check_bit(uart_sel, 1'b1, "UART select at 0xF00E");

        // UART data register (0xF000)
        addr = 16'hF000;
        #1;
        check_bit(uart_sel, 1'b1, "UART select at UART_DATA");

        // UART status register (0xF002)
        addr = 16'hF002;
        #1;
        check_bit(uart_sel, 1'b1, "UART select at UART_STATUS");

        // Just outside UART (0xF010 = GPIO start)
        addr = 16'hF010;
        #1;
        check_bit(uart_sel, 1'b0, "Not UART at 0xF010");

        // ---------------------------------------------------------------------
        // Address Decode Tests - GPIO Region
        // ---------------------------------------------------------------------
        $display("");
        $display("--- GPIO Region Address Decode Tests ---");

        // Start of GPIO region (0xF010)
        addr = 16'hF010;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0xF010");
        check_bit(uart_sel, 1'b0, "Not UART at 0xF010");
        check_bit(gpio_sel, 1'b1, "GPIO select at 0xF010");

        // End of GPIO region (0xF01F)
        addr = 16'hF01E;
        #1;
        check_bit(gpio_sel, 1'b1, "GPIO select at 0xF01E");

        // GPIO_OUT register (0xF010)
        addr = 16'hF010;
        #1;
        check_bit(gpio_sel, 1'b1, "GPIO select at GPIO_OUT");

        // GPIO_IN register (0xF012)
        addr = 16'hF012;
        #1;
        check_bit(gpio_sel, 1'b1, "GPIO select at GPIO_IN");

        // GPIO_DIR register (0xF014)
        addr = 16'hF014;
        #1;
        check_bit(gpio_sel, 1'b1, "GPIO select at GPIO_DIR");

        // Just outside GPIO (0xF020)
        addr = 16'hF020;
        #1;
        check_bit(gpio_sel, 1'b0, "Not GPIO at 0xF020");

        // ---------------------------------------------------------------------
        // Unmapped Region Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Unmapped Region Tests ---");

        // Instruction memory region (should not be on data bus)
        addr = 16'h0000;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0x0000");
        check_bit(uart_sel, 1'b0, "Not UART at 0x0000");
        check_bit(gpio_sel, 1'b0, "Not GPIO at 0x0000");

        // Reserved region (0x0800 - 0x0FFF)
        addr = 16'h0800;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0x0800");

        // Reserved region (0x9000 - 0xEFFF)
        addr = 16'hA000;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0xA000");
        check_bit(uart_sel, 1'b0, "Not UART at 0xA000");
        check_bit(gpio_sel, 1'b0, "Not GPIO at 0xA000");

        // Reserved I/O expansion (0xF020 - 0xFFFF)
        addr = 16'hF100;
        #1;
        check_bit(dmem_sel, 1'b0, "Not DMEM at 0xF100");
        check_bit(uart_sel, 1'b0, "Not UART at 0xF100");
        check_bit(gpio_sel, 1'b0, "Not GPIO at 0xF100");

        // ---------------------------------------------------------------------
        // DMEM Address Calculation Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- DMEM Address Calculation Tests ---");

        // Start of DMEM (0x1000 -> offset 0x0000)
        addr = 16'h1000;
        #1;
        check_15bit(dmem_addr, 15'h0000, "DMEM addr at 0x1000 -> 0x0000");

        // Middle of DMEM (0x5000 -> offset 0x4000)
        addr = 16'h5000;
        #1;
        check_15bit(dmem_addr, 15'h4000, "DMEM addr at 0x5000 -> 0x4000");

        // End of DMEM (0x8FFE -> offset 0x7FFE)
        addr = 16'h8FFE;
        #1;
        check_15bit(dmem_addr, 15'h7FFE, "DMEM addr at 0x8FFE -> 0x7FFE");

        // Odd address test
        addr = 16'h1001;
        #1;
        check_15bit(dmem_addr, 15'h0001, "DMEM addr at 0x1001 -> 0x0001");

        // ---------------------------------------------------------------------
        // UART/GPIO Address Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- UART/GPIO Address Tests ---");

        // UART DATA (0xF000 -> register addr 0x0)
        addr = 16'hF000;
        #1;
        check_4bit(uart_addr, 4'h0, "UART addr at 0xF000 -> 0x0");

        // UART STATUS (0xF002 -> register addr 0x2)
        addr = 16'hF002;
        #1;
        check_4bit(uart_addr, 4'h2, "UART addr at 0xF002 -> 0x2");

        // UART BAUD (0xF004 -> register addr 0x4)
        addr = 16'hF004;
        #1;
        check_4bit(uart_addr, 4'h4, "UART addr at 0xF004 -> 0x4");

        // GPIO OUT (0xF010 -> register addr 0x0)
        addr = 16'hF010;
        #1;
        check_4bit(gpio_addr, 4'h0, "GPIO addr at 0xF010 -> 0x0");

        // GPIO IN (0xF012 -> register addr 0x2)
        addr = 16'hF012;
        #1;
        check_4bit(gpio_addr, 4'h2, "GPIO addr at 0xF012 -> 0x2");

        // GPIO DIR (0xF014 -> register addr 0x4)
        addr = 16'hF014;
        #1;
        check_4bit(gpio_addr, 4'h4, "GPIO addr at 0xF014 -> 0x4");

        // ---------------------------------------------------------------------
        // Read Routing Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Read Routing Tests ---");

        mem_read = 1'b1;
        write_en = 1'b0;

        // Read from DMEM
        addr = 16'h1000;
        dmem_rdata = 16'hDEAD;
        uart_rdata = 16'h1111;
        gpio_rdata = 16'h2222;
        #1;
        check_value(read_data, 16'hDEAD, "Read from DMEM returns dmem_rdata");
        check_bit(dmem_en, 1'b1, "DMEM enable on read");
        check_bit(dmem_we, 1'b0, "DMEM write disabled on read");

        // Read from UART
        addr = 16'hF000;
        dmem_rdata = 16'hDEAD;
        uart_rdata = 16'hBEEF;
        gpio_rdata = 16'h2222;
        #1;
        check_value(read_data, 16'hBEEF, "Read from UART returns uart_rdata");
        check_bit(uart_re, 1'b1, "UART read enable on read");
        check_bit(uart_we, 1'b0, "UART write disabled on read");

        // Read from GPIO
        addr = 16'hF010;
        dmem_rdata = 16'hDEAD;
        uart_rdata = 16'hBEEF;
        gpio_rdata = 16'hCAFE;
        #1;
        check_value(read_data, 16'hCAFE, "Read from GPIO returns gpio_rdata");
        check_bit(gpio_re, 1'b1, "GPIO read enable on read");
        check_bit(gpio_we, 1'b0, "GPIO write disabled on read");

        // Read from unmapped address returns 0
        addr = 16'h0500;
        dmem_rdata = 16'hDEAD;
        uart_rdata = 16'hBEEF;
        gpio_rdata = 16'hCAFE;
        #1;
        check_value(read_data, 16'h0000, "Read from unmapped returns 0x0000");

        // Read from another unmapped address
        addr = 16'hF100;
        #1;
        check_value(read_data, 16'h0000, "Read from 0xF100 (reserved) returns 0x0000");

        mem_read = 1'b0;

        // ---------------------------------------------------------------------
        // Write Routing Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Write Routing Tests ---");

        mem_read = 1'b0;
        write_en = 1'b1;
        write_data = 16'h1234;
        byte_en = 2'b11;

        // Write to DMEM
        addr = 16'h1000;
        #1;
        check_bit(dmem_we, 1'b1, "DMEM write enable on write");
        check_bit(dmem_en, 1'b1, "DMEM enable on write");
        check_value(dmem_wdata, 16'h1234, "DMEM receives write data");
        check_2bit(dmem_byte_en, 2'b11, "DMEM receives byte enables");
        check_bit(uart_we, 1'b0, "UART write disabled for DMEM write");
        check_bit(gpio_we, 1'b0, "GPIO write disabled for DMEM write");

        // Write to UART
        addr = 16'hF000;
        write_data = 16'h5678;
        #1;
        check_bit(uart_we, 1'b1, "UART write enable on write");
        check_value(uart_wdata, 16'h5678, "UART receives write data");
        check_bit(dmem_we, 1'b0, "DMEM write disabled for UART write");
        check_bit(gpio_we, 1'b0, "GPIO write disabled for UART write");

        // Write to GPIO
        addr = 16'hF010;
        write_data = 16'h9ABC;
        #1;
        check_bit(gpio_we, 1'b1, "GPIO write enable on write");
        check_value(gpio_wdata, 16'h9ABC, "GPIO receives write data");
        check_bit(dmem_we, 1'b0, "DMEM write disabled for GPIO write");
        check_bit(uart_we, 1'b0, "UART write disabled for GPIO write");

        // Write to unmapped address - all write enables should be 0
        addr = 16'h0500;
        write_data = 16'hDEAD;
        #1;
        check_bit(dmem_we, 1'b0, "DMEM write disabled for unmapped write");
        check_bit(uart_we, 1'b0, "UART write disabled for unmapped write");
        check_bit(gpio_we, 1'b0, "GPIO write disabled for unmapped write");

        write_en = 1'b0;

        // ---------------------------------------------------------------------
        // Byte Enable Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Byte Enable Tests ---");

        write_en = 1'b1;
        addr = 16'h1000;

        // Word write (both bytes)
        byte_en = 2'b11;
        #1;
        check_2bit(dmem_byte_en, 2'b11, "Word write: byte_en = 11");

        // Low byte write
        byte_en = 2'b01;
        #1;
        check_2bit(dmem_byte_en, 2'b01, "Low byte write: byte_en = 01");

        // High byte write
        byte_en = 2'b10;
        #1;
        check_2bit(dmem_byte_en, 2'b10, "High byte write: byte_en = 10");

        write_en = 1'b0;

        // ---------------------------------------------------------------------
        // No Operation Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- No Operation Tests ---");

        mem_read = 1'b0;
        write_en = 1'b0;
        addr = 16'h1000;
        #1;
        check_bit(dmem_en, 1'b0, "DMEM disabled when no operation");
        check_bit(dmem_we, 1'b0, "DMEM write disabled when no operation");
        check_bit(uart_re, 1'b0, "UART read disabled when no operation");
        check_bit(uart_we, 1'b0, "UART write disabled when no operation");
        check_bit(gpio_re, 1'b0, "GPIO read disabled when no operation");
        check_bit(gpio_we, 1'b0, "GPIO write disabled when no operation");

        // ---------------------------------------------------------------------
        // Boundary Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Boundary Tests ---");

        mem_read = 1'b1;

        // DMEM start boundary
        addr = 16'h0FFF;
        dmem_rdata = 16'hAAAA;
        #1;
        check_bit(dmem_sel, 1'b0, "Below DMEM (0x0FFF) not selected");
        check_value(read_data, 16'h0000, "Below DMEM returns 0");

        addr = 16'h1000;
        #1;
        check_bit(dmem_sel, 1'b1, "At DMEM start (0x1000) selected");
        check_value(read_data, 16'hAAAA, "At DMEM start returns dmem_rdata");

        // DMEM end boundary
        addr = 16'h8FFF;
        #1;
        check_bit(dmem_sel, 1'b1, "At DMEM end (0x8FFF) selected");

        addr = 16'h9000;
        #1;
        check_bit(dmem_sel, 1'b0, "After DMEM (0x9000) not selected");

        // UART/GPIO boundary
        addr = 16'hF00F;
        uart_rdata = 16'hBBBB;
        #1;
        check_bit(uart_sel, 1'b1, "At UART end (0xF00F) selected");

        addr = 16'hF010;
        gpio_rdata = 16'hCCCC;
        #1;
        check_bit(uart_sel, 1'b0, "At GPIO start (0xF010) UART not selected");
        check_bit(gpio_sel, 1'b1, "At GPIO start (0xF010) GPIO selected");
        check_value(read_data, 16'hCCCC, "At GPIO start returns gpio_rdata");

        addr = 16'hF01F;
        #1;
        check_bit(gpio_sel, 1'b1, "At GPIO end (0xF01F) selected");

        addr = 16'hF020;
        #1;
        check_bit(gpio_sel, 1'b0, "After GPIO (0xF020) not selected");
        check_value(read_data, 16'h0000, "After GPIO returns 0");

        mem_read = 1'b0;

        // ---------------------------------------------------------------------
        // Summary
        // ---------------------------------------------------------------------
        $display("");
        $display("=== Test Summary ===");
        $display("Passed: %0d", tests_passed);
        $display("Failed: %0d", tests_failed);

        if (tests_failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule
