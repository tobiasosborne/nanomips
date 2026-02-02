// =============================================================================
// Nano MIPS Hazard Detection and Forwarding Unit
// =============================================================================
// Detects data and control hazards, generates forwarding and stall signals
// - EX hazard: forward from EX/MEM stage
// - MEM hazard: forward from MEM/WB stage
// - Load-use hazard: stall pipeline for one cycle
// - Control hazards: flush on branches/jumps
// - r0 exception: never forward to/from r0 (hardwired zero)
// =============================================================================

`include "nanomips_defs.vh"

module hazard (
    // From ID stage: source register addresses being read (IF/ID outputs)
    input  wire [2:0]  id_rs_addr,      // rs address in ID stage
    input  wire [2:0]  id_rt_addr,      // rt address in ID stage

    // From ID/EX pipeline register: addresses and control in EX stage
    input  wire [2:0]  ex_rs_addr,      // rs address in EX stage
    input  wire [2:0]  ex_rt_addr,      // rt address in EX stage
    input  wire [2:0]  ex_rd_addr,      // rd (destination) address in EX stage
    input  wire        ex_mem_read,     // load instruction in EX stage
    input  wire        ex_reg_write,    // register write in EX stage

    // From EX/MEM pipeline register: destination and control
    input  wire [2:0]  mem_rd_addr,     // rd address in MEM stage
    input  wire        mem_reg_write,   // register write enable in MEM stage
    input  wire        mem_mem_to_reg,  // load instruction in MEM stage (selects mem data)

    // From MEM/WB pipeline register: destination and control
    input  wire [2:0]  wb_rd_addr,      // rd address in WB stage
    input  wire        wb_reg_write,    // register write enable in WB stage

    // From ID stage: control signals for branch/jump detection
    input  wire        id_jump_reg,     // JR instruction in ID stage
    input  wire        id_branch,       // branch instruction in ID stage

    // From EX stage: branch taken signal
    input  wire        ex_branch_taken, // branch was taken in EX stage

    // From ID stage: jump signal
    input  wire        id_jump,         // J/JAL instruction in ID stage

    // Forwarding outputs to EX stage
    output reg  [1:0]  fwd_a_sel,       // 00=regfile, 01=EX/MEM, 10=MEM/WB
    output reg  [1:0]  fwd_b_sel,       // 00=regfile, 01=EX/MEM, 10=MEM/WB

    // Stall/flush outputs
    output wire        stall_pc,        // stall PC register
    output wire        stall_if_id,     // stall IF/ID register
    output wire        flush_if_id,     // flush IF/ID register (insert NOP)
    output wire        flush_id_ex      // flush ID/EX register (insert bubble)
);

    // =========================================================================
    // Data Hazard Detection - EX Forwarding (from EX/MEM stage)
    // =========================================================================
    // EX hazard: instruction in MEM stage writes to register that EX needs
    // Forward from EX/MEM when:
    //   - MEM stage will write to register file (mem_reg_write)
    //   - Destination is not r0 (can't forward from r0)
    //   - Destination matches EX source register
    //   - NOT a load instruction (load data not available until after MEM)
    //     Actually, for MEM stage forwarding: ALU result IS available
    //     Load result is NOT available (mem_mem_to_reg indicates load)

    wire ex_hazard_a = mem_reg_write &&
                       (mem_rd_addr != 3'd0) &&
                       (mem_rd_addr == ex_rs_addr) &&
                       (ex_rs_addr != 3'd0) &&
                       !mem_mem_to_reg;  // Not a load (ALU result available)

    wire ex_hazard_b = mem_reg_write &&
                       (mem_rd_addr != 3'd0) &&
                       (mem_rd_addr == ex_rt_addr) &&
                       (ex_rt_addr != 3'd0) &&
                       !mem_mem_to_reg;

    // =========================================================================
    // Data Hazard Detection - MEM Forwarding (from MEM/WB stage)
    // =========================================================================
    // MEM hazard: instruction in WB stage writes to register that EX needs
    // Forward from MEM/WB when:
    //   - WB stage will write to register file (wb_reg_write)
    //   - Destination is not r0
    //   - Destination matches EX source register
    //   - No EX hazard for same register (EX/MEM has priority - more recent value)

    wire mem_hazard_a = wb_reg_write &&
                        (wb_rd_addr != 3'd0) &&
                        (wb_rd_addr == ex_rs_addr) &&
                        (ex_rs_addr != 3'd0) &&
                        !(mem_reg_write && (mem_rd_addr != 3'd0) &&
                          (mem_rd_addr == ex_rs_addr) && !mem_mem_to_reg);

    wire mem_hazard_b = wb_reg_write &&
                        (wb_rd_addr != 3'd0) &&
                        (wb_rd_addr == ex_rt_addr) &&
                        (ex_rt_addr != 3'd0) &&
                        !(mem_reg_write && (mem_rd_addr != 3'd0) &&
                          (mem_rd_addr == ex_rt_addr) && !mem_mem_to_reg);

    // =========================================================================
    // Load Data Forwarding from MEM stage
    // =========================================================================
    // When MEM stage has a load, we can forward from MEM/WB in next cycle
    // But if EX needs it NOW, we must stall (handled by load_use_stall)
    //
    // This handles: LW r1,0(r2); NOP; ADD r3,r1,r4
    // After the NOP, load result is in WB stage and can be forwarded

    wire mem_load_fwd_a = mem_reg_write &&
                          mem_mem_to_reg &&
                          (mem_rd_addr != 3'd0) &&
                          (mem_rd_addr == ex_rs_addr) &&
                          (ex_rs_addr != 3'd0);

    wire mem_load_fwd_b = mem_reg_write &&
                          mem_mem_to_reg &&
                          (mem_rd_addr != 3'd0) &&
                          (mem_rd_addr == ex_rt_addr) &&
                          (ex_rt_addr != 3'd0);

    // =========================================================================
    // Forwarding MUX Control
    // =========================================================================
    // Priority: EX/MEM forward (01) > MEM/WB forward (10) > regfile (00)
    // For loads in MEM: forward from MEM/WB (via mem_alu_result which has load data)

    always @(*) begin
        // Default: no forwarding, use register file value
        fwd_a_sel = 2'b00;
        fwd_b_sel = 2'b00;

        // Forward A (rs operand)
        if (ex_hazard_a) begin
            fwd_a_sel = 2'b01;  // Forward from EX/MEM (ALU result)
        end else if (mem_hazard_a || mem_load_fwd_a) begin
            fwd_a_sel = 2'b10;  // Forward from MEM/WB (ALU or load data)
        end

        // Forward B (rt operand)
        if (ex_hazard_b) begin
            fwd_b_sel = 2'b01;  // Forward from EX/MEM (ALU result)
        end else if (mem_hazard_b || mem_load_fwd_b) begin
            fwd_b_sel = 2'b10;  // Forward from MEM/WB (ALU or load data)
        end
    end

    // =========================================================================
    // Load-Use Hazard Detection (requires stall)
    // =========================================================================
    // Detect when instruction in EX stage (ID/EX) is a load and instruction
    // in ID stage (IF/ID) needs that value immediately.
    // Must stall for one cycle until load data is available in MEM stage.
    //
    // Load-use stall when:
    //   - EX stage has a load instruction (ex_mem_read)
    //   - EX destination (ex_rd_addr) matches ID source (id_rs_addr or id_rt_addr)
    //   - Destination is not r0

    wire load_use_rs = ex_mem_read &&
                       (ex_rd_addr != 3'd0) &&
                       (ex_rd_addr == id_rs_addr) &&
                       (id_rs_addr != 3'd0);

    wire load_use_rt = ex_mem_read &&
                       (ex_rd_addr != 3'd0) &&
                       (ex_rd_addr == id_rt_addr) &&
                       (id_rt_addr != 3'd0);

    wire load_use_stall = load_use_rs || load_use_rt;

    // =========================================================================
    // JR Hazard Detection
    // =========================================================================
    // JR reads rs in ID stage to compute jump target (id_jr_target = id_rs_val)
    // If the instruction in EX is writing to rs (load or ALU), must stall
    // because JR target is computed in ID, before EX forwarding can help.
    //
    // Also check MEM stage for loads that haven't completed yet.

    wire jr_ex_hazard = id_jump_reg &&
                        ex_reg_write &&
                        (ex_rd_addr != 3'd0) &&
                        (ex_rd_addr == id_rs_addr);

    wire jr_mem_load_hazard = id_jump_reg &&
                              mem_reg_write &&
                              mem_mem_to_reg &&
                              (mem_rd_addr != 3'd0) &&
                              (mem_rd_addr == id_rs_addr);

    wire jr_stall = jr_ex_hazard || jr_mem_load_hazard;

    // =========================================================================
    // Branch Hazard Detection (for early branch resolution)
    // =========================================================================
    // If we resolved branches in ID stage, we'd need to forward/stall there too
    // Currently branches resolve in EX stage, so forwarding handles most cases
    // But branches compare rs and rt in EX stage, so forwarding works

    // =========================================================================
    // Control Hazards - Flush Signals
    // =========================================================================
    // Flush IF/ID when branch is taken (from EX stage)
    // Jump/JR flushes happen naturally through delay slot mechanism
    //
    // MIPS delay slot architecture:
    // - Instruction after branch/jump (delay slot) always executes
    // - Branch/Jump target fetched while delay slot executes
    // - For taken branches, instruction after delay slot must be flushed
    //
    // Timing:
    //   Cycle N:   Branch in EX, delay slot in ID, next instr in IF
    //   Cycle N+1: Delay slot in EX, next instr in ID (needs flush if branch taken)
    //
    // branch_taken is resolved in EX stage
    // At that point, delay slot is in ID, instruction after delay slot is in IF
    // We need to flush IF/ID on next cycle, but actually...
    // With our pipeline, when branch_taken asserts, the instruction in IF/ID
    // is the delay slot - we DON'T want to flush it!
    // The instruction we want to flush is the one currently being fetched.
    //
    // Actually, looking at the stage_if and if_id_reg:
    // - flush input to if_id_reg inserts NOP
    // - This prevents the instruction currently in IF from entering ID
    //
    // So flush_if_id should assert when branch is taken to prevent
    // the instruction AFTER the delay slot from entering the pipeline.

    wire flush_on_branch = ex_branch_taken;

    // For J/JAL/JR: similar logic - delay slot executes, then jump
    // Jump target is computed in ID, so by the time JR is in ID,
    // the delay slot is in IF and will enter ID next cycle
    // We don't flush here because we want delay slot to execute

    // =========================================================================
    // Combined Stall Signal
    // =========================================================================
    wire stall = load_use_stall || jr_stall;

    // =========================================================================
    // Output Assignments
    // =========================================================================
    assign stall_pc = stall;
    assign stall_if_id = stall;
    assign flush_if_id = flush_on_branch && !stall;  // Don't flush if stalling
    assign flush_id_ex = stall;  // Insert bubble into ID/EX when stalling

endmodule
