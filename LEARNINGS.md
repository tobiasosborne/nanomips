# Nano MIPS Project Learnings

## 2026-02-01 - Project Setup

### Beads Issue Tracker
- `bd init` creates `.beads/beads.db` and `AGENTS.md`
- Issue IDs are prefixed with project name: `mips-r0.1x-xxx`
- Dependency syntax: `bd dep add <issue> <depends-on>` (positional args, not flags)
- `bd ready` shows unblocked issues; `bd status` shows overview

### Nano MIPS Architecture Decisions
- 16-bit data/instruction width (vs 32-bit MIPS I)
- Only 8 registers (vs 32 in MIPS) - r0 hardwired to zero
- 24 instructions total - minimal but Turing complete
- Delayed branches (1 slot) - matches classic MIPS
- Harvard architecture during execution (separate I/D memory)
- Little-endian byte ordering

### iCE40UP5K Resources
- 5280 LCs - budget ~1500 for core, ~300 for peripherals
- 4 SPRAM blocks (32KB total) - used for data memory
- 30 EBR blocks (15Kbit total) - used for 2KB instruction memory
- 12 MHz oscillator on UPduino v3.1

### Hazard Handling Strategy
- Full forwarding from EX/MEM and MEM/WB stages
- Single-cycle stall for load-use hazards
- Branch resolved in EX stage (delay slot handles the bubble)
- JR may need extra stalls if source register not ready

## 2026-02-01 - Implementation Session 1

### Verilog Testbench Patterns
- Use `@(negedge clk)` to set values before `@(posedge clk)` sampling - gives setup time
- Back-to-back writes need timing care: set values, wait for edge, don't assume same-delta timing
- Integer loop variables must be declared outside `initial` blocks in Verilog-2001

### Register File Design
- Write-first forwarding: if reading same register being written, return write data
- r0 not stored (saves 16 FFs) - just return 0 on read, ignore writes
- 7 registers × 16 bits = 112 DFFs as expected

### Instruction Memory
- Use `$readmemh` for hex file initialization
- Pass `-DIMEM_INIT_FILE=\"path.hex\"` on iverilog command line
- Word-addressed: addr[10:1] selects word, addr[0] ignored

### Toolchain
- Ubuntu packages: yosys, nextpnr-ice40, fpga-icestorm, iverilog, gtkwave
- UPduino v3.1 uses internal oscillator (SB_HFOSC) - no external clock pin
- RGB LED uses SB_RGBA_DRV primitive with current limiting

### WSL2 FPGA Programming (UPduino v3.1)
USB devices don't pass through to WSL2 by default. Required steps:

1. **Windows side (PowerShell Admin):**
   ```powershell
   winget install usbipd              # Install once
   usbipd list                        # Find BUSID (e.g., 1-3)
   usbipd bind --busid <BUSID>        # Bind device
   usbipd attach --wsl --busid <BUSID> # Attach to WSL
   ```

2. **WSL side - unbind kernel driver:**
   ```bash
   sudo sh -c 'echo 1-1:1.0 > /sys/bus/usb/drivers/ftdi_sio/unbind'
   ```
   The ftdi_sio driver grabs the device and blocks libftdi access.

3. **Program:**
   ```bash
   iceprog build/blink.bin
   ```

- UPduino v3.1 USB IDs: 0403:6014 (FTDI FT232H)
- Device appears at `/dev/ttyUSB0` but iceprog needs raw USB access
- Must unbind driver EVERY time after reattaching USB

## 2026-02-01 - Execute Stage Implementation

### ALU Design Notes
- SLT/SLTU require careful signed vs unsigned comparison: use `$signed()` cast
- LUI in Nano MIPS shifts by 10 bits (not 16 like MIPS32) since imm6 only has 6 bits
- Zero flag computed from result, used for branch comparisons

### Forwarding Mux Design
- Three sources per operand: register file, EX/MEM forward, MEM/WB forward
- Forwarding select comes from hazard unit (to be implemented)
- Store data also needs forwarding (rt value for SW/SB)

### Branch Resolution
- Branch target = PC + 2 + offset (offset already sign-extended in ID stage)
- Branch comparison uses forwarded values, not raw register values
- JAL: result becomes PC+2 (return address), not ALU output

### Hardware Test Pattern
- Use combinational test vector lookup (case statement) indexed by slow counter
- Compare ALU result to expected value for pass/fail indication
- RGB LED color coding by operation type makes it easy to visually verify cycling
- ~0.7s per test case (div[22:20]) gives enough time to see each color

## 2026-02-01 - Memory Stage Implementation

### MEM Stage Design
- MEM stage is mostly combinational - no clock needed for address decoding or byte handling
- Address decoder outputs region signals (region_dmem, region_uart, region_gpio) for I/O routing
- DMEM address calculation: subtract base address (0x1000) to get DMEM-relative address

### Byte Handling (Little-Endian)
- Use addr[0] to select which byte within a word
- For byte stores: replicate low byte to both positions, let byte_en mask the unwanted one
- For byte loads: extract byte first, then sign/zero extend
- Sign extension: `{{8{byte[7]}}, byte}` - replicate MSB
- Zero extension: `{8'h00, byte}` - pad with zeros

### DMEM Interface
- Byte enables [1:0] map to [high:low] bytes: byte_en[1]=bits[15:8], byte_en[0]=bits[7:0]
- SPRAM uses MASKWREN which controls nibbles, wrapper converts byte_en to nibble enables
- 1-cycle read latency - data available on next clock edge after address presented

### WB Stage Simplicity
- WB stage is trivially simple: just a single mux selecting ALU result or memory data
- Only 16 LUTs - the `mem_to_reg` signal controls the selection
- No pipeline register after WB - writes directly to register file

## 2026-02-01 - Hardware Memory Test

### SPRAM Hardware Verification
- SB_SPRAM256KA works correctly with byte masking via MASKWREN
- Word and byte operations verified on actual hardware
- Sign extension (LB) and zero extension (LBU) both working

### Hardware Test State Machine Pattern
- Use tick signal from slow counter to advance state machine
- Each state does one operation (write, read, check)
- Capture results in registers, compare in next state
- LED color indicates which test categories pass/fail

## Architecture Diagram (Session 6 - All 5 Stages Complete)

```
┌─────────────────────────────────────────────────────────────────────────────────────────────┐
│                           NANO MIPS 5-STAGE PIPELINE                                        │
└─────────────────────────────────────────────────────────────────────────────────────────────┘

┌───────────┐   ┌───────────┐   ┌───────────┐   ┌───────────┐   ┌───────────┐   ┌───────────┐
│    IF     │──▶│  IF/ID    │──▶│    ID     │──▶│  ID/EX    │──▶│    EX     │──▶│  EX/MEM   │──┐
│ stage_if  │   │  16 DFFs  │   │ stage_id  │   │ 103 DFFs  │   │ stage_ex  │   │  41 DFFs  │  │
│  50 LUTs  │   └───────────┘   │ 277 LUTs  │   └───────────┘   │ 314 LUTs  │   └───────────┘  │
└─────┬─────┘                   └─────┬─────┘                   └─────┬─────┘                  │
      │                               │                               │                        │
      ▼                               ▼                               ▼                        │
┌───────────┐                   ┌───────────┐                   ┌───────────┐                  │
│   IMEM    │                   │  REGFILE  │◀──────────────────│    ALU    │                  │
│  EBR 2KB  │                   │ 112 DFFs  │    (writeback)    │ 172 LUTs  │                  │
└───────────┘                   └───────────┘                   └───────────┘                  │
                                      ▲                                                        │
┌──────────────────────────────────────────────────────────────────────────────────────────────┘
│
│   ┌───────────┐   ┌───────────┐   ┌───────────┐
└──▶│    MEM    │──▶│  MEM/WB   │──▶│    WB     │──▶ wb_data ──▶ REGFILE
    │ stage_mem │   │  37 DFFs  │   │ stage_wb  │
    │  66 LUTs  │   └───────────┘   │  16 LUTs  │
    └─────┬─────┘                   └───────────┘
          │
          ▼
    ┌───────────┐
    │   DMEM    │
    │SPRAM 32KB │
    └───────────┘

MEMORY MAP                          ALU OPERATIONS
─────────────────────               ──────────────────────────
0x0000-0x07FF  IMEM (2KB)           0000 ADD    0100 XOR
0x1000-0x8FFF  DMEM (32KB)          0001 SUB    0101 SLT
0xF000-0xF00F  UART (TBD)           0010 AND    0110 SLTU
0xF010-0xF01F  GPIO (TBD)           0011 OR     0111 LUI

RESOURCE USAGE: ~890 LUTs, ~309 DFFs (~17% of iCE40UP5K)
```

