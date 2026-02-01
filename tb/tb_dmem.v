// =============================================================================
// Data Memory Testbench
// =============================================================================

`timescale 1ns/1ps

module tb_dmem;

    // Clock and control
    reg clk = 0;
    reg en = 1;

    // Memory interface
    reg  [14:0] addr;
    reg  [15:0] wdata;
    wire [15:0] rdata;
    reg         we;
    reg  [1:0]  byte_en;

    // Test tracking
    integer errors = 0;
    integer tests = 0;

    // DUT
    dmem dut (
        .clk(clk),
        .en(en),
        .addr(addr),
        .wdata(wdata),
        .rdata(rdata),
        .we(we),
        .byte_en(byte_en)
    );

    // Clock generation (10ns period)
    always #5 clk = ~clk;

    // Check helper
    task check;
        input [15:0] expected;
        input [255:0] test_name;
    begin
        tests = tests + 1;
        if (rdata !== expected) begin
            $display("FAIL: %s", test_name);
            $display("  addr=%04x, got=%04x, expected=%04x", addr, rdata, expected);
            errors = errors + 1;
        end else begin
            $display("PASS: %s (addr=%04x, data=%04x)", test_name, addr, expected);
        end
    end
    endtask

    // Write word helper
    task write_word;
        input [14:0] write_addr;
        input [15:0] write_data;
    begin
        @(negedge clk);
        addr = write_addr;
        wdata = write_data;
        we = 1;
        byte_en = 2'b11;  // Both bytes
        @(posedge clk);
        #1;
        we = 0;
    end
    endtask

    // Write byte helper
    task write_byte;
        input [14:0] write_addr;
        input [7:0]  write_data;
    begin
        @(negedge clk);
        addr = write_addr;
        we = 1;
        // Select byte based on address bit 0
        if (write_addr[0] == 0) begin
            // Low byte
            wdata = {8'h00, write_data};
            byte_en = 2'b01;
        end else begin
            // High byte
            wdata = {write_data, 8'h00};
            byte_en = 2'b10;
        end
        @(posedge clk);
        #1;
        we = 0;
    end
    endtask

    // Read word helper (wait for 1-cycle latency)
    task read_word;
        input [14:0] read_addr;
    begin
        @(negedge clk);
        addr = read_addr;
        we = 0;
        byte_en = 2'b00;
        @(posedge clk);  // Start read
        @(posedge clk);  // Data available
        #1;
    end
    endtask

    initial begin
        $dumpfile("build/tb_dmem.vcd");
        $dumpvars(0, tb_dmem);

        $display("=== Data Memory Testbench ===");
        $display("");

        // Initialize
        addr = 0;
        wdata = 0;
        we = 0;
        byte_en = 2'b00;
        en = 1;

        // Wait for reset settling
        #20;

        // -------------------------------------------------------
        // Test 1: Basic word write and read
        // -------------------------------------------------------
        $display("--- Test: Word Write/Read ---");

        write_word(15'h0000, 16'h1234);
        read_word(15'h0000);
        check(16'h1234, "Write/read word at 0x0000");

        write_word(15'h0100, 16'hABCD);
        read_word(15'h0100);
        check(16'hABCD, "Write/read word at 0x0100");

        write_word(15'h7FFE, 16'hDEAD);  // Last word address
        read_word(15'h7FFE);
        check(16'hDEAD, "Write/read word at last address");

        // -------------------------------------------------------
        // Test 2: Address alignment (word-addressed internally)
        // -------------------------------------------------------
        $display("--- Test: Word Alignment ---");

        write_word(15'h0010, 16'h5678);
        // Reading at 0x0010 and 0x0011 should give same word
        read_word(15'h0010);
        check(16'h5678, "Read word at even addr");
        read_word(15'h0011);
        check(16'h5678, "Read word at odd addr (same word)");

        // -------------------------------------------------------
        // Test 3: Byte write - low byte
        // -------------------------------------------------------
        $display("--- Test: Byte Write (Low) ---");

        // First write a known pattern
        write_word(15'h0020, 16'hFFFF);
        // Now write only low byte
        write_byte(15'h0020, 8'h42);
        read_word(15'h0020);
        check(16'hFF42, "Byte write low byte preserves high byte");

        // -------------------------------------------------------
        // Test 4: Byte write - high byte
        // -------------------------------------------------------
        $display("--- Test: Byte Write (High) ---");

        // First write a known pattern
        write_word(15'h0030, 16'hFFFF);
        // Now write only high byte (address 0x0031 = high byte of word at 0x0030)
        write_byte(15'h0031, 8'h99);
        read_word(15'h0030);
        check(16'h99FF, "Byte write high byte preserves low byte");

        // -------------------------------------------------------
        // Test 5: Sequential byte writes
        // -------------------------------------------------------
        $display("--- Test: Sequential Byte Writes ---");

        write_word(15'h0040, 16'h0000);
        write_byte(15'h0040, 8'hAA);  // Low byte
        write_byte(15'h0041, 8'hBB);  // High byte
        read_word(15'h0040);
        check(16'hBBAA, "Sequential byte writes build word");

        // -------------------------------------------------------
        // Test 6: Multiple words
        // -------------------------------------------------------
        $display("--- Test: Multiple Words ---");

        write_word(15'h0050, 16'h1111);
        write_word(15'h0052, 16'h2222);
        write_word(15'h0054, 16'h3333);

        read_word(15'h0050);
        check(16'h1111, "Multi-word test word 0");
        read_word(15'h0052);
        check(16'h2222, "Multi-word test word 1");
        read_word(15'h0054);
        check(16'h3333, "Multi-word test word 2");

        // -------------------------------------------------------
        // Test 7: Enable signal
        // -------------------------------------------------------
        $display("--- Test: Enable Signal ---");

        write_word(15'h0060, 16'hCAFE);
        read_word(15'h0060);
        check(16'hCAFE, "Pre-enable test");

        // Disable and try to read different address
        en = 0;
        @(negedge clk);
        addr = 15'h0000;  // Different address
        @(posedge clk);
        @(posedge clk);
        #1;
        // Data should hold last value
        tests = tests + 1;
        if (rdata !== 16'hCAFE) begin
            $display("FAIL: Enable=0 should hold data");
            $display("  got=%04x, expected=CAFE", rdata);
            errors = errors + 1;
        end else begin
            $display("PASS: Enable=0 holds data");
        end

        // Re-enable
        en = 1;

        // -------------------------------------------------------
        // Test 8: Overwrite
        // -------------------------------------------------------
        $display("--- Test: Overwrite ---");

        write_word(15'h0070, 16'h1111);
        write_word(15'h0070, 16'h2222);
        read_word(15'h0070);
        check(16'h2222, "Overwrite replaces data");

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
