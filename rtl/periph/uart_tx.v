// =============================================================================
// UART Transmitter
// =============================================================================
// Asynchronous serial transmitter (8N1 format)
// - Start bit (low), 8 data bits (LSB first), stop bit (high)
// - Configurable baud rate via divisor
// - Default: 12 MHz / 104 = 115200 baud
// =============================================================================

`include "nanomips_defs.vh"

module uart_tx (
    input  wire        clk,
    input  wire        rst_n,

    // Control interface
    input  wire [7:0]  tx_data,       // Data to transmit
    input  wire        tx_start,      // Start transmission (pulse)
    output wire        tx_ready,      // Ready for new byte

    // Baud rate control
    input  wire [15:0] baud_div,      // Baud rate divisor

    // Serial output
    output reg         tx             // Serial data out
);

    // State encoding
    localparam [1:0] IDLE  = 2'b00;
    localparam [1:0] START = 2'b01;
    localparam [1:0] DATA  = 2'b10;
    localparam [1:0] STOP  = 2'b11;

    reg [1:0]  state;
    reg [15:0] baud_cnt;              // Baud rate counter
    reg [2:0]  bit_cnt;               // Bit counter (0-7)
    reg [7:0]  shift_reg;             // TX shift register

    // Ready when idle
    assign tx_ready = (state == IDLE);

    // Baud tick - counts down, tick when zero
    wire baud_tick = (baud_cnt == 16'd0);

    // State machine
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= IDLE;
            baud_cnt  <= 16'd0;
            bit_cnt   <= 3'd0;
            shift_reg <= 8'd0;
            tx        <= 1'b1;        // Idle high
        end else begin
            case (state)
                IDLE: begin
                    tx <= 1'b1;       // Keep line high
                    if (tx_start) begin
                        shift_reg <= tx_data;
                        baud_cnt  <= baud_div;
                        state     <= START;
                    end
                end

                START: begin
                    tx <= 1'b0;       // Start bit (low)
                    if (baud_tick) begin
                        baud_cnt <= baud_div;
                        bit_cnt  <= 3'd0;
                        state    <= DATA;
                    end else begin
                        baud_cnt <= baud_cnt - 16'd1;
                    end
                end

                DATA: begin
                    tx <= shift_reg[0];  // LSB first
                    if (baud_tick) begin
                        baud_cnt  <= baud_div;
                        shift_reg <= {1'b0, shift_reg[7:1]};  // Shift right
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
                    tx <= 1'b1;       // Stop bit (high)
                    if (baud_tick) begin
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
