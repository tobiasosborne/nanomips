# Claude Instructions - Nano MIPS Project

## Project Overview

Building a 16-bit MIPS-inspired processor (Nano MIPS) targeting the Lattice iCE40UP5K FPGA (UPduino v3.1). This is Phase 1 of a multi-phase project that will eventually reach a 64-bit MIPS III implementation.

**Key Documents:**
- `nanomips-spec.md` - ISA specification (instruction encoding, pipeline, memory map)
- `nanomips-prd.docx` - Product requirements document
- `nanomips-implementation-plan.md` - Detailed implementation plan

**Tech Stack:**
- HDL: Verilog (Yosys/nextpnr compatible)
- Simulation: Icarus Verilog, Verilator
- Synthesis: Yosys → nextpnr-ice40 → IceStorm
- Assembler: Python
- Target: iCE40UP5K (5280 LCs, 32KB SPRAM, 2KB EBR)

## Issue Tracking

This project uses **bd** (beads) for issue tracking.

```bash
bd ready              # Find available work (unblocked issues)
bd show <id>          # View issue details and dependencies
bd update <id> --status in_progress  # Claim work
bd close <id>         # Complete work
bd list               # See all issues
bd status             # Overview of project state
```

## Workflow

### Starting a Session

1. Read `HANDOFF.md` for context from previous session
2. Run `bd ready` to find available work
3. Run `bd show <id>` on your target issue
4. Update issue status: `bd update <id> --status in_progress`

### During Development

- **RTL code** goes in `/rtl/core/`, `/rtl/mem/`, `/rtl/periph/`
- **Testbenches** go in `/tb/`
- **Assembly programs** go in `/sw/tests/` or `/sw/monitor/`
- **Tools/scripts** go in `/tools/`
- Follow coding standards in spec: Verilog-2005, one module per file, no latches

### Testing

```bash
make sim              # Run simulation tests
make synth            # Synthesize design
make test             # Run full test suite
```

## Landing the Plane (MANDATORY)

**Every session MUST end with these steps. No exceptions.**

### 1. Update HANDOFF.md

Write/update `HANDOFF.md` with:
```markdown
# Handoff - [Date]

## What Was Done
- [Completed work]

## Current State
- [What's working, what's not]
- [Any failing tests]

## Next Steps
- [Immediate next tasks]
- [Blocked issues and why]

## Open Questions
- [Decisions needed]
- [Technical uncertainties]
```

### 2. Update LEARNINGS.md

Append to `LEARNINGS.md` any discoveries:
```markdown
## [Date] - [Topic]
- [What was learned]
- [Gotchas encountered]
- [Patterns that worked]
```

### 3. File Issues for Remaining Work

```bash
bd create "Title" -d "Description of remaining work" -p 2
```

### 4. Update Issue Status

```bash
bd close <id>                           # If completed
bd update <id> -d "Progress notes..."   # If partially done
```

### 5. Commit and Push

```bash
git add -A
git commit -m "Description of changes

Co-Authored-By: Claude <noreply@anthropic.com>"
git push
```

### 6. Verify

```bash
git status        # Must show clean working tree
bd status         # Review open/blocked issues
```

## Architecture Quick Reference

### Pipeline Stages
```
IF → ID → EX → MEM → WB
```

### Key Files (when implemented)
```
/rtl/core/
  nanomips_core.v    # Top-level CPU
  stage_if.v         # Instruction Fetch
  stage_id.v         # Instruction Decode
  stage_ex.v         # Execute
  stage_mem.v        # Memory Access
  stage_wb.v         # Write Back
  control.v          # Control unit
  alu.v              # ALU
  regfile.v          # Register file
  hazard.v           # Hazard detection/forwarding

/rtl/mem/
  imem.v             # Instruction memory (EBR)
  dmem.v             # Data memory (SPRAM)
  membus.v           # Memory bus/decoder

/rtl/periph/
  uart.v             # UART controller
  gpio.v             # GPIO controller
```

### Memory Map
```
0x0000-0x07FF  Instruction memory (2KB)
0x1000-0x8FFF  Data memory (32KB)
0xF000-0xF00F  UART registers
0xF010-0xF01F  GPIO registers
```

### Instruction Formats
```
R-type: 0000 ddd sss ttt fff  (register ops)
I-type: oooo ddd sss iiiiii   (immediate ops)
J-type: 1111 x ttttttttttt    (jumps)
```

## Critical Rules

1. **Never skip HANDOFF.md** - Future sessions depend on it
2. **Always push** - Unpushed work is lost work
3. **Test before closing issues** - Run `make sim` at minimum
4. **One module per file** - Match filename to module name
5. **No latches** - Every `if` needs `else`, every `case` needs `default`
6. **Fill delay slots** - Branch/jump delay slots must be explicitly filled (NOP if needed)

## Common Commands

```bash
# Simulation
iverilog -o sim.vvp -I rtl tb/tb_module.v rtl/**/*.v
vvp sim.vvp

# View waveforms
gtkwave sim.vcd

# Synthesis
yosys -p "read_verilog rtl/*.v; synth_ice40 -top nanomips_top -json out.json"
nextpnr-ice40 --up5k --package sg48 --json out.json --pcf synth/upduino.pcf --asc out.asc
icepack out.asc out.bin

# Program FPGA
iceprog out.bin

# Assembler (when implemented)
python sw/asm/nmasm.py input.asm -o output.hex
```
