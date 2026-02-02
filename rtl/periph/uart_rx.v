// =============================================================================
// UART Receiver
// =============================================================================
// Asynchronous serial receiver (8N1 format)
// - Detects start bit falling edge
// - Samples data at mid-bit for noise immunity
// - 8 data bits (LSB first), stop bit verification
// - RX_VALID indicates byte available
// =============================================================================

`include "nanomips_defs.vh"

module uart_rx (
    input  wire        clk,
    input  wire        rst_n,

    // Control interface
    output reg  [7:0]  rx_data,       // Received data
    output reg         rx_valid,      // Data valid (byte available)
    input  wire        rx_read,       // Clear valid on read (pulse)

    // Baud rate control
    input  wire [15:0] baud_div,      // Baud rate divisor

    // Serial input
    input  wire        rx             // Serial data in
);

    // State encoding
    localparam [2:0] IDLE    = 3'b000;
    localparam [2:0] START   = 3'b001;
    localparam [2:0] DATA    = 3'b010;
    localparam [2:0] STOP    = 3'b011;
    localparam [2:0] VALID   = 3'b100;

    reg [2:0]  state;
    reg [15:0] baud_cnt;              // Baud rate counter
    reg [2:0]  bit_cnt;               // Bit counter (0-7)
    reg [7:0]  shift_reg;             // RX shift register

    // Input synchronizer (2-stage for metastability)
    reg rx_sync1, rx_sync2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end else begin
            rx_sync1 <= rx;
            rx_sync2 <= rx_sync1;
        end
    end

    wire rx_in = rx_sync2;

    // Half baud for mid-bit sampling
    wire [15:0] half_baud = {1'b0, baud_div[15:1]};  // baud_div / 2

    // Baud tick
    wire baud_tick = (baud_cnt == 16'd0);

    // State machine
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            baud_cnt  <= 16'd0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            rx_data   <= 8'd0;
            rx_valid  <= 1'b0;
        end else begin
            // Clear valid on read
            if (rx_read && rx_valid) begin
                rx_valid <= 1'b0;
            end

            case (state)
                IDLE: begin
                    if (!rx_in) begin
                        // Falling edge detected - potential start bit
                        // Wait half bit time to sample at mid-bit
                        baud_cnt <= half_baud;
                        state    <= START;
                    end
                end

                START: begin
                    if (baud_tick) begin
                        if (!rx_in) begin
                            // Confirmed start bit at mid-bit
                            baud_cnt <= baud_div;
                            bit_cnt  <= 3'd0;
                            state    <= DATA;
                        end else begin
                            // False start (noise) - return to idle
                            state <= IDLE;
                        end
                    end else begin
                        baud_cnt <= baud_cnt - 16'd1;
                    end
                end

                DATA: begin
                    if (baud_tick) begin
                        // Sample at mid-bit, shift in (LSB first)
                        shift_reg <= {rx_in, shift_reg[7:1]};
                        baud_cnt  <= baud_div;
                        if (bit_cnt == 3'd7) begin
                            state <= STOP;
                        end else begin
                            bit_cnt <= bit_cnt + 3'd1;
                        end
                    end else begin
                        baud_cnt <= baud_cnt - 16'd1;
                    end
                end

                STOP: begin
                    if (baud_tick) begin
                        if (rx_in) begin
                            // Valid stop bit - latch data
                            rx_data  <= shift_reg;
                            rx_valid <= 1'b1;
                        end
                        // Invalid stop bit: discard frame (rx_valid stays low/unchanged)
                        state <= IDLE;
                    end else begin
                        baud_cnt <= baud_cnt - 16'd1;
                    end
                end

                default: begin
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule
