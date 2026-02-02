# Handoff - 2026-02-02 (Session 13)

## What Was Done
- **Found root cause of LED not working**: `$readmemh` doesn't work in Yosys synthesis for EBR initialization
- **Created `tools/hex2imem.py`**: Converts hex files to hardcoded Verilog IMEM module that Yosys can synthesize
- **Bottom-up debugging verified**:
  - Clock (SB_HFOSC) ✓
  - LED driver (SB_RGBA_DRV) ✓
  - GPIO module ✓
  - CPU sequential execution ✓
  - J (unconditional jump) ✓
  - BNE (branch not equal) ✓
- **Created test hierarchy** in `rtl/` and `sw/tests/`:
  - `test_led_direct.v` - Counter → LED (bypasses everything)
  - `test_gpio_direct.v` - Counter → GPIO → LED (bypasses CPU)
  - `test_cpu_hardcoded.v` - CPU with inline IMEM
  - Various assembly tests for isolating instruction bugs

## Current State

**Working on hardware:**
- Direct LED blink (no CPU) ✓
- GPIO direct write (no CPU) ✓
- CPU with hardcoded simple program (LUI, ADDI, SW, J done) ✓
- Individual J instruction ✓
- Individual BNE instruction ✓

**Not yet working:**
- Full led_cycle.asm (stays red after first color)
- Programs with delay loops that use BNE + later J

## Root Cause Found

**`$readmemh` doesn't work in Yosys for iCE40 EBR initialization.**

The original imem.v used:
```verilog
`ifdef IMEM_INIT_FILE
    $readmemh(`IMEM_INIT_FILE, mem);
`endif
```

This works in simulation but Yosys ignores it during synthesis. The IMEM ends up filled with zeros (NOPs).

**Solution**: Use `tools/hex2imem.py` to generate hardcoded Verilog:
```bash
python3 tools/hex2imem.py program.hex -o build/imem_init.v
```

Then synthesize with the generated file instead of `rtl/mem/imem.v`.

## Remaining Bug

When J and BNE work individually but programs with delay loops fail:
- `led_simple_loop.asm` stays red (has BNE delay + J main_loop)
- `led_cycle.asm` stays red (has JAL/JR + BNE delays)

Likely causes to investigate:
1. Register corruption during delay loops
2. Hazard unit issue with back-to-back branches
3. Pipeline timing issue with branch + jump combination
4. Branch offset calculation for backward branches in loops

## Next Steps

1. **Test delay-then-color**: `sw/tests/led_delay_then_green.asm` (created, not yet tested)
   - If green appears: BNE loop + sequential works, issue is with J after delay
   - If stays red: BNE loop somehow corrupts state

2. **Add debug signals**: Route PC, gpio_sel, etc. to spare GPIO pins for logic analyzer

3. **Simulation trace**: Run led_simple_loop in simulation, compare to hardware behavior

## Key Files Created This Session

- `tools/hex2imem.py` - Hex to hardcoded IMEM converter
- `rtl/test_led_direct.v` - Direct LED test (no CPU)
- `rtl/test_gpio_direct.v` - GPIO direct test (no CPU)
- `rtl/test_cpu_hardcoded.v` - CPU test with inline IMEM
- `sw/tests/led_simple_loop.asm` - LED cycle without JAL/JR
- `sw/tests/led_no_branch.asm` - Sequential only (no branches)
- `sw/tests/led_test_jump.asm` - J instruction test
- `sw/tests/led_test_bne.asm` - BNE instruction test
- `sw/tests/led_delay_then_green.asm` - Combined test (not yet run)
- `tb/tb_gpio_simple.v` - Full pipeline trace testbench

## Build Commands

```bash
# Assemble program
python3 sw/asm/nmasm.py sw/tests/program.asm -o build/program.hex -f vhex

# Convert to hardcoded IMEM
python3 tools/hex2imem.py build/program.hex -o build/imem_init.v

# Synthesize (use imem_init.v instead of imem.v)
yosys -q -p "read_verilog -I rtl build/imem_init.v rtl/nanomips_top.v rtl/core/*.v rtl/mem/dmem.v rtl/mem/membus.v rtl/periph/gpio.v; synth_ice40 -top nanomips_top -json build/nanomips_final.json"

# Place and route
nextpnr-ice40 -q --up5k --package sg48 --json build/nanomips_final.json --pcf synth/upduino.pcf --asc build/nanomips_final.asc --freq 12

# Generate bitstream and program
icepack build/nanomips_final.asc build/nanomips_final.bin
iceprog build/nanomips_final.bin
```

## Open Issues
- Delay loop + color change not working (needs more debugging)
- JAL/JR not tested in isolation yet
- Makefile not updated for new build flow
