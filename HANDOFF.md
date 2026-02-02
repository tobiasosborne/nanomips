# Handoff - 2026-02-02 (Session 15)

## What Was Done
- **Verified bugfixes on FPGA hardware**: Both BNE and pc_plus_2 fixes confirmed working
- **Tested RGB cycle program**: R→G→B cycling with BNE delay loops works correctly
- **Tested JAL/JR subroutine calls**: `led_cycle.asm` (R→G→B→W→off) works on hardware
- **Ran hazard unit tests**: 16/16 tests pass in simulation

## Hardware Test Results

### RGB Cycle Test (`led_rgb_cycle_debug.asm`)
- Red, Green, Blue cycling with ~0.3s delays
- Confirms BNE loops execute correctly
- Confirms branch targets calculated correctly (pc_plus_2 fix working)

### JAL/JR Test (`led_cycle.asm`)
- R→G→B→W→off cycling using subroutine calls
- `JAL delay` / `JR r7` pattern works correctly
- Link register (r7) saves return address properly

### Simulation Tests
- `tb_core_hazard.v`: 16/16 tests pass
  - EX→EX forwarding
  - MEM→EX forwarding
  - Load-use stalls
  - Dependency chains
  - r0 handling

## Current State

**Fully working on FPGA**:
- All arithmetic/logic instructions (ADD, SUB, AND, OR, XOR, SLT, SLTU)
- All immediate instructions (ADDI, ANDI, ORI, XORI, SLTI, SLTIU, LUI)
- Memory operations (LW, SW, LB, LBU, SB)
- Branches (BEQ, BNE) with correct comparison and targets
- Jumps (J, JAL, JR)
- GPIO peripheral (LED control)
- Hazard detection and forwarding

**Phase 1 Nano MIPS is functionally complete.**

## Next Steps

1. **UART peripheral**: Add serial communication for debugging
2. **Monitor program**: Simple command-line interface over UART
3. **More comprehensive ISA tests**: Automated test runner
4. **Documentation**: Update spec with implementation notes

## Build Commands

```bash
# Quick build and program flow
python3 sw/asm/nmasm.py sw/tests/led_cycle.asm -o build/program.hex -f vhex
python3 tools/hex2imem.py build/program.hex -o build/imem_init.v
yosys -q -p "read_verilog -I rtl build/imem_init.v rtl/nanomips_top.v rtl/core/*.v rtl/mem/dmem.v rtl/mem/membus.v rtl/periph/gpio.v; synth_ice40 -top nanomips_top -json build/nanomips_final.json"
nextpnr-ice40 -q --up5k --package sg48 --json build/nanomips_final.json --pcf synth/upduino.pcf --asc build/nanomips_final.asc --freq 12
icepack build/nanomips_final.asc build/nanomips_final.bin
iceprog build/nanomips_final.bin
```

## Test Programs

| Program | Purpose | Status |
|---------|---------|--------|
| `led_rgb_cycle_debug.asm` | R→G→B with BNE delays | ✓ Working |
| `led_cycle.asm` | R→G→B→W→off with JAL/JR | ✓ Working |
| `led_delay_then_green.asm` | Quick BNE test | ✓ Working |