### Key Data Paths
- **IF**: PC → IMEM → instruction
- **ID**: instruction decode, register read, immediate extend
- **EX**: ALU operation, branch resolution, forwarding muxes
- **MEM**: DMEM access, byte selection, sign/zero extension
- **WB**: result mux (ALU vs memory) → regfile write

### Still Needed for Full CPU
- Hazard unit (drives fwd_a_sel, fwd_b_sel, stall signals)
- Pipeline integration (nanomips_core.v wiring all stages)
- UART and GPIO peripherals

## 2026-02-02 - Memory Bus Implementation

### Memory Bus Design
- Address decoder uses simple comparison logic: `addr >= base && addr <= end`
- Read mux is priority-encoded (DMEM, then UART, then GPIO, else 0)
- Unmapped addresses return 0x0000 on read, writes are silently ignored
- Device address extraction: DMEM subtracts base (0x1000), UART/GPIO use addr[3:0]

### Interface Design Patterns
- Device selects (dmem_sel, uart_sel, gpio_sel) exposed for external use
- Separate read/write enables per device (e.g., uart_re, uart_we)
- Data and address signals pass through to all devices; enables control access
- Byte enables pass through unchanged (devices handle byte masking)

## 2026-02-02 - Pipeline Integration

### Top-Level Core Wiring
- `nanomips_core.v` instantiates all 5 stages and 4 pipeline registers
- Signal naming: prefix indicates source stage (e.g., id_rs_val, ex_alu_result, mem_data)
- Wire-only connections between stages - no logic in top-level except PC select mux

### PC Selection Logic
- Priority-encoded mux: branch_taken > jump > jump_reg > sequential
- Branch target comes from EX stage (resolved there)
- Jump target comes from ID stage (extracted from instruction)
- JR target comes from ID stage (register value)

### Hazard Unit Stubs
- Without hazard unit, use simple stubs: fwd_a_sel=2'b00, fwd_b_sel=2'b00, stall=0, flush=0
- Programs must use NOP padding to avoid RAW hazards
- 4 NOPs between dependent instructions ensures register is written before next read
- Hazard unit will implement: EX/MEM forwarding, MEM/WB forwarding, load-use stall

### Pipeline Timing Analysis
- Instruction enters IF at cycle N, completes WB at cycle N+4
- For ADD r3, r1, r2 after ADDI r1 and ADDI r2:
  - Without forwarding, ADD reads from regfile in ID stage
  - At that point, ADDI r1 may still be in MEM, ADDI r2 in EX
  - Neither result is written yet -> ADD reads stale/undefined values
- NOP padding solution: 4 NOPs gives 4 cycle gap, ensuring WB completes

### Testbench Patterns for Core Testing
- Use hierarchical access to read register file: `dut.u_stage_id.u_regfile.regs[n]`
- r0 reads as 0 (hardwired), r1-r7 stored in array
- Unwritten registers show 'x' in simulation (undefined)
- Test hex files: use $readmemh with -DIMEM_INIT_FILE on command line

## 2026-02-02 - Nano MIPS Assembler (nmasm.py)

### Two-Pass Assembly Architecture
- **Pass 1**: Collect labels and symbols, calculate instruction sizes, process directives
- **Pass 2**: Expand pseudo-instructions, encode real instructions, resolve label references
- Forward references work because labels are resolved before encoding in pass 2

### Lexer Design
- Strip leading whitespace BEFORE checking for labels (fixed bug where indented labels failed)
- Handle comma-separated operands, preserving parentheses for memory operand syntax
- Case-insensitive for mnemonics, directives, and register names
- Support both `;` and `#` comment styles

