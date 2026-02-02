// =============================================================================
// Nano MIPS Memory Bus
// =============================================================================
// Address decoder and data multiplexer for memory-mapped I/O
// - Routes accesses to DMEM, UART, and GPIO based on address
// - Handles read data muxing from multiple devices
// - Handles write routing to appropriate device
// - Returns 0 for reads from unmapped addresses, ignores writes
// =============================================================================

`include "nanomips_defs.vh"

module membus (
    // CPU interface
    input  wire [15:0] addr,           // Full 16-bit address
    input  wire [15:0] write_data,     // Data to write
    input  wire        write_en,       // Write enable
    input  wire [1:0]  byte_en,        // Byte enables: [1]=high, [0]=low
    input  wire        mem_read,       // Memory read enable

    // Read data output (muxed from devices)
    output wire [15:0] read_data,

    // Device select signals (directly usable as chip selects)
    output wire        dmem_sel,       // DMEM region selected
    output wire        uart_sel,       // UART region selected
    output wire        gpio_sel,       // GPIO region selected

    // DMEM interface
    output wire [14:0] dmem_addr,      // DMEM byte address (15 bits for 32KB)
    output wire [15:0] dmem_wdata,     // Write data to DMEM
    output wire        dmem_we,        // DMEM write enable
    output wire [1:0]  dmem_byte_en,   // Byte enables to DMEM
    output wire        dmem_en,        // DMEM chip enable
    input  wire [15:0] dmem_rdata,     // Read data from DMEM

    // UART interface
    output wire [3:0]  uart_addr,      // UART register address (4 bits for 16 bytes)
    output wire [15:0] uart_wdata,     // Write data to UART
    output wire        uart_we,        // UART write enable
    output wire        uart_re,        // UART read enable
    input  wire [15:0] uart_rdata,     // Read data from UART

    // GPIO interface
    output wire [3:0]  gpio_addr,      // GPIO register address (4 bits for 16 bytes)
    output wire [15:0] gpio_wdata,     // Write data to GPIO
    output wire        gpio_we,        // GPIO write enable
    output wire        gpio_re,        // GPIO read enable
    input  wire [15:0] gpio_rdata      // Read data from GPIO
);

    // -------------------------------------------------------------------------
    // Address Decoder
    // -------------------------------------------------------------------------
    // Memory map:
    //   0x0000-0x07FF  Instruction memory (not on data bus)
    //   0x1000-0x8FFF  Data memory (32KB)
    //   0xF000-0xF00F  UART registers
    //   0xF010-0xF01F  GPIO registers
    //   0xF020-0xFFFF  Reserved (I/O expansion)

    // DMEM region: 0x1000 - 0x8FFF (32KB)
    // addr >= 0x1000 && addr < 0x9000
    assign dmem_sel = (addr >= `DMEM_BASE) && (addr <= `DMEM_END);

    // UART region: 0xF000 - 0xF00F
    // addr >= 0xF000 && addr < 0xF010
    assign uart_sel = (addr >= `UART_BASE) && (addr < `GPIO_BASE);

    // GPIO region: 0xF010 - 0xF01F
    // addr >= 0xF010 && addr < 0xF020
    assign gpio_sel = (addr >= `GPIO_BASE) && (addr <= 16'hF01F);

    // -------------------------------------------------------------------------
    // DMEM Interface
    // -------------------------------------------------------------------------
    // Convert full address to DMEM-relative address (subtract 0x1000)
    wire [15:0] dmem_offset = addr - `DMEM_BASE;
    assign dmem_addr = dmem_offset[14:0];  // 15-bit address for 32KB

    // DMEM write data and byte enables pass through
    assign dmem_wdata = write_data;
    assign dmem_byte_en = byte_en;

    // DMEM write enable: only write to DMEM region
    assign dmem_we = write_en && dmem_sel;

    // DMEM chip enable: active during any DMEM access
    assign dmem_en = (mem_read || write_en) && dmem_sel;

    // -------------------------------------------------------------------------
    // UART Interface
    // -------------------------------------------------------------------------
    // UART uses only the low 4 bits of address (16 bytes of registers)
    assign uart_addr = addr[3:0];

    // UART write data passes through
    assign uart_wdata = write_data;

    // UART write enable
    assign uart_we = write_en && uart_sel;

    // UART read enable
    assign uart_re = mem_read && uart_sel;

    // -------------------------------------------------------------------------
    // GPIO Interface
    // -------------------------------------------------------------------------
    // GPIO uses only the low 4 bits of address (16 bytes of registers)
    assign gpio_addr = addr[3:0];

    // GPIO write data passes through
    assign gpio_wdata = write_data;

    // GPIO write enable
    assign gpio_we = write_en && gpio_sel;

    // GPIO read enable
    assign gpio_re = mem_read && gpio_sel;

    // -------------------------------------------------------------------------
    // Read Data Multiplexer
    // -------------------------------------------------------------------------
    // Select read data based on address region
    // For unmapped addresses, return 0

    reg [15:0] read_data_mux;

    always @(*) begin
        if (dmem_sel)
            read_data_mux = dmem_rdata;
        else if (uart_sel)
            read_data_mux = uart_rdata;
        else if (gpio_sel)
            read_data_mux = gpio_rdata;
        else
            read_data_mux = 16'h0000;  // Unmapped addresses return 0
    end

    assign read_data = read_data_mux;

endmodule
