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