### Instruction Encoding Notes
- R-type: `0000 ddd sss ttt fff` - all fields are 3 bits
- I-type: `oooo ddd sss iiiiii` - 4-bit opcode, 6-bit immediate
- J-type: `1111 L ttttttttttt` - Link bit + 11-bit target
- BEQ/BNE operand order: `BEQ rs, rd, offset` (swapped from typical MIPS)
- LUI: immediate goes to bits[15:10], not the typical upper 16

### Branch Offset Calculation
- Branch offset is relative to PC+2 (the delay slot instruction)
- Offset is in words (multiply by 2 for byte address)
- Formula: `offset = (target_addr - (branch_addr + 2)) / 2`
- Range: -32 to +31 words (-64 to +62 bytes)

### Jump Target Calculation
- J/JAL target: `{ PC[15:12], target11, 1'b0 }`
- Target must be in same 4KB region as delay slot instruction
- Extract 11-bit field: `target11 = (target_addr >> 1) & 0x7FF`

### Pseudo-Instruction Expansions
- LI expands to LUI + ORI (limited to values with bits[9:6] = 0)
- PUSH: ADDI sp, sp, -2 then SW rd, 0(sp)
- POP: LW rd, 0(sp) then ADDI sp, sp, 2
- B: BEQ r0, r0, offset (unconditional branch)
- BGT/BLT/BGE/BLE: SLT + conditional BNE/BEQ

### Output Format Notes
- Intel HEX: Each record for 2-byte word, little-endian byte order
- Verilog hex: One word per line, ready for $readmemh
- Binary: Raw bytes, little-endian word order

## 2026-02-02 - Hazard Detection & Forwarding Unit

### Forwarding Logic Design
- **EX Hazard Priority**: When both EX/MEM and MEM/WB have data for same register, EX/MEM wins (more recent)
- **Load Special Case**: Can't forward from EX/MEM for loads (data not available until after MEM stage)
- **r0 Exception**: Must check both source and destination are not r0 before forwarding
- Forwarding select encoding: 00=regfile, 01=EX/MEM, 10=MEM/WB

### Stall Generation
- Load-use stall: Check `ex_mem_read` AND destination matches ID source registers
- JR stall: JR computes target in ID stage, can't use EX-stage forwarding
- Stall signals: `stall_pc`, `stall_if_id` (hold values), `flush_id_ex` (insert bubble)
- When stalling, don't flush IF/ID (would lose the instruction waiting)

### Control Hazard Handling
- Branch resolved in EX stage - delay slot handles the bubble naturally
- Flush IF/ID when branch taken to kill instruction after delay slot
- J/JAL don't need flush - delay slot architecture handles it

### Testbench Patterns for Hazard Testing
- Standalone hazard unit test: Drive inputs directly, check combinational outputs
- Integrated test: Use inline instruction memory, verify register values after execution
- Chain of dependencies test: r1->r2->r3->r4 verifies forwarding chain works
- r0 test: Write to r0 then read - verifies r0 always returns 0 (no forwarding)

### Signal Naming Conventions
- `id_*`: Signals from ID stage (before ID/EX register)
- `ex_*`: Signals from ID/EX register (in EX stage)
- `mem_*`: Signals from EX/MEM register (in MEM stage)
- `wb_*`: Signals from MEM/WB register (in WB stage)

### Common Pitfalls
- Forgetting r0 checks: Must check both `rd != 0` AND `rs/rt != 0`
- Load forwarding: Loads in MEM stage can forward from MEM/WB (via `mem_mem_to_reg`)
- Stall vs flush priority: Stall takes priority over flush to avoid losing instructions

## 2026-02-02 - ISA Instruction Test Suite

### Test Design Patterns
- **NOP Padding**: 4 NOPs between dependent instructions when testing without hazard unit
- **Memory Results**: Store test results at 0x1000+ for verification
- **Branch Delay Slots**: Always fill with NOP (or useful instruction if possible)
- **Infinite Loop**: End tests with `J done / NOP` pattern for clean termination

