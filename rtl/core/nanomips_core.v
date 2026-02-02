// =============================================================================
// Nano MIPS Core - Top-Level Pipeline Integration
// =============================================================================
// 5-stage pipelined MIPS-inspired processor
// Stages: IF -> ID -> EX -> MEM -> WB
// Pipeline registers between each stage
// =============================================================================

`include "nanomips_defs.vh"

module nanomips_core (
    input  wire        clk,
    input  wire        rst_n,

    // Instruction memory interface
    output wire [10:0] imem_addr,
    output wire        imem_en,
    input  wire [15:0] imem_data,

    // Data memory interface (full 16-bit address for peripheral access)
    output wire [15:0] dmem_addr,
    output wire [15:0] dmem_wdata,
    output wire        dmem_we,
    output wire [1:0]  dmem_byte_en,
    output wire        dmem_en,
    input  wire [15:0] dmem_rdata,

    // Debug outputs for oscilloscope probing
    output wire [15:0] dbg_pc,           // Current PC value
    output wire [15:0] dbg_instr,        // Current instruction
    output wire        dbg_branch_taken, // Branch was taken
    output wire        dbg_jump,         // Jump executing
    output wire        dbg_mem_write,    // Memory write active
    output wire        dbg_mem_read,     // Memory read active
    output wire        dbg_reg_write,    // Register write in WB
    output wire        dbg_stall         // Pipeline stalled
);

    // =========================================================================
    // Hazard Unit Signals
    // =========================================================================
    wire [1:0] fwd_a_sel;       // Forwarding control for rs operand
    wire [1:0] fwd_b_sel;       // Forwarding control for rt operand
    wire       stall_pc;        // Stall PC register
    wire       stall_if_id;     // Stall IF/ID register
    wire       flush_if_id;     // Flush IF/ID register
    wire       flush_id_ex;     // Flush ID/EX register (insert bubble)

    // =========================================================================
    // IF Stage Wires
    // =========================================================================
    wire [15:0] if_instr;
    wire [15:0] if_pc_plus_2;

    // PC control signals
    wire [1:0]  pc_sel;
    wire [15:0] branch_target;
    wire [15:0] jump_target;
    wire [15:0] jr_target;

    // =========================================================================
    // IF/ID Pipeline Register Wires
    // =========================================================================
    wire [15:0] id_instr;
    wire [15:0] id_pc_plus_2;

    // =========================================================================
    // ID Stage Wires
    // =========================================================================
    wire [2:0]  id_rs_addr;
    wire [2:0]  id_rt_addr;
    wire [2:0]  id_rd_addr;
    wire [15:0] id_rs_val;
    wire [15:0] id_rt_val;
    wire [15:0] id_imm_ext;
    wire [15:0] id_jump_target;
    wire [15:0] id_jr_target;
    wire [15:0] id_branch_offset;

    // ID stage control signals
    wire [3:0]  id_alu_op;
    wire        id_alu_src;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_mem_byte;
    wire        id_mem_unsigned;
    wire        id_reg_write;
    wire        id_mem_to_reg;
    wire        id_branch;
    wire        id_branch_ne;
    wire        id_jump;
    wire        id_jump_reg;
    wire        id_link;

    // =========================================================================
    // ID/EX Pipeline Register Wires
    // =========================================================================
    wire [2:0]  ex_rs_addr;
    wire [2:0]  ex_rt_addr;
    wire [2:0]  ex_rd_addr;
    wire [15:0] ex_rs_val;
    wire [15:0] ex_rt_val;
    wire [15:0] ex_imm_ext;
    wire [15:0] ex_pc_plus_2;
    wire [15:0] ex_branch_offset;

    // EX stage control signals
    wire [3:0]  ex_alu_op;
    wire        ex_alu_src;
    wire        ex_mem_read;
    wire        ex_mem_write;
    wire        ex_mem_byte;
    wire        ex_mem_unsigned;
    wire        ex_reg_write;
    wire        ex_mem_to_reg;
    wire        ex_branch;
    wire        ex_branch_ne;
    wire        ex_link;

    // =========================================================================
    // EX Stage Wires
    // =========================================================================
    wire [15:0] ex_alu_result;
    wire [15:0] ex_store_data;
    wire        ex_branch_taken;
    wire [15:0] ex_branch_target;
    wire        ex_zero;

    // =========================================================================
    // EX/MEM Pipeline Register Wires
    // =========================================================================
    wire [2:0]  mem_rd_addr;
    wire [15:0] mem_alu_result;
    wire [15:0] mem_store_data;
    wire        mem_mem_read;
    wire        mem_mem_write;
    wire        mem_mem_byte;
    wire        mem_mem_unsigned;
    wire        mem_reg_write;
    wire        mem_mem_to_reg;

    // =========================================================================
    // MEM Stage Wires
    // =========================================================================
    wire [15:0] mem_data;
    wire        region_dmem;
    wire        region_uart;
    wire        region_gpio;

    // =========================================================================
    // MEM/WB Pipeline Register Wires
    // =========================================================================
    wire [2:0]  wb_rd_addr;
    wire [15:0] wb_alu_result;
    wire [15:0] wb_mem_data;
    wire        wb_reg_write;
    wire        wb_mem_to_reg;

    // =========================================================================
    // WB Stage Wires
    // =========================================================================
    wire [15:0] wb_data;

    // =========================================================================
    // PC Selection Logic
    // =========================================================================
    // PC source selection:
    // 00 = sequential (PC + 2)
    // 01 = branch target (from EX stage)
    // 10 = jump target (from ID stage)
    // 11 = JR target (from ID stage)

    assign pc_sel = ex_branch_taken ? 2'b01 :
                    id_jump         ? 2'b10 :
                    id_jump_reg     ? 2'b11 :
                                      2'b00;

    assign branch_target = ex_branch_target;
    assign jump_target   = id_jump_target;
    assign jr_target     = id_jr_target;

    // =========================================================================
    // Forwarding Data Paths (for MEM/WB forwarding to EX stage)
    // =========================================================================
    wire [15:0] fwd_ex_mem = mem_alu_result;
    wire [15:0] fwd_mem_wb = wb_data;

    // =========================================================================
    // Hazard Detection and Forwarding Unit
    // =========================================================================
    hazard u_hazard (
        // ID stage inputs (from IF/ID outputs / stage_id)
        .id_rs_addr     (id_rs_addr),
        .id_rt_addr     (id_rt_addr),

        // EX stage inputs (from ID/EX outputs)
        .ex_rs_addr     (ex_rs_addr),
        .ex_rt_addr     (ex_rt_addr),
        .ex_rd_addr     (ex_rd_addr),
        .ex_mem_read    (ex_mem_read),
        .ex_reg_write   (ex_reg_write),

        // MEM stage inputs (from EX/MEM outputs)
        .mem_rd_addr    (mem_rd_addr),
        .mem_reg_write  (mem_reg_write),
        .mem_mem_to_reg (mem_mem_to_reg),

        // WB stage inputs (from MEM/WB outputs)
        .wb_rd_addr     (wb_rd_addr),
        .wb_reg_write   (wb_reg_write),

        // Control inputs from ID stage
        .id_jump_reg    (id_jump_reg),
        .id_branch      (id_branch),

        // Control inputs from EX stage
        .ex_branch_taken(ex_branch_taken),

        // Control inputs from ID stage
        .id_jump        (id_jump),

        // Forwarding outputs
        .fwd_a_sel      (fwd_a_sel),
        .fwd_b_sel      (fwd_b_sel),

        // Stall/flush outputs
        .stall_pc       (stall_pc),
        .stall_if_id    (stall_if_id),
        .flush_if_id    (flush_if_id),
        .flush_id_ex    (flush_id_ex)
    );

    // =========================================================================
    // IF Stage
    // =========================================================================
    stage_if u_stage_if (
        .clk           (clk),
        .rst_n         (rst_n),
        .stall         (stall_pc),
        .flush         (flush_if_id),
        .pc_sel        (pc_sel),
        .branch_target (branch_target),
        .jump_target   (jump_target),
        .jr_target     (jr_target),
        .imem_addr     (imem_addr),
        .imem_en       (imem_en),
        .imem_data     (imem_data),
        .if_instr      (if_instr),
        .if_pc_plus_2  (if_pc_plus_2)
    );

    // =========================================================================
    // IF/ID Pipeline Register
    // =========================================================================
    if_id_reg u_if_id_reg (
        .clk           (clk),
        .rst_n         (rst_n),
        .stall         (stall_if_id),
        .flush         (flush_if_id),
        .if_instr      (if_instr),
        .if_pc_plus_2  (if_pc_plus_2),
        .id_instr      (id_instr),
        .id_pc_plus_2  (id_pc_plus_2)
    );

    // =========================================================================
    // ID Stage
    // =========================================================================
    stage_id u_stage_id (
        .clk              (clk),
        .rst_n            (rst_n),
        .id_instr         (id_instr),
        .id_pc_plus_2     (id_pc_plus_2),
        .wb_rd_addr       (wb_rd_addr),
        .wb_rd_data       (wb_data),
        .wb_reg_write     (wb_reg_write),
        .id_rs_addr       (id_rs_addr),
        .id_rt_addr       (id_rt_addr),
        .id_rd_addr       (id_rd_addr),
        .id_rs_val        (id_rs_val),
        .id_rt_val        (id_rt_val),
        .id_imm_ext       (id_imm_ext),
        .id_jump_target   (id_jump_target),
        .id_jr_target     (id_jr_target),
        .id_branch_offset (id_branch_offset),
        .id_alu_op        (id_alu_op),
        .id_alu_src       (id_alu_src),
        .id_mem_read      (id_mem_read),
        .id_mem_write     (id_mem_write),
        .id_mem_byte      (id_mem_byte),
        .id_mem_unsigned  (id_mem_unsigned),
        .id_reg_write     (id_reg_write),
        .id_mem_to_reg    (id_mem_to_reg),
        .id_branch        (id_branch),
        .id_branch_ne     (id_branch_ne),
        .id_jump          (id_jump),
        .id_jump_reg      (id_jump_reg),
        .id_link          (id_link)
    );

    // =========================================================================
    // ID/EX Pipeline Register
    // =========================================================================
    id_ex_reg u_id_ex_reg (
        .clk              (clk),
        .rst_n            (rst_n),
        .flush            (flush_id_ex),
        .id_rs_addr       (id_rs_addr),
        .id_rt_addr       (id_rt_addr),
        .id_rd_addr       (id_rd_addr),
        .id_rs_val        (id_rs_val),
        .id_rt_val        (id_rt_val),
        .id_imm_ext       (id_imm_ext),
        .id_pc_plus_2     (id_pc_plus_2),
        .id_branch_offset (id_branch_offset),
        .id_alu_op        (id_alu_op),
        .id_alu_src       (id_alu_src),
        .id_mem_read      (id_mem_read),
        .id_mem_write     (id_mem_write),
        .id_mem_byte      (id_mem_byte),
        .id_mem_unsigned  (id_mem_unsigned),
        .id_reg_write     (id_reg_write),
        .id_mem_to_reg    (id_mem_to_reg),
        .id_branch        (id_branch),
        .id_branch_ne     (id_branch_ne),
        .id_link          (id_link),
        .ex_rs_addr       (ex_rs_addr),
        .ex_rt_addr       (ex_rt_addr),
        .ex_rd_addr       (ex_rd_addr),
        .ex_rs_val        (ex_rs_val),
        .ex_rt_val        (ex_rt_val),
        .ex_imm_ext       (ex_imm_ext),
        .ex_pc_plus_2     (ex_pc_plus_2),
        .ex_branch_offset (ex_branch_offset),
        .ex_alu_op        (ex_alu_op),
        .ex_alu_src       (ex_alu_src),
        .ex_mem_read      (ex_mem_read),
        .ex_mem_write     (ex_mem_write),
        .ex_mem_byte      (ex_mem_byte),
        .ex_mem_unsigned  (ex_mem_unsigned),
        .ex_reg_write     (ex_reg_write),
        .ex_mem_to_reg    (ex_mem_to_reg),
        .ex_branch        (ex_branch),
        .ex_branch_ne     (ex_branch_ne),
        .ex_link          (ex_link)
    );

    // =========================================================================
    // EX Stage
    // =========================================================================
    stage_ex u_stage_ex (
        .rs_val        (ex_rs_val),
        .rt_val        (ex_rt_val),
        .imm_ext       (ex_imm_ext),
        .pc_plus_2     (ex_pc_plus_2),
        .branch_offset (ex_branch_offset),
        .alu_op        (ex_alu_op),
        .alu_src       (ex_alu_src),
        .branch        (ex_branch),
        .branch_ne     (ex_branch_ne),
        .link          (ex_link),
        .fwd_ex_mem    (fwd_ex_mem),
        .fwd_mem_wb    (fwd_mem_wb),
        .fwd_a_sel     (fwd_a_sel),
        .fwd_b_sel     (fwd_b_sel),
        .alu_result    (ex_alu_result),
        .store_data    (ex_store_data),
        .branch_taken  (ex_branch_taken),
        .branch_target (ex_branch_target),
        .zero          (ex_zero)
    );

    // =========================================================================
    // EX/MEM Pipeline Register
    // =========================================================================
    ex_mem_reg u_ex_mem_reg (
        .clk              (clk),
        .rst_n            (rst_n),
        .flush            (1'b0),  // EX/MEM flush not used for now
        .ex_rd_addr       (ex_rd_addr),
        .ex_alu_result    (ex_alu_result),
        .ex_store_data    (ex_store_data),
        .ex_mem_read      (ex_mem_read),
        .ex_mem_write     (ex_mem_write),
        .ex_mem_byte      (ex_mem_byte),
        .ex_mem_unsigned  (ex_mem_unsigned),
        .ex_reg_write     (ex_reg_write),
        .ex_mem_to_reg    (ex_mem_to_reg),
        .mem_rd_addr      (mem_rd_addr),
        .mem_alu_result   (mem_alu_result),
        .mem_store_data   (mem_store_data),
        .mem_mem_read     (mem_mem_read),
        .mem_mem_write    (mem_mem_write),
        .mem_mem_byte     (mem_mem_byte),
        .mem_mem_unsigned (mem_mem_unsigned),
        .mem_reg_write    (mem_reg_write),
        .mem_mem_to_reg   (mem_mem_to_reg)
    );

    // =========================================================================
    // MEM Stage
    // =========================================================================
    stage_mem u_stage_mem (
        .alu_result    (mem_alu_result),
        .store_data    (mem_store_data),
        .mem_read      (mem_mem_read),
        .mem_write     (mem_mem_write),
        .mem_byte      (mem_mem_byte),
        .mem_unsigned  (mem_mem_unsigned),
        .dmem_rdata    (dmem_rdata),
        .dmem_addr     (dmem_addr),
        .dmem_wdata    (dmem_wdata),
        .dmem_we       (dmem_we),
        .dmem_byte_en  (dmem_byte_en),
        .dmem_en       (dmem_en),
        .region_dmem   (region_dmem),
        .region_uart   (region_uart),
        .region_gpio   (region_gpio),
        .mem_data      (mem_data)
    );

    // =========================================================================
    // MEM/WB Pipeline Register
    // =========================================================================
    mem_wb_reg u_mem_wb_reg (
        .clk            (clk),
        .rst_n          (rst_n),
        .mem_rd_addr    (mem_rd_addr),
        .mem_alu_result (mem_alu_result),
        .mem_mem_data   (mem_data),
        .mem_reg_write  (mem_reg_write),
        .mem_mem_to_reg (mem_mem_to_reg),
        .wb_rd_addr     (wb_rd_addr),
        .wb_alu_result  (wb_alu_result),
        .wb_mem_data    (wb_mem_data),
        .wb_reg_write   (wb_reg_write),
        .wb_mem_to_reg  (wb_mem_to_reg)
    );

    // =========================================================================
    // WB Stage
    // =========================================================================
    stage_wb u_stage_wb (
        .alu_result (wb_alu_result),
        .mem_data   (wb_mem_data),
        .mem_to_reg (wb_mem_to_reg),
        .wb_data    (wb_data)
    );

    // =========================================================================
    // Debug Outputs
    // =========================================================================
    assign dbg_pc           = {5'b0, imem_addr};  // Current fetch address
    assign dbg_instr        = id_instr;           // Instruction in ID stage
    assign dbg_branch_taken = ex_branch_taken;    // Branch taken in EX
    assign dbg_jump         = id_jump | id_jump_reg;  // Jump in ID
    assign dbg_mem_write    = mem_mem_write;      // Store in MEM stage
    assign dbg_mem_read     = mem_mem_read;       // Load in MEM stage
    assign dbg_reg_write    = wb_reg_write;       // Writeback active
    assign dbg_stall        = stall_pc;           // Pipeline stalled

endmodule
