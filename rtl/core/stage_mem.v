// =============================================================================
// Nano MIPS Memory Stage
// =============================================================================
// Handles data memory interface, byte selection, and sign extension
// - Word/byte load and store operations
// - Address decoding for DMEM, UART, and GPIO regions
// - Sign/zero extension for byte loads
// =============================================================================

`include "nanomips_defs.vh"

module stage_mem (
    // From EX/MEM pipeline register
    input  wire [15:0] alu_result,       // Effective address for loads/stores
    input  wire [15:0] store_data,       // Data to store (SW/SB)
    input  wire        mem_read,         // Memory read enable
    input  wire        mem_write,        // Memory write enable
    input  wire        mem_byte,         // Byte access (vs word)
    input  wire        mem_unsigned,     // Zero-extend byte (LBU)

    // From data memory (1-cycle latency)
    input  wire [15:0] dmem_rdata,       // Read data from DMEM

    // To data memory
    output wire [14:0] dmem_addr,        // DMEM byte address (32KB = 15 bits)
    output wire [15:0] dmem_wdata,       // Write data to DMEM
    output wire        dmem_we,          // DMEM write enable
    output wire [1:0]  dmem_byte_en,     // Byte enables: [1]=high, [0]=low
    output wire        dmem_en,          // DMEM chip enable

    // Address region signals (active high)
    output wire        region_dmem,      // Address in DMEM region
    output wire        region_uart,      // Address in UART region
    output wire        region_gpio,      // Address in GPIO region

    // Outputs to MEM/WB pipeline register
    output wire [15:0] mem_data          // Loaded data (after byte handling)
);

    // -------------------------------------------------------------------------
    // Address Decoder
    // -------------------------------------------------------------------------
    // Memory map:
    //   0x0000-0x07FF  Instruction memory (not accessed here)
    //   0x1000-0x8FFF  Data memory (32KB)
    //   0xF000-0xF00F  UART registers
    //   0xF010-0xF01F  GPIO registers

    // DMEM region: 0x1000 - 0x8FFF
    assign region_dmem = (alu_result >= `DMEM_BASE) && (alu_result <= `DMEM_END);

    // UART region: 0xF000 - 0xF00F
    assign region_uart = (alu_result >= `UART_BASE) && (alu_result < `GPIO_BASE);

    // GPIO region: 0xF010 - 0xF01F
    assign region_gpio = (alu_result >= `GPIO_BASE) && (alu_result <= 16'hF01F);

    // -------------------------------------------------------------------------
    // DMEM Address Calculation
    // -------------------------------------------------------------------------
    // Convert full address to DMEM-relative address (subtract 0x1000)
    wire [15:0] dmem_offset = alu_result - `DMEM_BASE;
    assign dmem_addr = dmem_offset[14:0];  // 15-bit address for 32KB

    // -------------------------------------------------------------------------
    // Byte Selection
    // -------------------------------------------------------------------------
    // Little-endian: address[0] selects byte within word
    //   addr[0] = 0: low byte (bits 7:0)
    //   addr[0] = 1: high byte (bits 15:8)
    wire byte_sel = alu_result[0];  // 0=low byte, 1=high byte

    // -------------------------------------------------------------------------
    // Write Data and Byte Enables
    // -------------------------------------------------------------------------
    // For word write: both bytes enabled, data as-is
    // For byte write: only one byte enabled, data replicated

    // Byte enables for write
    reg [1:0] byte_en_reg;
    always @(*) begin
        if (mem_byte) begin
            // Byte access: enable only the addressed byte
            byte_en_reg = byte_sel ? 2'b10 : 2'b01;
        end else begin
            // Word access: enable both bytes
            byte_en_reg = 2'b11;
        end
    end
    assign dmem_byte_en = byte_en_reg;

    // Write data: for byte stores, replicate low byte to both positions
    // The byte_en will mask off the unwanted byte
    assign dmem_wdata = mem_byte ? {store_data[7:0], store_data[7:0]} : store_data;

    // Write enable: only write to DMEM region
    assign dmem_we = mem_write && region_dmem;

    // Chip enable: active during any DMEM access
    assign dmem_en = (mem_read || mem_write) && region_dmem;

    // -------------------------------------------------------------------------
    // Read Data Processing
    // -------------------------------------------------------------------------
    // For word load: use full 16-bit data
    // For byte load: extract addressed byte, sign/zero extend

    // Extract the addressed byte
    wire [7:0] byte_data = byte_sel ? dmem_rdata[15:8] : dmem_rdata[7:0];

    // Sign or zero extend the byte
    wire [15:0] byte_extended = mem_unsigned ?
                                {8'h00, byte_data} :           // Zero-extend (LBU)
                                {{8{byte_data[7]}}, byte_data}; // Sign-extend (LB)

    // Select word or extended byte
    assign mem_data = mem_byte ? byte_extended : dmem_rdata;

endmodule
