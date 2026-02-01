// =============================================================================
// Nano MIPS Data Memory
// =============================================================================
// 32 KB data memory using iCE40UP5K SPRAM (Single-Port RAM)
// - Uses SB_SPRAM256KA primitive for synthesis
// - Uses register array for simulation
// - 1-cycle read/write latency
// - Supports word and byte operations via mask
// =============================================================================

`include "nanomips_defs.vh"

module dmem (
    input  wire        clk,
    input  wire        en,          // Enable (for power gating)
    input  wire [14:0] addr,        // Byte address (15 bits for 32KB)
    input  wire [15:0] wdata,       // Write data
    output wire [15:0] rdata,       // Read data (1-cycle latency)
    input  wire        we,          // Write enable
    input  wire [1:0]  byte_en      // Byte enables: [1]=high byte, [0]=low byte
);

    // Word address (14 bits for 16K words)
    wire [13:0] word_addr = addr[14:1];

    // Generate MASKWREN from byte enables
    // MASKWREN[3:0] controls nibbles: [15:12], [11:8], [7:4], [3:0]
    // byte_en[1] = high byte (bits 15:8)  -> MASKWREN[3:2]
    // byte_en[0] = low byte (bits 7:0)    -> MASKWREN[1:0]
    wire [3:0] mask = {byte_en[1], byte_en[1], byte_en[0], byte_en[0]};

`ifdef SYNTHESIS
    // =========================================================================
    // SYNTHESIS: Use iCE40 SPRAM primitive
    // =========================================================================
    // SB_SPRAM256KA is 16K x 16-bit = 256Kbit = 32KB

    SB_SPRAM256KA spram_inst (
        .ADDRESS(word_addr),
        .DATAIN(wdata),
        .DATAOUT(rdata),
        .MASKWREN(mask),
        .WREN(we),
        .CHIPSELECT(en),
        .CLOCK(clk),
        .STANDBY(1'b0),
        .SLEEP(1'b0),
        .POWEROFF(1'b1)   // Active low - 1 = powered on
    );

`else
    // =========================================================================
    // SIMULATION: Use register array
    // =========================================================================

    // Memory array: 16K words x 16 bits = 32KB
    reg [15:0] mem [0:16383];

    // Output register
    reg [15:0] rdata_reg;
    assign rdata = rdata_reg;

    // Synchronous read and write
    always @(posedge clk) begin
        if (en) begin
            // Read (always happens, 1-cycle latency)
            rdata_reg <= mem[word_addr];

            // Write with byte masking
            if (we) begin
                if (byte_en[0]) begin
                    // Write low byte (bits 7:0)
                    mem[word_addr][7:0] <= wdata[7:0];
                end
                if (byte_en[1]) begin
                    // Write high byte (bits 15:8)
                    mem[word_addr][15:8] <= wdata[15:8];
                end
            end
        end
    end

    // Initialize memory to zero for simulation (undefined on real hardware)
    integer i;
    initial begin
        for (i = 0; i < 16384; i = i + 1)
            mem[i] = 16'h0000;
    end

`endif

endmodule
