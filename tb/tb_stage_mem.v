// =============================================================================
// Nano MIPS Memory Stage Testbench
// =============================================================================
// Tests address decoding, byte selection, and sign/zero extension
// =============================================================================

`timescale 1ns/1ps
`include "nanomips_defs.vh"

module tb_stage_mem;

    // Inputs from EX/MEM
    reg  [15:0] alu_result;
    reg  [15:0] store_data;
    reg         mem_read;
    reg         mem_write;
    reg         mem_byte;
    reg         mem_unsigned;

    // From data memory
    reg  [15:0] dmem_rdata;

    // To data memory
    wire [14:0] dmem_addr;
    wire [15:0] dmem_wdata;
    wire        dmem_we;
    wire [1:0]  dmem_byte_en;
    wire        dmem_en;

    // Address region signals
    wire        region_dmem;
    wire        region_uart;
    wire        region_gpio;

    // Output to MEM/WB
    wire [15:0] mem_data;

    // Instantiate MEM stage
    stage_mem uut (
        .alu_result    (alu_result),
        .store_data    (store_data),
        .mem_read      (mem_read),
        .mem_write     (mem_write),
        .mem_byte      (mem_byte),
        .mem_unsigned  (mem_unsigned),
        .dmem_rdata    (dmem_rdata),
        .dmem_addr     (dmem_addr),
        .dmem_wdata    (dmem_wdata),
        .dmem_we       (dmem_we),
        .dmem_byte_en  (dmem_byte_en),
        .dmem_en       (dmem_en),
        .region_dmem   (region_dmem),
        .region_uart   (region_uart),
        .region_gpio   (region_gpio),
        .mem_data      (mem_data)
    );

    // Test counters
    integer tests_passed = 0;
    integer tests_failed = 0;

    // Task to check a value
    task check_value;
        input [15:0] actual;
        input [15:0] expected;
        input [127:0] name;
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
        input [127:0] name;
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

    // Task to check byte enables
    task check_byte_en;
        input [1:0] actual;
        input [1:0] expected;
        input [127:0] name;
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

    initial begin
        $display("=== Memory Stage Testbench ===");
        $display("");

        // Initialize signals
        alu_result = 16'h0000;
        store_data = 16'h0000;
        mem_read = 1'b0;
        mem_write = 1'b0;
        mem_byte = 1'b0;
        mem_unsigned = 1'b0;
        dmem_rdata = 16'h0000;

        // ---------------------------------------------------------------------
        // Address Decoding Tests
        // ---------------------------------------------------------------------
        $display("--- Address Decoding Tests ---");

        // DMEM region (0x1000 - 0x8FFF)
        alu_result = 16'h1000;  // Start of DMEM
        #1;
        check_bit(region_dmem, 1'b1, "DMEM region at 0x1000");
        check_bit(region_uart, 1'b0, "Not UART at 0x1000");
        check_bit(region_gpio, 1'b0, "Not GPIO at 0x1000");

        alu_result = 16'h8FFF;  // End of DMEM
        #1;
        check_bit(region_dmem, 1'b1, "DMEM region at 0x8FFF");

        alu_result = 16'h5000;  // Middle of DMEM
        #1;
        check_bit(region_dmem, 1'b1, "DMEM region at 0x5000");

        // UART region (0xF000 - 0xF00F)
        alu_result = 16'hF000;  // UART base
        #1;
        check_bit(region_dmem, 1'b0, "Not DMEM at 0xF000");
        check_bit(region_uart, 1'b1, "UART region at 0xF000");
        check_bit(region_gpio, 1'b0, "Not GPIO at 0xF000");

        alu_result = 16'hF00E;  // Near end of UART
        #1;
        check_bit(region_uart, 1'b1, "UART region at 0xF00E");

        // GPIO region (0xF010 - 0xF01F)
        alu_result = 16'hF010;  // GPIO base
        #1;
        check_bit(region_dmem, 1'b0, "Not DMEM at 0xF010");
        check_bit(region_uart, 1'b0, "Not UART at 0xF010");
        check_bit(region_gpio, 1'b1, "GPIO region at 0xF010");

        alu_result = 16'hF01E;  // Near end of GPIO
        #1;
        check_bit(region_gpio, 1'b1, "GPIO region at 0xF01E");

        // Outside valid regions
        alu_result = 16'h0500;  // Reserved area
        #1;
        check_bit(region_dmem, 1'b0, "Not DMEM at 0x0500");
        check_bit(region_uart, 1'b0, "Not UART at 0x0500");
        check_bit(region_gpio, 1'b0, "Not GPIO at 0x0500");

        // ---------------------------------------------------------------------
        // DMEM Address Calculation Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- DMEM Address Calculation Tests ---");

        alu_result = 16'h1000;  // Start of DMEM
        #1;
        check_value({1'b0, dmem_addr}, 16'h0000, "DMEM addr at 0x1000");

        alu_result = 16'h1100;
        #1;
        check_value({1'b0, dmem_addr}, 16'h0100, "DMEM addr at 0x1100");

        alu_result = 16'h8FFE;  // Near end of DMEM
        #1;
        check_value({1'b0, dmem_addr}, 16'h7FFE, "DMEM addr at 0x8FFE");

        // ---------------------------------------------------------------------
        // Word Load Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Word Load Tests ---");

        alu_result = 16'h1000;
        mem_read = 1'b1;
        mem_write = 1'b0;
        mem_byte = 1'b0;
        dmem_rdata = 16'hABCD;
        #1;
        check_value(mem_data, 16'hABCD, "LW: data = 0xABCD");
        check_bit(dmem_en, 1'b1, "LW: dmem_en = 1");
        check_bit(dmem_we, 1'b0, "LW: dmem_we = 0");

        dmem_rdata = 16'h1234;
        #1;
        check_value(mem_data, 16'h1234, "LW: data = 0x1234");

        // ---------------------------------------------------------------------
        // Byte Load Tests (Sign Extension - LB)
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Byte Load Tests (LB - Sign Extension) ---");

        mem_byte = 1'b1;
        mem_unsigned = 1'b0;  // Signed (LB)

        // Load low byte (addr[0] = 0), positive value
        alu_result = 16'h1000;  // Even address
        dmem_rdata = 16'hAB7F;  // Low byte = 0x7F (positive)
        #1;
        check_value(mem_data, 16'h007F, "LB: low byte 0x7F -> 0x007F (sign ext)");

        // Load low byte, negative value
        dmem_rdata = 16'hAB80;  // Low byte = 0x80 (negative)
        #1;
        check_value(mem_data, 16'hFF80, "LB: low byte 0x80 -> 0xFF80 (sign ext)");

        // Load high byte (addr[0] = 1), positive value
        alu_result = 16'h1001;  // Odd address
        dmem_rdata = 16'h7FAB;  // High byte = 0x7F (positive)
        #1;
        check_value(mem_data, 16'h007F, "LB: high byte 0x7F -> 0x007F (sign ext)");

        // Load high byte, negative value
        dmem_rdata = 16'h80AB;  // High byte = 0x80 (negative)
        #1;
        check_value(mem_data, 16'hFF80, "LB: high byte 0x80 -> 0xFF80 (sign ext)");

        // Edge case: 0xFF
        alu_result = 16'h1000;
        dmem_rdata = 16'h00FF;
        #1;
        check_value(mem_data, 16'hFFFF, "LB: byte 0xFF -> 0xFFFF (sign ext)");

        // ---------------------------------------------------------------------
        // Byte Load Tests (Zero Extension - LBU)
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Byte Load Tests (LBU - Zero Extension) ---");

        mem_unsigned = 1'b1;  // Unsigned (LBU)

        // Load low byte
        alu_result = 16'h1000;  // Even address
        dmem_rdata = 16'hABFF;  // Low byte = 0xFF
        #1;
        check_value(mem_data, 16'h00FF, "LBU: low byte 0xFF -> 0x00FF (zero ext)");

        // Load high byte
        alu_result = 16'h1001;  // Odd address
        dmem_rdata = 16'h80AB;  // High byte = 0x80
        #1;
        check_value(mem_data, 16'h0080, "LBU: high byte 0x80 -> 0x0080 (zero ext)");

        dmem_rdata = 16'hFFAB;
        #1;
        check_value(mem_data, 16'h00FF, "LBU: high byte 0xFF -> 0x00FF (zero ext)");

        mem_read = 1'b0;

        // ---------------------------------------------------------------------
        // Word Store Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Word Store Tests ---");

        alu_result = 16'h1000;
        mem_read = 1'b0;
        mem_write = 1'b1;
        mem_byte = 1'b0;
        store_data = 16'hDEAD;
        #1;
        check_value(dmem_wdata, 16'hDEAD, "SW: wdata = 0xDEAD");
        check_byte_en(dmem_byte_en, 2'b11, "SW: byte_en = 11 (both bytes)");
        check_bit(dmem_we, 1'b1, "SW: dmem_we = 1");
        check_bit(dmem_en, 1'b1, "SW: dmem_en = 1");

        // ---------------------------------------------------------------------
        // Byte Store Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Byte Store Tests ---");

        mem_byte = 1'b1;
        store_data = 16'hABCD;

        // Store to low byte (addr[0] = 0)
        alu_result = 16'h1000;  // Even address
        #1;
        check_value(dmem_wdata, 16'hCDCD, "SB low: wdata = 0xCDCD (byte replicated)");
        check_byte_en(dmem_byte_en, 2'b01, "SB low: byte_en = 01 (low byte only)");

        // Store to high byte (addr[0] = 1)
        alu_result = 16'h1001;  // Odd address
        #1;
        check_value(dmem_wdata, 16'hCDCD, "SB high: wdata = 0xCDCD (byte replicated)");
        check_byte_en(dmem_byte_en, 2'b10, "SB high: byte_en = 10 (high byte only)");

        // Different store data
        store_data = 16'h00FF;
        #1;
        check_value(dmem_wdata, 16'hFFFF, "SB high: wdata = 0xFFFF (byte replicated)");

        // ---------------------------------------------------------------------
        // Write Enable Region Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- Write Enable Region Tests ---");

        mem_write = 1'b1;
        mem_byte = 1'b0;

        // Write to DMEM region - should enable
        alu_result = 16'h1000;
        #1;
        check_bit(dmem_we, 1'b1, "Write to DMEM: dmem_we = 1");
        check_bit(dmem_en, 1'b1, "Write to DMEM: dmem_en = 1");

        // Write to UART region - should NOT enable DMEM
        alu_result = 16'hF000;
        #1;
        check_bit(dmem_we, 1'b0, "Write to UART: dmem_we = 0");
        check_bit(dmem_en, 1'b0, "Write to UART: dmem_en = 0");

        // Write to GPIO region - should NOT enable DMEM
        alu_result = 16'hF010;
        #1;
        check_bit(dmem_we, 1'b0, "Write to GPIO: dmem_we = 0");
        check_bit(dmem_en, 1'b0, "Write to GPIO: dmem_en = 0");

        mem_write = 1'b0;

        // ---------------------------------------------------------------------
        // No Operation Tests
        // ---------------------------------------------------------------------
        $display("");
        $display("--- No Operation Tests ---");

        alu_result = 16'h1000;
        mem_read = 1'b0;
        mem_write = 1'b0;
        #1;
        check_bit(dmem_en, 1'b0, "No access: dmem_en = 0");
        check_bit(dmem_we, 1'b0, "No access: dmem_we = 0");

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
