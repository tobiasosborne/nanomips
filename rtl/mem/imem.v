// =============================================================================
// Nano MIPS Instruction Memory
// =============================================================================
// 2 KB instruction memory (1024 x 16-bit words)
// Single-port ROM interface, 1-cycle read latency
// Uses iCE40 EBR (Embedded Block RAM) for synthesis
// =============================================================================

`include "nanomips_defs.vh"

module imem (
    input  wire        clk,
    input  wire        en,          // Enable (for power gating)
    input  wire [10:0] addr,        // Word address (11 bits for 2KB byte addressing)
    output reg  [15:0] data         // Instruction word
);

    // Memory array: 1024 words x 16 bits = 2 KB
    // Word-addressed: addr[10:1] selects word, addr[0] ignored (always 0)
    reg [15:0] mem [0:1023];

    // Loop variable for initialization
    integer i;

    // Initialize memory from hex file (for simulation and FPGA initialization)
    initial begin
        // Default to NOPs (ADD r0, r0, r0 = 0x0000)
        for (i = 0; i < 1024; i = i + 1)
            mem[i] = 16'h0000;

        // Load program if hex file exists
        `ifdef IMEM_INIT_FILE
            $readmemh(`IMEM_INIT_FILE, mem);
        `endif
    end

    // Synchronous read with 1-cycle latency
    // Word-addressed: use upper 10 bits of 11-bit address
    always @(posedge clk) begin
        if (en) begin
            data <= mem[addr[10:1]];
        end
    end

endmodule
