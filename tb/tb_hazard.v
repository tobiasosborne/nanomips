// =============================================================================
// Testbench for Nano MIPS Hazard Detection and Forwarding Unit
// =============================================================================
// Tests:
// 1. EX->EX forwarding: ADD r1,r2,r3; SUB r4,r1,r5
// 2. MEM->EX forwarding: ADD r1,r2,r3; NOP; SUB r4,r1,r5
// 3. Load-use stall: LW r1,0(r2); ADD r3,r1,r4
// 4. r0 exception: never forward to/from r0
// 5. Branch flush test
// =============================================================================

`timescale 1ns/1ps

`include "nanomips_defs.vh"

module tb_hazard;

    // -------------------------------------------------------------------------
    // Test signals
    // -------------------------------------------------------------------------
    // ID stage inputs
    reg  [2:0]  id_rs_addr;
    reg  [2:0]  id_rt_addr;

    // EX stage inputs (from ID/EX register)
    reg  [2:0]  ex_rs_addr;
    reg  [2:0]  ex_rt_addr;
    reg  [2:0]  ex_rd_addr;
    reg         ex_mem_read;
    reg         ex_reg_write;

    // MEM stage inputs (from EX/MEM register)
    reg  [2:0]  mem_rd_addr;
    reg         mem_reg_write;
    reg         mem_mem_to_reg;

    // WB stage inputs (from MEM/WB register)
    reg  [2:0]  wb_rd_addr;
    reg         wb_reg_write;

    // Control inputs
    reg         id_jump_reg;
    reg         id_branch;
    reg         ex_branch_taken;
    reg         id_jump;

    // Outputs
    wire [1:0]  fwd_a_sel;
    wire [1:0]  fwd_b_sel;
    wire        stall_pc;
    wire        stall_if_id;
    wire        flush_if_id;
    wire        flush_id_ex;

    // Test tracking
    integer test_num;
    integer pass_count;
    integer fail_count;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    hazard dut (
        .id_rs_addr     (id_rs_addr),
        .id_rt_addr     (id_rt_addr),
        .ex_rs_addr     (ex_rs_addr),
        .ex_rt_addr     (ex_rt_addr),
        .ex_rd_addr     (ex_rd_addr),
        .ex_mem_read    (ex_mem_read),
        .ex_reg_write   (ex_reg_write),
        .mem_rd_addr    (mem_rd_addr),
        .mem_reg_write  (mem_reg_write),
        .mem_mem_to_reg (mem_mem_to_reg),
        .wb_rd_addr     (wb_rd_addr),
        .wb_reg_write   (wb_reg_write),
        .id_jump_reg    (id_jump_reg),
        .id_branch      (id_branch),
        .ex_branch_taken(ex_branch_taken),
        .id_jump        (id_jump),
        .fwd_a_sel      (fwd_a_sel),
        .fwd_b_sel      (fwd_b_sel),
        .stall_pc       (stall_pc),
        .stall_if_id    (stall_if_id),
        .flush_if_id    (flush_if_id),
        .flush_id_ex    (flush_id_ex)
    );

    // -------------------------------------------------------------------------
    // Helper tasks
    // -------------------------------------------------------------------------
    task reset_inputs;
        begin
            id_rs_addr     = 3'd0;
            id_rt_addr     = 3'd0;
            ex_rs_addr     = 3'd0;
            ex_rt_addr     = 3'd0;
            ex_rd_addr     = 3'd0;
            ex_mem_read    = 1'b0;
            ex_reg_write   = 1'b0;
            mem_rd_addr    = 3'd0;
            mem_reg_write  = 1'b0;
            mem_mem_to_reg = 1'b0;
            wb_rd_addr     = 3'd0;
            wb_reg_write   = 1'b0;
            id_jump_reg    = 1'b0;
            id_branch      = 1'b0;
            ex_branch_taken= 1'b0;
            id_jump        = 1'b0;
        end
    endtask

    task check_fwd_a;
        input [1:0] expected;
        input [255:0] test_name;
        begin
            #1;  // Allow combinational logic to settle
            if (fwd_a_sel === expected) begin
                $display("PASS: Test %0d - %s: fwd_a_sel = %b (expected %b)",
                         test_num, test_name, fwd_a_sel, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: Test %0d - %s: fwd_a_sel = %b (expected %b)",
                         test_num, test_name, fwd_a_sel, expected);
                fail_count = fail_count + 1;
            end
            test_num = test_num + 1;
        end
    endtask

    task check_fwd_b;
        input [1:0] expected;
        input [255:0] test_name;
        begin
            #1;
            if (fwd_b_sel === expected) begin
                $display("PASS: Test %0d - %s: fwd_b_sel = %b (expected %b)",
                         test_num, test_name, fwd_b_sel, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: Test %0d - %s: fwd_b_sel = %b (expected %b)",
                         test_num, test_name, fwd_b_sel, expected);
                fail_count = fail_count + 1;
            end
            test_num = test_num + 1;
        end
    endtask

    task check_stall;
        input expected;
        input [255:0] test_name;
        begin
            #1;
            if (stall_pc === expected && stall_if_id === expected && flush_id_ex === expected) begin
                $display("PASS: Test %0d - %s: stall = %b (expected %b)",
                         test_num, test_name, stall_pc, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: Test %0d - %s: stall_pc=%b stall_if_id=%b flush_id_ex=%b (expected %b)",
                         test_num, test_name, stall_pc, stall_if_id, flush_id_ex, expected);
                fail_count = fail_count + 1;
            end
            test_num = test_num + 1;
        end
    endtask

    task check_flush;
        input expected;
        input [255:0] test_name;
        begin
            #1;
            if (flush_if_id === expected) begin
                $display("PASS: Test %0d - %s: flush_if_id = %b (expected %b)",
                         test_num, test_name, flush_if_id, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL: Test %0d - %s: flush_if_id = %b (expected %b)",
                         test_num, test_name, flush_if_id, expected);
                fail_count = fail_count + 1;
            end
            test_num = test_num + 1;
        end
    endtask

    // -------------------------------------------------------------------------
    // Main test sequence
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("build/tb_hazard.vcd");
        $dumpvars(0, tb_hazard);

        test_num = 1;
        pass_count = 0;
        fail_count = 0;

        $display("===========================================");
        $display("Hazard Detection Unit Testbench");
        $display("===========================================");

        // Initialize
        reset_inputs();
        #10;

        // -----------------------------------------------------------------
        // Test 1: No hazards - no forwarding needed
        // -----------------------------------------------------------------
        $display("\n--- Test: No hazards ---");
        reset_inputs();
        ex_rs_addr = 3'd1;
        ex_rt_addr = 3'd2;
        check_fwd_a(2'b00, "No hazard - fwd_a");
        check_fwd_b(2'b00, "No hazard - fwd_b");
        check_stall(1'b0, "No hazard - no stall");

        // -----------------------------------------------------------------
        // Test 2: EX->EX forwarding (rs)
        // Scenario: ADD r1,r2,r3 in MEM; SUB r4,r1,r5 in EX
        // r1 written by ADD, needed by SUB as rs
        // -----------------------------------------------------------------
        $display("\n--- Test: EX->EX forwarding (rs) ---");
        reset_inputs();
        // ADD r1,r2,r3 is now in MEM stage
        mem_rd_addr = 3'd1;      // ADD writes to r1
        mem_reg_write = 1'b1;   // ADD writes register
        mem_mem_to_reg = 1'b0;  // Not a load (ALU result)
        // SUB r4,r1,r5 is in EX stage, needs r1
        ex_rs_addr = 3'd1;      // SUB reads r1 as rs
        ex_rt_addr = 3'd5;      // SUB reads r5 as rt
        check_fwd_a(2'b01, "EX hazard forward rs from EX/MEM");
        check_fwd_b(2'b00, "No EX hazard on rt");

        // -----------------------------------------------------------------
        // Test 3: EX->EX forwarding (rt)
        // Scenario: ADD r5,r2,r3 in MEM; SUB r4,r1,r5 in EX
        // r5 written by ADD, needed by SUB as rt
        // -----------------------------------------------------------------
        $display("\n--- Test: EX->EX forwarding (rt) ---");
        reset_inputs();
        mem_rd_addr = 3'd5;
        mem_reg_write = 1'b1;
        mem_mem_to_reg = 1'b0;
        ex_rs_addr = 3'd1;
        ex_rt_addr = 3'd5;
        check_fwd_a(2'b00, "No EX hazard on rs");
        check_fwd_b(2'b01, "EX hazard forward rt from EX/MEM");

        // -----------------------------------------------------------------
        // Test 4: EX->EX forwarding (both rs and rt)
        // Scenario: ADD r1,r2,r3 in MEM; SUB r4,r1,r1 in EX (uses r1 twice)
        // -----------------------------------------------------------------
        $display("\n--- Test: EX->EX forwarding (both) ---");
        reset_inputs();
        mem_rd_addr = 3'd1;
        mem_reg_write = 1'b1;
        mem_mem_to_reg = 1'b0;
        ex_rs_addr = 3'd1;
        ex_rt_addr = 3'd1;
        check_fwd_a(2'b01, "EX hazard forward rs");
        check_fwd_b(2'b01, "EX hazard forward rt");

        // -----------------------------------------------------------------
        // Test 5: MEM->EX forwarding (rs)
        // Scenario: ADD r1,r2,r3 in WB; NOP in MEM; SUB r4,r1,r5 in EX
        // r1 written by ADD (now in WB), needed by SUB
        // -----------------------------------------------------------------
        $display("\n--- Test: MEM->EX forwarding (rs) ---");
        reset_inputs();
        // ADD r1,r2,r3 is now in WB stage
        wb_rd_addr = 3'd1;
        wb_reg_write = 1'b1;
        // NOP in MEM (no register write)
        mem_rd_addr = 3'd0;
        mem_reg_write = 1'b0;
        // SUB r4,r1,r5 is in EX stage
        ex_rs_addr = 3'd1;
        ex_rt_addr = 3'd5;
        check_fwd_a(2'b10, "MEM hazard forward rs from MEM/WB");
        check_fwd_b(2'b00, "No MEM hazard on rt");

        // -----------------------------------------------------------------
        // Test 6: MEM->EX forwarding (rt)
        // -----------------------------------------------------------------
        $display("\n--- Test: MEM->EX forwarding (rt) ---");
        reset_inputs();
        wb_rd_addr = 3'd5;
        wb_reg_write = 1'b1;
        ex_rs_addr = 3'd1;
        ex_rt_addr = 3'd5;
        check_fwd_a(2'b00, "No MEM hazard on rs");
        check_fwd_b(2'b10, "MEM hazard forward rt from MEM/WB");

        // -----------------------------------------------------------------
        // Test 7: EX hazard takes priority over MEM hazard
        // Scenario: Both MEM and WB write to r1, EX needs r1
        // Should forward from MEM (more recent value)
        // -----------------------------------------------------------------
        $display("\n--- Test: EX priority over MEM ---");
        reset_inputs();
        // Older instruction in WB writes r1
        wb_rd_addr = 3'd1;
        wb_reg_write = 1'b1;
        // Newer instruction in MEM writes r1
        mem_rd_addr = 3'd1;
        mem_reg_write = 1'b1;
        mem_mem_to_reg = 1'b0;
        // EX stage needs r1
        ex_rs_addr = 3'd1;
        check_fwd_a(2'b01, "EX hazard takes priority over MEM hazard");

        // -----------------------------------------------------------------
        // Test 8: r0 exception - never forward to r0
        // r0 is hardwired to 0, forwarding would be incorrect
        // -----------------------------------------------------------------
        $display("\n--- Test: r0 exception (no forward to r0) ---");
        reset_inputs();
        mem_rd_addr = 3'd0;     // Writing to r0 (should be ignored)
        mem_reg_write = 1'b1;
        mem_mem_to_reg = 1'b0;
        ex_rs_addr = 3'd0;      // EX reads r0
        check_fwd_a(2'b00, "No forward when reading r0");

        // -----------------------------------------------------------------
        // Test 9: r0 exception - never forward from r0 destination
        // Even if instruction "writes" r0, don't forward
        // -----------------------------------------------------------------
        $display("\n--- Test: r0 exception (no forward from r0 dest) ---");
        reset_inputs();
        mem_rd_addr = 3'd1;
        mem_reg_write = 1'b1;
        mem_mem_to_reg = 1'b0;
        ex_rs_addr = 3'd0;      // EX reads r0 - should get 0, not forwarded value
        check_fwd_a(2'b00, "No forward when EX source is r0");

        // -----------------------------------------------------------------
        // Test 10: Load-use stall
        // Scenario: LW r1,0(r2) in EX; ADD r3,r1,r4 in ID
        // Must stall because load data not available until MEM completes
        // -----------------------------------------------------------------
        $display("\n--- Test: Load-use stall ---");
        reset_inputs();
        // LW r1,0(r2) in EX stage
        ex_rd_addr = 3'd1;
        ex_mem_read = 1'b1;
        ex_reg_write = 1'b1;
        // ADD r3,r1,r4 in ID stage needs r1
        id_rs_addr = 3'd1;
        id_rt_addr = 3'd4;
        check_stall(1'b1, "Load-use stall detected");

        // -----------------------------------------------------------------
        // Test 11: Load-use stall (rt dependency)
        // Scenario: LW r4,0(r2) in EX; ADD r3,r1,r4 in ID
        // -----------------------------------------------------------------
        $display("\n--- Test: Load-use stall (rt) ---");
        reset_inputs();
        ex_rd_addr = 3'd4;
        ex_mem_read = 1'b1;
        ex_reg_write = 1'b1;
        id_rs_addr = 3'd1;
        id_rt_addr = 3'd4;
        check_stall(1'b1, "Load-use stall on rt");

        // -----------------------------------------------------------------
        // Test 12: No load-use stall when load dest is r0
        // -----------------------------------------------------------------
        $display("\n--- Test: No stall when load dest is r0 ---");
        reset_inputs();
        ex_rd_addr = 3'd0;      // Load to r0 (useless but shouldn't stall)
        ex_mem_read = 1'b1;
        ex_reg_write = 1'b1;
        id_rs_addr = 3'd0;
        check_stall(1'b0, "No stall for r0 load-use");

        // -----------------------------------------------------------------
        // Test 13: No load-use stall when no dependency
        // Scenario: LW r1,0(r2) in EX; ADD r3,r4,r5 in ID (no r1 use)
        // -----------------------------------------------------------------
        $display("\n--- Test: No stall when no dependency ---");
        reset_inputs();
        ex_rd_addr = 3'd1;
        ex_mem_read = 1'b1;
        ex_reg_write = 1'b1;
        id_rs_addr = 3'd4;
        id_rt_addr = 3'd5;
        check_stall(1'b0, "No stall when no load-use dependency");

        // -----------------------------------------------------------------
        // Test 14: Branch taken - flush IF/ID
        // -----------------------------------------------------------------
        $display("\n--- Test: Branch flush ---");
        reset_inputs();
        ex_branch_taken = 1'b1;
        check_flush(1'b1, "Flush on branch taken");

        // -----------------------------------------------------------------
        // Test 15: Branch not taken - no flush
        // -----------------------------------------------------------------
        $display("\n--- Test: No flush when branch not taken ---");
        reset_inputs();
        ex_branch_taken = 1'b0;
        check_flush(1'b0, "No flush when branch not taken");

        // -----------------------------------------------------------------
        // Test 16: Load forwarding from MEM/WB after stall
        // After a load-use stall, the load data should be forwarded from MEM/WB
        // Scenario: LW r1 result is now in MEM stage (mem_to_reg=1)
        //           ADD using r1 is in EX stage
        // -----------------------------------------------------------------
        $display("\n--- Test: Load forward from MEM/WB after stall ---");
        reset_inputs();
        // Load result now in MEM stage
        mem_rd_addr = 3'd1;
        mem_reg_write = 1'b1;
        mem_mem_to_reg = 1'b1;  // This IS a load
        // ADD in EX needs r1
        ex_rs_addr = 3'd1;
        check_fwd_a(2'b10, "Forward load data from MEM/WB");

        // -----------------------------------------------------------------
        // Test 17: JR stall when EX writes to rs
        // JR r1 in ID, ADD r1,r2,r3 in EX
        // -----------------------------------------------------------------
        $display("\n--- Test: JR stall (EX hazard) ---");
        reset_inputs();
        id_jump_reg = 1'b1;
        id_rs_addr = 3'd1;
        ex_rd_addr = 3'd1;
        ex_reg_write = 1'b1;
        check_stall(1'b1, "JR stall when EX writes to rs");

        // -----------------------------------------------------------------
        // Test 18: JR stall when MEM has load to rs
        // JR r1 in ID, LW r1 result in MEM
        // -----------------------------------------------------------------
        $display("\n--- Test: JR stall (MEM load hazard) ---");
        reset_inputs();
        id_jump_reg = 1'b1;
        id_rs_addr = 3'd1;
        mem_rd_addr = 3'd1;
        mem_reg_write = 1'b1;
        mem_mem_to_reg = 1'b1;  // Load
        check_stall(1'b1, "JR stall when MEM has load to rs");

        // -----------------------------------------------------------------
        // Test 19: No stall during flush
        // When branch taken AND load-use, prioritize flush? Actually stall takes priority
        // -----------------------------------------------------------------
        $display("\n--- Test: Stall prevents flush ---");
        reset_inputs();
        ex_branch_taken = 1'b1;
        ex_rd_addr = 3'd1;
        ex_mem_read = 1'b1;
        ex_reg_write = 1'b1;
        id_rs_addr = 3'd1;
        // Should stall AND not flush (stall takes priority)
        check_stall(1'b1, "Stall active");
        check_flush(1'b0, "No flush during stall");

        // -----------------------------------------------------------------
        // Summary
        // -----------------------------------------------------------------
        $display("\n===========================================");
        $display("Test Summary: %0d passed, %0d failed", pass_count, fail_count);
        $display("===========================================");

        if (fail_count == 0) begin
            $display("ALL TESTS PASSED!");
        end else begin
            $display("SOME TESTS FAILED!");
        end

        #10;
        $finish;
    end

endmodule
