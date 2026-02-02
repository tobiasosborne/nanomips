// =============================================================================
// UART Controller
// =============================================================================
// Combines TX and RX with memory-mapped register interface
//
// Register Map:
//   0xF000 (UART_DATA):   Write = TX data, Read = RX data
//   0xF002 (UART_STATUS): Read-only status register
//                         bit 0: TX_READY (transmitter ready)
//                         bit 1: RX_VALID (received byte available)
//   0xF004 (UART_BAUD):   Baud rate divisor (R/W)
// =============================================================================

`include "nanomips_defs.vh"

module uart (
    input  wire        clk,
    input  wire        rst_n,

    // Memory bus interface
    input  wire [3:0]  addr,          // Address offset within UART region (0xF00x)
    input  wire [15:0] wdata,         // Write data
    output reg  [15:0] rdata,         // Read data
    input  wire        we,            // Write enable
    input  wire        re,            // Read enable
    input  wire        cs,            // Chip select (active high)

    // Serial I/O
    input  wire        uart_rx,       // Serial receive
    output wire        uart_tx        // Serial transmit
);

    // -------------------------------------------------------------------------
    // Internal Signals
    // -------------------------------------------------------------------------

    // TX interface
    wire [7:0]  tx_data;
    wire        tx_start;
    wire        tx_ready;

    // RX interface
    wire [7:0]  rx_data;
    wire        rx_valid;
    wire        rx_read;

    // Baud rate divisor register
    reg [15:0] baud_div;

    // -------------------------------------------------------------------------
    // TX/RX Instantiation
    // -------------------------------------------------------------------------

    uart_tx u_tx (
        .clk       (clk),
        .rst_n     (rst_n),
        .tx_data   (tx_data),
        .tx_start  (tx_start),
        .tx_ready  (tx_ready),
        .baud_div  (baud_div),
        .tx        (uart_tx)
    );

    uart_rx u_rx (
        .clk       (clk),
        .rst_n     (rst_n),
        .rx_data   (rx_data),
        .rx_valid  (rx_valid),
        .rx_read   (rx_read),
        .baud_div  (baud_div),
        .rx        (uart_rx)
    );

    // -------------------------------------------------------------------------
    // Register Decoding
    // -------------------------------------------------------------------------

    // Address decode (lower 4 bits, word aligned)
    wire sel_data   = (addr[3:1] == 3'b000);  // 0xF000-0xF001
    wire sel_status = (addr[3:1] == 3'b001);  // 0xF002-0xF003
    wire sel_baud   = (addr[3:1] == 3'b010);  // 0xF004-0xF005

    // TX start: write to DATA register
    assign tx_data  = wdata[7:0];
    assign tx_start = cs && we && sel_data && tx_ready;

    // RX read: read from DATA register clears valid
    assign rx_read  = cs && re && sel_data;

    // -------------------------------------------------------------------------
    // Baud Rate Register
    // -------------------------------------------------------------------------

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_div <= `UART_BAUD_115200;  // Default 115200 baud
        end else if (cs && we && sel_baud) begin
            baud_div <= wdata;
        end
    end

    // -------------------------------------------------------------------------
    // Read Mux
    // -------------------------------------------------------------------------

    always @(*) begin
        rdata = 16'd0;
        if (cs && re) begin
            case (1'b1)
                sel_data:   rdata = {8'd0, rx_data};
                sel_status: rdata = {14'd0, rx_valid, tx_ready};
                sel_baud:   rdata = baud_div;
                default:    rdata = 16'd0;
            endcase
        end
    end

endmodule
