# Handoff - 2026-02-02 (Session 12)

## What Was Done
- **Fixed IMEM initialization bug**: Makefile now passes `-DIMEM_INIT_FILE` to Yosys during synthesis
- **Added power-on reset**: 128-cycle POR counter in nanomips_top.v handles floating rst_n pin
- **Verified build chain**: Synthesis, PnR, bitstream generation all succeed
- **Programmed FPGA**: cdone: high, VERIFY OK

## Current State - LED STILL NOT WORKING

**Verified working:**
- IMEM now loaded with led_cycle.hex in bitstream (confirmed in synth log)
- Power-on reset added (no longer depends on external rst_n)
- All simulation tests still pass
- FPGA programs successfully

**Still broken:**
- LED stays off on hardware
- The two bugs we fixed (IMEM init, POR) were real but not the root cause

## Bugs Fixed This Session

### 1. IMEM Not Initialized (Makefile)
```makefile
# Before: no IMEM_INIT_FILE passed
# After:
PROGRAM ?= $(BUILD_DIR)/led_cycle.hex
$(YOSYS) -p "read_verilog -DIMEM_INIT_FILE=\"$(PROGRAM)\" ..."
```

### 2. Floating Reset Pin (nanomips_top.v)
```verilog
// Added 8-bit power-on reset counter
reg [7:0] por_count = 8'd0;
wire por_done = por_count[7];  // Done after 128 cycles
always @(posedge clk) begin
    if (!por_done) por_count <= por_count + 8'd1;
end
wire rst_n_combined = rst_n && por_done;
```

## Remaining Suspected Issues

Since IMEM is now loaded and reset is handled, the bug must be elsewhere:

1. **Clock not running**: Is SB_HFOSC actually starting? Test: add a simple counter that blinks LED without CPU

2. **CPU stuck in infinite loop**: Is PC advancing? Could be stuck at address 0 or in reset

3. **GPIO write never reaches hardware**: The store path may have a subtle timing or routing issue

4. **Synthesis optimization**: Yosys may be optimizing away logic it thinks is unused

5. **Pin mapping**: Are led_r/led_g/led_b actually connected to the right pins?

## Debug Strategy for Next Session

### Quick Tests (try first):
1. **Bypass CPU entirely**: Modify nanomips_top.v to drive gpio_out directly from a counter
2. **Check clock**: Add a simple blink using just HFOSC + counter + LED driver

### If clock works:
3. **Add debug outputs**: Route internal signals (PC, gpio_sel, gpio_we) to spare GPIO pins
4. **Simulation with full top**: Create tb_nanomips_top.v that simulates the entire design

### If clock doesn't work:
5. **Check HFOSC config**: Verify CLKHF_DIV and enable signals are correct
6. **Try external clock**: Use a GPIO pin as clock input for testing

## Key Files Modified
- `Makefile` - Added PROGRAM variable, IMEM_INIT_FILE to synthesis
- `rtl/nanomips_top.v` - Added power-on reset counter

## Resource Usage
- 828 LUTs, ~369 DFFs
- 4x RAM40_4K (IMEM), 1x SPRAM256KA (DMEM)
- Timing: Met 12 MHz with large positive slack

## Open Issues
- `mips-r0.1x-rk1` - Top-Level Integration (LED still broken)
- `mips-r0.1x-9o9` - UART Peripheral
- `mips-r0.1x-0do` - Boot Monitor
