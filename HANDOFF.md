# Handoff - 2026-02-01 (Session 2)

## What Was Done
- Installed FPGA toolchain (yosys, nextpnr-ice40, icestorm, iverilog, gtkwave)
- Completed **Project Setup** (mips-r0.1x-aid):
  - Created directory structure: rtl/{core,mem,periph}, tb, sw/{asm,monitor,tests}, synth, build
  - Created top-level Makefile with sim/synth/prog targets
  - Created UPduino v3.1 pin constraint file (synth/upduino.pcf)
  - Created ISA defines header (rtl/nanomips_defs.vh)
  - Verified toolchain with blink example (synthesis + simulation)
- Completed **Register File** (mips-r0.1x-8nf):
  - 8x16-bit register file with r0 hardwired to zero
  - Dual read ports, single write port, write-first forwarding
  - All 12 tests pass, synthesizes to 112 DFFs + 239 LUTs
- Completed **Instruction Memory** (mips-r0.1x-zac):
  - 2KB (1024x16) instruction memory using EBR
  - 1-cycle read latency, hex file initialization
  - Created tools/bin2hex.py conversion utility
  - All 8 tests pass

## Current State
- **3 issues closed**, 5 ready to work on
- Foundation modules complete: regfile.v, imem.v
- Toolchain verified and working

## Files Created
```
rtl/
  nanomips_defs.vh     # ISA constants, opcodes, memory map
  blink.v              # Toolchain test
  core/
    regfile.v          # 8x16 register file
  mem/
    imem.v             # 2KB instruction memory
synth/
  upduino.pcf          # UPduino v3.1 pin constraints
  blink.pcf            # Blink test constraints
tb/
  tb_regfile.v         # Register file tests (12 tests)
  tb_imem.v            # Instruction memory tests (8 tests)
  tb_counter.v         # Toolchain verification
  test_program.hex     # Test data
tools/
  bin2hex.py           # Binary to hex converter
Makefile               # Top-level build system
```

## Next Steps
Ready issues (pick any):
1. `mips-r0.1x-9c7` - PC Unit & Instruction Fetch Stage
2. `mips-r0.1x-09p` - Data Memory (SPRAM)
3. `mips-r0.1x-9o9` - UART Peripheral
4. `mips-r0.1x-e2u` - Nano MIPS Assembler
5. `mips-r0.1x-3k9` - GPIO & RGB LED Peripherals

Recommended order: Data Memory → IF Stage → ID Stage (follows pipeline flow)

## Commands
```bash
bd ready                    # See available work
make test-regfile           # Run register file tests
make sim                    # Run all simulation tests
```
