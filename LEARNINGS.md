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