### Immediate Value Constraints
- ADDI, SLTI, SLTIU: 6-bit signed immediate [-32, +31]
- ANDI, ORI, XORI: 6-bit unsigned immediate [0, 63]
- LUI: 6-bit immediate placed in bits[15:10], value range [0, 63]
- Branch offset: 6-bit signed word offset [-32, +31 words]
- Memory offset: 6-bit signed byte offset [-32, +31 bytes]

### Test Coverage Strategy
- **Branch tests split**: Separate "taken" and "not taken" test files for clarity
- **Multiple sub-tests**: Each test file contains 3-5 sub-tests at different scenarios
- **Edge cases**: Test extreme values (0, -1, max positive, max negative)
- **Sign handling**: Test signed vs unsigned differences explicitly

### Assembly Gotchas Discovered
- Values like 42, 55, 66, 77, 88, 99 are OUT OF RANGE for ADDI (max is 31)
- Must use LUI+ORI to construct larger values (e.g., 0x1000 = LUI 4)
- ORI uses zero-extension, so max immediate value loadable is 63
- To load larger values: LUI for upper bits, ORI for lower 6 bits

### Test Verification Approaches
1. **Register inspection**: Use hierarchical access in testbench
2. **Memory inspection**: Read DMEM at 0x1000+ after test runs
3. **Waveform analysis**: Use gtkwave to view VCD file
4. **Expected value comparison**: Tests store known values for comparison

## 2026-02-02 - FPGA Top-Level & LED Debugging

### ALU LUI Bug
- **Problem**: ID stage pre-computes LUI as `{imm6, 10'b0}` (e.g., 60 becomes 0xF000)
- **Bug**: ALU then did `{b[5:0], 10'b0}` which extracts the LOW bits of 0xF000 → 0
- **Fix**: ALU LUI case should just pass through `b` since ID already computed the value
- **Lesson**: When immediate extension is done in ID stage, ALU should not re-process it

### Peripheral Address Routing
- **Problem**: Core's stage_mem output 15-bit DMEM-relative address, but GPIO is at 0xF014
- **Fix**: Changed dmem_addr to 16-bit full address for peripheral routing
- **Also**: Changed dmem_we/dmem_en to activate for ANY memory write, not just DMEM region
- **Lesson**: For memory-mapped I/O, top-level needs full address to route to correct device

### Store Data Forwarding Issue (Unresolved)
- **Symptom**: SW instruction stores undefined value (gpio_wdata=xxxx in simulation)
- **Cause**: SW reads rt in ID stage, but producing instruction hasn't written back yet
- **Expected**: Hazard unit should set fwd_b_sel to forward from EX/MEM or MEM/WB
- **Debug**: Need to trace fwd_b_sel and verify hazard detection for store data
- **Note**: The hazard unit tests pass, but may not cover this specific case

### FPGA Programming (UPduino v3.1)
- nextpnr-ice40 doesn't support `set_io -pullup` syntax in PCF files
- Synthesis chain: yosys → nextpnr-ice40 → icepack → iceprog
- `cdone: high` after programming indicates success
- If LED still doesn't work after successful program, issue is in RTL not toolchain

## 2026-02-02 - Store Instruction Bug Fix

### I-type Store Register Encoding
- **Critical insight**: For SW/SB, the data register is in the `rd` field (bits[11:9]), NOT `rt` field (bits[5:3])
- I-type encoding: `oooo ddd sss iiiiii` where `ddd` is data source for stores
- This is because the I-type format uses `ddd` for the "destination" but for stores it's the source
- The `imm6` field (bits[5:0]) includes what would be `rt` in R-type, but for I-type it's just immediate

### Decoder Must Handle Instruction Types
- stage_id must detect store instructions and select correct register field
- `id_rt_addr` should be:
  - `rd_field` (bits[11:9]) for SW, SB
  - `rt_field` (bits[5:3]) for R-type and other I-type ops
- Same applies to the regfile read port - must read from correct register

### Testing Gap
- The hazard unit testbench had no store forwarding tests
- This allowed the bug to go undetected despite 43 tests passing
- Always test memory operations with actual store data verification

