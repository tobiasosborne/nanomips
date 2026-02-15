```
                     ┌────┐   ┌────┐   ┌────┐   ┌────┐   ┌────┐
                     │ IF │──▶│ ID │──▶│ EX │──▶│MEM │──▶│ WB │
                     └────┘   └────┘   └────┘   └────┘   └────┘
```

# Nano MIPS

A 16-bit pipelined processor inspired by the MIPS architecture, built from scratch in Verilog and running on a $10 FPGA.

Nano MIPS is a minimal, from-first-principles CPU design: 24 instructions, 8 registers, a classic 5-stage pipeline with full hazard detection and data forwarding — all fitting comfortably inside a Lattice iCE40UP5K with room to spare. The entire toolchain, from assembler to bitstream, uses only open-source tools.

**Status: Phase 1 complete.** All 24 instructions verified on hardware. The processor runs real programs on an UPduino v3.1 board.

---

## Architecture at a Glance

| | |
|---|---|
| **Data width** | 16 bits |
| **Instruction width** | 16 bits |
| **Registers** | 8 general-purpose (r0 hardwired to zero) |
| **Address space** | 64 KB, byte-addressed, little-endian |
| **Pipeline** | 5 stages: IF → ID → EX → MEM → WB |
| **Hazard handling** | Full forwarding + load-use stall detection |
| **Branch model** | Delayed (1 delay slot), resolved in EX |
| **Clock** | 12 MHz (iCE40 internal oscillator) |
| **Resource usage** | ~890 LUTs, ~309 DFFs (~17% of iCE40UP5K) |

## Instruction Set

24 instructions in three formats:

```
R-type:  0000 ddd sss ttt fff     Register-register operations
I-type:  oooo ddd sss iiiiii      Immediate / load / store / branch
J-type:  1111 L ttttttttttt       Jump / jump-and-link
```

| Category | Instructions |
|---|---|
| **Arithmetic** | `ADD` `SUB` `ADDI` |
| **Logic** | `AND` `OR` `XOR` `ANDI` `ORI` `XORI` |
| **Comparison** | `SLT` `SLTU` `SLTI` `SLTIU` |
| **Memory** | `LW` `SW` `LB` `LBU` `SB` `LUI` |
| **Branch** | `BEQ` `BNE` |
| **Jump** | `J` `JAL` `JR` |

The assembler also supports pseudo-instructions: `NOP`, `MOV`, `LI`, `PUSH`, `POP`, `RET`, `B`, `BGT`, `BLT`, `BGE`, `BLE`, and more.

## Memory Map

```
0x0000 - 0x07FF   Instruction memory   (2 KB,  EBR block RAM)
0x1000 - 0x8FFF   Data memory          (32 KB, SPRAM)
0xF000 - 0xF00F   UART registers       (planned)
0xF010 - 0xF01F   GPIO registers       (active — drives RGB LED)
```

## Pipeline Microarchitecture

```
┌───────────┐   ┌───────────┐   ┌───────────┐   ┌───────────┐   ┌───────────┐
│    IF      │──▶│    ID     │──▶│    EX     │──▶│    MEM    │──▶│    WB     │
│  stage_if  │   │ stage_id  │   │ stage_ex  │   │ stage_mem │   │ stage_wb  │
│  50 LUTs   │   │ 277 LUTs  │   │ 314 LUTs  │   │  66 LUTs  │   │  16 LUTs  │
└─────┬──────┘   └─────┬─────┘   └─────┬─────┘   └─────┬─────┘   └─────┬─────┘
      │                │               │               │               │
    IMEM           REGFILE            ALU            DMEM          Writeback
   EBR 2KB        112 DFFs         172 LUTs       SPRAM 32KB       to REGFILE
                       ▲                                               │
                       └───────────────────────────────────────────────┘
                                    Forwarding from EX/MEM & MEM/WB
```

- **Data forwarding** from both EX/MEM and MEM/WB stages eliminates most pipeline stalls
- **Load-use detection** inserts a single bubble when a load result is used immediately
- **Branch delay slot** absorbs the control hazard — software fills the slot with a useful instruction or NOP

## Target Hardware

