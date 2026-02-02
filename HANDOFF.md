# Handoff - 2026-02-02 (Session 14)

## What Was Done
- **Fixed BNE comparison register bug**: BEQ/BNE were comparing rs vs rt (bits[5:3]) instead of rs vs rd (bits[11:9])
- **Fixed pc_plus_2 timing bug**: Branch target calculation was off by 2 due to IMEM latency mismatch
- Both fixes in commit 58f675d

## Bug Details

### Bug 1: BNE Comparing Wrong Registers
**Location**: `rtl/core/stage_id.v`

The I-type format for BEQ/BNE is `oooo ddd sss iiiiii`:
- rs = bits[8:6] (sss field)
- rd = bits[11:9] (ddd field) - the second comparison register
- imm6 = bits[5:0] (includes what would be rt in R-type)

The code was reading `rt_field` (bits[5:3]) as the second operand, but for BEQ/BNE it should be `rd_field` (bits[11:9]).

**Fix**: Added `is_branch` detection and use `rd_field` for branches like we do for stores.

### Bug 2: pc_plus_2 Timing Mismatch
**Location**: `rtl/core/stage_if.v`

IMEM has 1-cycle read latency:
- Cycle N: PC=X, IMEM starts reading from X
- Cycle N+1: IMEM outputs instruction from X, but PC is now X+2

When IF/ID register captures, it was using current `pc_plus_2 = PC + 2 = X+4`, but instruction is from X, so we need X+2.

**Fix**: Added `pc_plus_2_delayed` register to delay pc_plus_2 by 1 cycle to match IMEM latency.

## Current State

**Working in simulation**:
- BNE/BEQ loops now work correctly
- `led_delay_then_green.asm` passes (shows red, delays, shows green)
- Branch targets are now calculated correctly

**Not yet tested on hardware**:
- Need to synthesize with hardcoded IMEM and test on FPGA

## Next Steps

1. **Synthesize and test on FPGA**: Use the new build flow with `hex2imem.py`
2. **Test led_simple_loop.asm**: Has longer delay (LUI r2, 4 = 4096 iterations) but should work now
3. **Test led_cycle.asm**: Full color cycling with JAL/JR
4. **Run full ISA test suite**: Verify no regressions from the fixes

## Build Commands

```bash
# Assemble
python3 sw/asm/nmasm.py sw/tests/led_delay_then_green.asm -o build/program.hex -f vhex

# Convert to hardcoded IMEM
python3 tools/hex2imem.py build/program.hex -o build/imem_init.v

# Synthesize
yosys -q -p "read_verilog -I rtl build/imem_init.v rtl/nanomips_top.v rtl/core/*.v rtl/mem/dmem.v rtl/mem/membus.v rtl/periph/gpio.v; synth_ice40 -top nanomips_top -json build/nanomips_final.json"

# Place and route
nextpnr-ice40 -q --up5k --package sg48 --json build/nanomips_final.json --pcf synth/upduino.pcf --asc build/nanomips_final.asc --freq 12

# Generate bitstream and program
icepack build/nanomips_final.asc build/nanomips_final.bin
iceprog build/nanomips_final.bin
```

## Open Issues
- JAL/JR not tested in isolation yet
- Full test suite not run after fixes
