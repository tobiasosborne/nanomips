# Handoff - 2026-02-02 (Session 15)

## What Was Done
- **Verified bugfixes on FPGA hardware**: BNE and pc_plus_2 fixes confirmed working
- **Tested JAL/JR subroutine calls**: `led_cycle.asm` (R→G→B→W→off) works
- **Ran hazard unit tests**: 16/16 tests pass in simulation
- **Added debug outputs**: 16 GPIO pins expose internal signals for oscilloscope probing

## Debug Pin Map

| Pin | FPGA | Signal | Description |
|-----|------|--------|-------------|
| dbg_gpio[0] | 2 | clk_div | Clock ÷256 (~47kHz) |
| dbg_gpio[1] | 46 | PC[1] | Program counter bit 1 |
| dbg_gpio[2] | 47 | PC[2] | Program counter bit 2 |
| dbg_gpio[3] | 45 | PC[3] | Program counter bit 3 |
| dbg_gpio[4] | 48 | PC[4] | Program counter bit 4 |
| dbg_gpio[5] | 3 | PC[5] | Program counter bit 5 |
| dbg_gpio[6] | 4 | branch_taken | BEQ/BNE executed |
| dbg_gpio[7] | 44 | jump | J/JAL/JR executed |
| dbg_gpio[8] | 6 | mem_write | Store (SW/SB) |
| dbg_gpio[9] | 9 | mem_read | Load (LW/LB/LBU) |
| dbg_gpio[10] | 10 | reg_write | Register writeback |
| dbg_gpio[11] | 11 | stall | Pipeline stalled |
| dbg_gpio[12-15] | 12,13,18,19 | instr[15:12] | Opcode bits |

## Current State

**Phase 1 Nano MIPS is functionally complete on FPGA:**
- All 24 instructions working
- Hazard detection/forwarding working
- GPIO peripheral working
- Debug outputs for oscilloscope probing

## Next Steps

1. **UART peripheral**: Add serial communication for debugging
2. **Monitor program**: Simple command-line interface over UART
3. **Use oscilloscope**: Probe debug pins to observe execution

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
