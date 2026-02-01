// =============================================================================
// Nano MIPS Register File
// =============================================================================
// 8 registers × 16 bits
// r0 hardwired to zero (reads return 0, writes ignored)
// Dual read ports, single write port
// Write-first behavior for WB→ID forwarding
// =============================================================================

`include "nanomips_defs.vh"

module regfile (
    input  wire        clk,
    input  wire        rst_n,

    // Read port A (rs)
    input  wire [2:0]  rs_addr,
    output wire [15:0] rs_data,

    // Read port B (rt)
    input  wire [2:0]  rt_addr,
    output wire [15:0] rt_data,

    // Write port (rd)
    input  wire [2:0]  rd_addr,
    input  wire [15:0] rd_data,
    input  wire        reg_write
);

    // Register storage (r1-r7; r0 is hardwired to zero)
    reg [15:0] regs [1:7];

    // Write logic - writes on positive clock edge
    // r0 writes are ignored
    always @(posedge clk) begin
        if (reg_write && rd_addr != 3'd0) begin
            regs[rd_addr] <= rd_data;
        end
    end

    // Read port A with write-first forwarding
    // If reading the same register being written, return write data
    assign rs_data = (rs_addr == 3'd0) ? 16'd0 :
                     (reg_write && rs_addr == rd_addr) ? rd_data :
                     regs[rs_addr];

    // Read port B with write-first forwarding
    assign rt_data = (rt_addr == 3'd0) ? 16'd0 :
                     (reg_write && rt_addr == rd_addr) ? rd_data :
                     regs[rt_addr];

endmodule