**Lattice iCE40UP5K** on the [UPduino v3.1](https://tinyvision.ai/products/upduino-v3-1) board (~$10):

- 5,280 logic cells (design uses ~17%)
- 128 Kbit EBR (2 KB instruction memory)
- 4 × SPRAM blocks (32 KB data memory)
- 12 MHz internal oscillator
- RGB LED driven via GPIO peripheral
- 16 debug pins for oscilloscope probing

## Project Structure

```
rtl/
├── nanomips_top.v          FPGA top-level (clock, reset, I/O)
├── core/
│   ├── nanomips_core.v     CPU top-level (pipeline integration)
│   ├── stage_if.v          Instruction Fetch
│   ├── stage_id.v          Instruction Decode + register file read
│   ├── stage_ex.v          Execute (ALU + branch resolution)
│   ├── stage_mem.v         Memory Access (load/store)
│   ├── stage_wb.v          Write Back
│   ├── alu.v               Arithmetic Logic Unit
│   ├── regfile.v           8×16-bit register file
│   ├── hazard.v            Hazard detection & forwarding control
│   ├── control.v           Control signal generation
│   ├── if_id_reg.v         IF/ID pipeline register
│   ├── id_ex_reg.v         ID/EX pipeline register
│   ├── ex_mem_reg.v        EX/MEM pipeline register
│   └── mem_wb_reg.v        MEM/WB pipeline register
├── mem/
│   ├── imem.v              Instruction memory (EBR wrapper)
│   ├── dmem.v              Data memory (SPRAM wrapper)
│   └── membus.v            Memory bus / address decoder
└── periph/
    ├── gpio.v              GPIO controller
    ├── rgb_led.v           iCE40 RGB LED driver
    ├── uart.v              UART controller
    ├── uart_tx.v           UART transmitter
    └── uart_rx.v           UART receiver

sw/
├── asm/
│   └── nmasm.py            Two-pass assembler (Python)
└── tests/                  Assembly test programs
    ├── led_cycle.asm       RGB LED color cycling demo
    ├── test_add.asm        ...per-instruction test suite
    └── ...                 (28 test programs)

tb/                         Testbenches for every module (22 files)
tools/                      hex2imem, simulator, trace comparison
synth/                      Pin constraint files (.pcf)
```

## Getting Started

### Prerequisites

All open-source:

```bash
# Ubuntu / Debian
sudo apt install yosys nextpnr-ice40 fpga-icestorm iverilog gtkwave python3

# macOS (Homebrew)
brew install yosys nextpnr icestorm icarus-verilog gtkwave python3
```

### Build and Program

```bash
# Assemble a program
python3 sw/asm/nmasm.py sw/tests/led_cycle.asm -o build/program.hex -f vhex

# Convert to synthesizable Verilog memory init
python3 tools/hex2imem.py build/program.hex -o build/imem_init.v

# Synthesize, place & route, generate bitstream
make

# Program the FPGA
make prog
```

### Simulate

```bash
# Run all module testbenches
make sim

# Test individual modules
make test-alu
make test-regfile

# View waveforms
make wave
```

### Write Assembly

```asm
; Blink the RGB LED
.org 0x0000

    LUI  r4, 60          ; r4 = 0xF000 (peripheral base)
    ADDI r5, r0, 7       ; r5 = 0b111 (all outputs)
    SW   r5, 20(r4)      ; GPIO_DIR = output

loop:
    ADDI r1, r0, 1       ; Red
    SW   r1, 16(r4)      ; GPIO_OUT
    JAL  delay            ; Wait
    NOP                   ; (delay slot)

    ADDI r1, r0, 2       ; Green
    SW   r1, 16(r4)
    JAL  delay
    NOP

    J    loop
    NOP

delay:
    LUI  r2, 1
    ; ... nested countdown loops ...
    JR   r7              ; Return
    NOP
```

Assemble with:
```bash
python3 sw/asm/nmasm.py program.asm -o program.hex -f vhex
```

## The Road Ahead

This is Phase 1 of a multi-phase project working toward a 64-bit MIPS III implementation:

- **Phase 1** (current) — 16-bit Nano MIPS. Minimal viable processor.
- **Phase 2** — UART peripheral + serial monitor program
- **Phase 3** — Interrupts, exceptions, and a simple trap handler
- **Phase 4** — Scale to 32-bit data path and full MIPS I instruction set
- **Phase 5** — MIPS III (64-bit) on a larger FPGA

## Documentation

- [`nanomips-spec.md`](nanomips-spec.md) — Full ISA specification (instruction encoding, pipeline, memory map)
- [`LEARNINGS.md`](LEARNINGS.md) — Development journal: bugs found, patterns discovered, hardware debugging notes
- [`HANDOFF.md`](HANDOFF.md) — Session-to-session context for ongoing development

## License

[Apache License 2.0](LICENSE)
