# Handoff - 2026-02-01 (Session 2)

## What Was Done
- Installed FPGA toolchain (yosys, nextpnr-ice40, icestorm, iverilog, gtkwave)
- Completed **Project Setup** (mips-r0.1x-aid):
  - Created directory structure, Makefile, pin constraints, ISA defines
  - Verified toolchain with blink example
- Completed **Register File** (mips-r0.1x-8nf):
  - 8x16-bit with r0=0, dual read, write-first forwarding
  - 12 tests pass, synthesizes to 112 DFFs + 239 LUTs
- Completed **Instruction Memory** (mips-r0.1x-zac):
  - 2KB EBR, 1-cycle latency, hex init
  - 8 tests pass, created tools/bin2hex.py
- **FPGA programming verified** - blink test running on UPduino v3.1
- Initialized git repo, first commit (095e810)

## Current State
- **3 issues closed**, 5 ready to work on
- **FPGA toolchain working end-to-end from WSL2**
- Foundation modules complete: regfile.v, imem.v

## WSL2 Programming Quick Reference
```bash
# After attaching USB with usbipd from Windows:
sudo sh -c 'echo 1-1:1.0 > /sys/bus/usb/drivers/ftdi_sio/unbind'
iceprog build/blink.bin
```

## Next Steps
Ready issues (pick any):
1. `mips-r0.1x-09p` - Data Memory (SPRAM) - 30 min
2. `mips-r0.1x-9c7` - PC Unit & IF Stage - 45 min
3. `mips-r0.1x-9o9` - UART Peripheral - 60 min
4. `mips-r0.1x-e2u` - Assembler - 60 min
5. `mips-r0.1x-3k9` - GPIO & RGB LED - 30 min

Recommended: Data Memory → IF Stage → ID Stage (pipeline flow)

## Commands
```bash
bd ready                    # See available work
make test-regfile           # Run register file tests
iverilog -o build/tb_imem.vvp -I rtl -DIMEM_INIT_FILE=\"tb/test_program.hex\" rtl/mem/imem.v tb/tb_imem.v && vvp build/tb_imem.vvp
```