### Fix Applied But LED Still Off
- Store register fix was necessary but not sufficient
- Multiple bugs may exist in the store-to-GPIO path
- Simulation tests pass but hardware doesn't work = integration issue
- Next debug: trace full path from SW instruction to gpio_out pins

## 2026-02-02 - FPGA Synthesis Bug Hunting

### IMEM Initialization for FPGA
- **Critical**: `$readmemh` in Verilog `initial` blocks requires `-D` define during synthesis
- Yosys command must include: `-DIMEM_INIT_FILE=\"path/to/file.hex\"`
- Without this, IMEM contains only zeros (NOPs) and CPU does nothing
- The hex file existing is not enough - it must be passed to the synthesis tool

### Power-On Reset for iCE40
- iCE40 pins without external pullup can float (often low)
- If rst_n floats low, CPU stays in permanent reset
- Solution: Add internal POR counter that releases reset after N cycles
- Pattern:
```verilog
reg [7:0] por_count = 8'd0;
wire por_done = por_count[7];
always @(posedge clk) if (!por_done) por_count <= por_count + 1;
wire rst_n_combined = rst_n && por_done;
```

### Simulation vs Hardware Debugging
- When simulation passes but hardware fails, likely causes:
  1. Memory/ROM not initialized in bitstream
  2. Clock not running (oscillator config)
  3. Reset stuck (floating pins)
  4. Synthesis optimization removing "unused" logic
  5. Pin mapping errors in PCF
- Debug approach: bypass complex logic, test primitives directly first

### Yosys/nextpnr Notes
- `iverilog -t null` lint doesn't know iCE40 primitives (SB_HFOSC, SB_RGBA_DRV)
- These are only available during actual iCE40 synthesis
- Lint errors for these primitives can be ignored

## 2026-02-02 - $readmemh Doesn't Work in Yosys (Session 13)

### The Root Cause
- **`$readmemh` in initial blocks does NOT work for Yosys EBR synthesis**
- Even with `-DIMEM_INIT_FILE="file.hex"` passed to Yosys, the memory is NOT initialized
- The synthesized IMEM contains all zeros (NOPs)
- This is why simulation worked but hardware didn't - simulation honors $readmemh

### The Solution
Created `tools/hex2imem.py` to convert hex files to hardcoded Verilog:
```bash
python3 tools/hex2imem.py program.hex -o build/imem_init.v
```

The generated module uses a case statement instead of $readmemh:
```verilog
always @(posedge clk) begin
    if (en) begin
        case (addr[10:1])
            10'd0: data <= 16'h723C;  // LUI r1, 60
            10'd1: data <= 16'h1407;  // ADDI r2, r0, 7
            // ...
            default: data <= 16'h0000;
        endcase
    end
end
```

Yosys synthesizes this correctly into EBR with initialized contents.

### Bottom-Up Hardware Debugging Strategy
When simulation passes but hardware fails, test from simplest to complex:

1. **Level 0 - Bypass everything**: Counter → LED directly (test clock + LED driver)
2. **Level 1 - Bypass CPU**: Counter → GPIO → LED (test GPIO module)
3. **Level 2 - Hardcoded IMEM**: CPU with inline instructions (test CPU without $readmemh)
4. **Level 3 - Individual instructions**: Test J, BNE, JAL, JR separately
5. **Level 4 - Combinations**: Test instruction sequences that fail

This isolates exactly where the problem is, layer by layer.

### Test Files Created for Hardware Debugging
- `rtl/test_led_direct.v` - Pure counter to LED (no CPU, no GPIO)
- `rtl/test_gpio_direct.v` - Counter writes to GPIO module directly
- `rtl/test_cpu_hardcoded.v` - CPU with case-statement IMEM
- `sw/tests/led_no_branch.asm` - Sequential only (no J, no BNE)
- `sw/tests/led_test_jump.asm` - Tests J instruction alone
- `sw/tests/led_test_bne.asm` - Tests BNE instruction alone

### Verified Working on Hardware
- SB_HFOSC (12 MHz internal oscillator) ✓
- SB_RGBA_DRV (RGB LED driver primitive) ✓
- GPIO module (write path) ✓
- CPU sequential execution (LUI, ADDI, SW, NOP) ✓
- J (unconditional jump) ✓
- BNE (branch not equal) ✓

