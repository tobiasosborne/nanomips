// =============================================================================
// MEM Stage Hardware Test
// =============================================================================
// Tests memory operations: SW/LW, SB/LB/LBU
// - Green: word operations pass
// - Blue: byte operations pass
// - Cyan (G+B): all tests pass
// - Red: test failed
// =============================================================================

`include "nanomips_defs.vh"

module mem_test (
    output wire led_r,
    output wire led_g,
    output wire led_b
);

    // Internal oscillator (12 MHz)
    wire clk;
    SB_HFOSC #(
        .CLKHF_DIV("0b10")  // 12 MHz
    ) hfosc (
        .CLKHFPU(1'b1),
        .CLKHFEN(1'b1),
        .CLKHF(clk)
    );

    // Reset generator
    reg [3:0] reset_cnt = 0;
    wire rst_n = (reset_cnt == 4'hF);
    always @(posedge clk) begin
        if (!rst_n) reset_cnt <= reset_cnt + 1;
    end

    // Slow counter for visible stepping
    reg [23:0] div = 0;
    always @(posedge clk) div <= div + 1;

    // Test state machine
    reg [3:0] state = 0;
    wire tick = (div[19:0] == 0);  // ~11 Hz tick

    // Memory interface signals
    reg  [15:0] addr;
    reg  [15:0] wdata;
    reg         we;
    reg  [1:0]  byte_en;
    wire [15:0] rdata;

    // Data memory instance
    dmem u_dmem (
        .clk     (clk),
        .en      (1'b1),
        .addr    (addr[14:0]),
        .wdata   (wdata),
        .rdata   (rdata),
        .we      (we),
        .byte_en (byte_en)
    );

    // MEM stage for byte handling
    wire [15:0] mem_data;
    reg         mem_byte;
    reg         mem_unsigned;

    stage_mem u_stage_mem (
        .alu_result   (addr),
        .store_data   (wdata),
        .mem_read     (1'b1),
        .mem_write    (we),
        .mem_byte     (mem_byte),
        .mem_unsigned (mem_unsigned),
        .dmem_rdata   (rdata),
        .dmem_addr    (),  // Using direct addr
        .dmem_wdata   (),
        .dmem_we      (),
        .dmem_byte_en (),
        .dmem_en      (),
        .region_dmem  (),
        .region_uart  (),
        .region_gpio  (),
        .mem_data     (mem_data)
    );

    // Test results
    reg word_pass = 0;
    reg byte_pass = 0;
    reg [15:0] captured = 0;

    // State machine
    always @(posedge clk) begin
        if (!rst_n) begin
            state <= 0;
            we <= 0;
            addr <= 16'h0000;
            wdata <= 16'h0000;
            byte_en <= 2'b11;
            mem_byte <= 0;
            mem_unsigned <= 0;
            word_pass <= 0;
            byte_pass <= 0;
        end else if (tick) begin
            case (state)
                // --- Word tests ---
                4'd0: begin  // Write 0xDEAD to addr 0
                    addr <= 16'h0000;
                    wdata <= 16'hDEAD;
                    byte_en <= 2'b11;
                    we <= 1;
                    mem_byte <= 0;
                    state <= 1;
                end
                4'd1: begin  // Write 0xBEEF to addr 2
                    we <= 0;
                    addr <= 16'h0002;
                    wdata <= 16'hBEEF;
                    we <= 1;
                    state <= 2;
                end
                4'd2: begin  // Read back addr 0
                    we <= 0;
                    addr <= 16'h0000;
                    state <= 3;
                end
                4'd3: begin  // Check word read
                    captured <= mem_data;
                    word_pass <= (mem_data == 16'hDEAD);
                    state <= 4;
                end

                // --- Byte tests ---
                4'd4: begin  // Write byte 0x42 to low byte of addr 4
                    addr <= 16'h0004;
                    wdata <= 16'h0042;
                    byte_en <= 2'b01;  // Low byte only
                    we <= 1;
                    state <= 5;
                end
                4'd5: begin  // Write byte 0x99 to high byte of addr 4
                    we <= 0;
                    addr <= 16'h0004;
                    wdata <= 16'h9900;
                    byte_en <= 2'b10;  // High byte only
                    we <= 1;
                    state <= 6;
                end
                4'd6: begin  // Read word to verify both bytes
                    we <= 0;
                    byte_en <= 2'b11;
                    addr <= 16'h0004;
                    state <= 7;
                end
                4'd7: begin  // Check byte writes combined
                    captured <= mem_data;
                    byte_pass <= (mem_data == 16'h9942);
                    state <= 8;
                end

                // --- Sign extension test ---
                4'd8: begin  // Write 0x80FF (negative bytes)
                    addr <= 16'h0006;
                    wdata <= 16'h80FF;
                    byte_en <= 2'b11;
                    we <= 1;
                    state <= 9;
                end
                4'd9: begin  // Read low byte signed (LB)
                    we <= 0;
                    addr <= 16'h0006;
                    mem_byte <= 1;
                    mem_unsigned <= 0;
                    state <= 10;
                end
                4'd10: begin  // Check sign extension (0xFF -> 0xFFFF)
                    if (mem_data != 16'hFFFF) byte_pass <= 0;
                    state <= 11;
                end
                4'd11: begin  // Read low byte unsigned (LBU)
                    mem_unsigned <= 1;
                    state <= 12;
                end
                4'd12: begin  // Check zero extension (0xFF -> 0x00FF)
                    if (mem_data != 16'h00FF) byte_pass <= 0;
                    mem_byte <= 0;
                    state <= 13;
                end

                // Done - hold state
                default: state <= 13;
            endcase
        end
    end

    // LED output
    wire blink = div[21];
    wire all_pass = word_pass & byte_pass;
    wire any_fail = (state >= 13) & !all_pass;

    wire show_r = any_fail & blink;
    wire show_g = word_pass & blink;
    wire show_b = byte_pass & blink;

    // RGB LED driver
    SB_RGBA_DRV #(
        .CURRENT_MODE("0b1"),
        .RGB0_CURRENT("0b000001"),
        .RGB1_CURRENT("0b000001"),
        .RGB2_CURRENT("0b000001")
    ) rgb_driver (
        .CURREN(1'b1),
        .RGBLEDEN(1'b1),
        .RGB0PWM(show_b),
        .RGB1PWM(show_g),
        .RGB2PWM(show_r),
        .RGB0(led_b),
        .RGB1(led_g),
        .RGB2(led_r)
    );

endmodule
