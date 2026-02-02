// =============================================================================
// Nano MIPS GPIO Controller
// =============================================================================
// 16-bit GPIO peripheral with direction control and memory-mapped interface
//
// Registers:
//   GPIO_OUT (0xF010): 16-bit output data register (R/W)
//   GPIO_IN  (0xF012): 16-bit input data register (R only, directly sampled)
//   GPIO_DIR (0xF014): 16-bit direction register (R/W, 1=output, 0=input)
//
// For each bit:
//   - When dir=1: pin is output, driven by gpio_out value
//   - When dir=0: pin is input, gpio_in samples external value
// =============================================================================

`include "nanomips_defs.vh"

module gpio (
    input  wire        clk,
    input  wire        rst_n,

    // Memory-mapped interface
    input  wire        sel,          // Chip select (from address decode)
    input  wire [2:0]  addr,         // Register address (lower 3 bits of address)
    input  wire        we,           // Write enable
    input  wire [15:0] wdata,        // Write data
    output reg  [15:0] rdata,        // Read data

    // External GPIO pins
    input  wire [15:0] gpio_in,      // External input values
    output wire [15:0] gpio_out,     // Output values (directly driven)
    output wire [15:0] gpio_dir      // Direction control (1=output, 0=input)
);

    // -------------------------------------------------------------------------
    // Registers
    // -------------------------------------------------------------------------
    reg [15:0] out_reg;   // GPIO_OUT: output data
    reg [15:0] dir_reg;   // GPIO_DIR: direction (1=output, 0=input)

    // Address decode (word-aligned, using addr[2:1])
    // 0xF010 (GPIO_OUT) -> addr[2:1] = 2'b00
    // 0xF012 (GPIO_IN)  -> addr[2:1] = 2'b01
    // 0xF014 (GPIO_DIR) -> addr[2:1] = 2'b10
    localparam ADDR_OUT = 2'b00;
    localparam ADDR_IN  = 2'b01;
    localparam ADDR_DIR = 2'b10;

    // -------------------------------------------------------------------------
    // Register Write Logic
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_reg <= 16'h0000;
            dir_reg <= 16'h0000;  // All pins input by default
        end else if (sel && we) begin
            case (addr[2:1])
                ADDR_OUT: out_reg <= wdata;
                ADDR_DIR: dir_reg <= wdata;
                // ADDR_IN is read-only, writes ignored
                default: ; // No action for reserved addresses
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // Register Read Logic
    // -------------------------------------------------------------------------
    always @(*) begin
        if (sel) begin
            case (addr[2:1])
                ADDR_OUT: rdata = out_reg;
                ADDR_IN:  rdata = gpio_in;    // Directly sample input pins
                ADDR_DIR: rdata = dir_reg;
                default:  rdata = 16'h0000;   // Reserved addresses read as zero
            endcase
        end else begin
            rdata = 16'h0000;
        end
    end

    // -------------------------------------------------------------------------
    // Output Assignments
    // -------------------------------------------------------------------------
    // Output values driven directly from output register
    assign gpio_out = out_reg;

    // Direction signals for external tristate control
    assign gpio_dir = dir_reg;

endmodule