### Still Investigating
- Programs with BNE delay loops followed by more code
- JAL/JR (subroutine calls) - not yet tested in isolation
- The led_cycle.asm program stays on first color (red)

## 2026-02-02 - BNE/BEQ Register Bug (Session 14)

### The Bug
BEQ/BNE were comparing rs vs rt (bits[5:3]) instead of rs vs rd (bits[11:9]).

### Why It's Wrong
I-type format for BEQ/BNE: `oooo ddd sss iiiiii`
- rs = bits[8:6] (sss) - first comparison register
- rd = bits[11:9] (ddd) - second comparison register
- imm6 = bits[5:0] - includes offset, NOT a register!

The assembler syntax `BNE rs, rd, offset` maps to encoding where:
- rs goes into sss field (bits[8:6])
- rd goes into ddd field (bits[11:9])

But stage_id.v was reading rt_field (bits[5:3]) which is part of imm6!

### The Fix
```verilog
wire is_branch = (opcode == `OP_BEQ) || (opcode == `OP_BNE);
assign id_rt_addr = (is_store || is_branch) ? rd_field : rt_field;
```

### Lesson
BEQ/BNE are I-type instructions with NO rt field - the second comparison operand is in rd.

## 2026-02-02 - pc_plus_2 Timing Bug (Session 14)

### The Bug
Branch targets were off by 2 bytes because pc_plus_2 wasn't synchronized with IMEM latency.

### Why It's Wrong
IMEM has 1-cycle read latency:
- Cycle N: PC=X, IMEM latches address X
- Cycle N+1: IMEM outputs instruction from X, but PC is now X+2

When IF/ID captures:
- if_instr = instruction from X ✓
- if_pc_plus_2 = PC + 2 = X+4 ✗ (should be X+2 for instruction from X)

Branch target = ex_pc_plus_2 + offset, so if pc_plus_2 is 2 too large, branch goes to wrong address.

### The Fix
Add register to delay pc_plus_2 by 1 cycle:
```verilog
reg [15:0] pc_plus_2_delayed;
always @(posedge clk) pc_plus_2_delayed <= pc_plus_2;
assign if_pc_plus_2 = pc_plus_2_delayed;
```

### Lesson
Any signal that accompanies the instruction must match the IMEM latency. If IMEM has N cycles latency, delay accompanying signals by N cycles.

## 2026-02-02 - Hardware Verification (Session 15)

### FPGA Test Methodology
- Use visible delay loops (32768+ iterations) to see individual colors
- Very short delays (3 iterations) appear instant - can't verify loop behavior
- RGB LED color mapping: bit0=Red, bit1=Green, bit2=Blue
- Mixed colors: R+G=Yellow, R+B=Magenta, G+B=Cyan, R+G+B=White

### JAL/JR Verification
- `led_cycle.asm` uses JAL for delay subroutine, JR r7 for return
- Link register (r7) correctly stores PC+2 (return address)
- Nested delay loops (outer+inner) work correctly with forwarding

### Phase 1 Complete Checklist
All Nano MIPS features verified on hardware:
- ✓ R-type: ADD, SUB, AND, OR, XOR, SLT, SLTU
- ✓ I-type: ADDI, ANDI, ORI, XORI, SLTI, SLTIU, LUI
- ✓ Memory: LW, SW, LB, LBU, SB
- ✓ Branch: BEQ, BNE (with correct register comparison)
- ✓ Jump: J, JAL, JR
- ✓ Hazards: Forwarding from EX/MEM and MEM/WB, load-use stalls
- ✓ GPIO: Output to RGB LED

### Adding Debug Outputs for Oscilloscope
- Add debug ports to core module exposing internal signals (PC, branch_taken, mem_write, etc.)
- Wire debug signals to GPIO pins in top-level
- Use clock divider for scope trigger (12MHz too fast for most scopes)
- Expose PC bits to see instruction sequence patterns
- Expose control signals (branch, jump, stall) to see pipeline behavior
- Opcode bits (instr[15:12]) help identify instruction types on scope
