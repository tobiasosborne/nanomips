# Nano MIPS Implementation Plan

**Version**: 1.0
**Target**: Phase 1 - Nano MIPS 16-bit Processor
**Platform**: Lattice iCE40UP5K (UPduino v3.1)

---

## Table of Contents

1. [Project Setup](#1-project-setup)
2. [RTL Core Pipeline](#2-rtl-core-pipeline)
3. [Memory Subsystem](#3-memory-subsystem)
4. [Hazard Unit](#4-hazard-unit)
5. [Peripherals](#5-peripherals)
6. [Testbench Infrastructure](#6-testbench-infrastructure)
7. [Assembler](#7-assembler)
8. [Integration & Synthesis](#8-integration--synthesis)
9. [Validation & Bring-up](#9-validation--bring-up)

---

## 1. Project Setup

### 1.1 Repository Initialization

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 1.1.1 | Create directory structure | `/rtl/core`, `/rtl/mem`, `/rtl/periph`, `/tb`, `/sw/asm`, `/sw/monitor`, `/sw/tests`, `/synth`, `/docs` | Directory tree |
| 1.1.2 | Create top-level Makefile | Targets: `sim`, `synth`, `prog`, `test`, `clean` | `/Makefile` |
| 1.1.3 | Create Icarus Verilog simulation Makefile | Compile and run testbenches | `/tb/Makefile` |
| 1.1.4 | Create Yosys/nextpnr synthesis Makefile | Synth, PnR, bitstream generation | `/synth/Makefile` |
| 1.1.5 | Create pin constraint file | UPduino v3.1 pin assignments for UART, GPIO, LEDs, clock, reset | `/synth/upduino.pcf` |
| 1.1.6 | Document coding standards | Verilog style guide, naming conventions | `/docs/coding-standards.md` |

### 1.2 Toolchain Verification

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 1.2.1 | Verify Yosys installation | Run `yosys --version`, confirm ≥0.9 | Console output |
| 1.2.2 | Verify nextpnr-ice40 installation | Run `nextpnr-ice40 --version` | Console output |
| 1.2.3 | Verify IceStorm tools | Run `icepack --help`, `iceprog --help` | Console output |
| 1.2.4 | Verify Icarus Verilog | Run `iverilog -V`, confirm ≥11.0 | Console output |
| 1.2.5 | Verify GTKWave | Run `gtkwave --version` | Console output |
| 1.2.6 | Test UPduino programming | Blink LED example, verify iceprog works | Working LED blink |

### 1.3 Common Definitions

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 1.3.1 | Create ISA defines header | Opcode constants, func codes, register names | `/rtl/nanomips_defs.vh` |
| 1.3.2 | Create ALU operation codes | `ALU_ADD`, `ALU_SUB`, `ALU_AND`, `ALU_OR`, `ALU_XOR`, `ALU_SLT`, `ALU_SLTU` | In `nanomips_defs.vh` |
| 1.3.3 | Create memory map constants | `IMEM_BASE`, `DMEM_BASE`, `UART_BASE`, `GPIO_BASE` | In `nanomips_defs.vh` |
| 1.3.4 | Create pipeline control signal widths | Define bit widths for all control signals | In `nanomips_defs.vh` |

---

## 2. RTL Core Pipeline

### 2.1 Program Counter (PC) Unit

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.1.1 | Create PC register module | 16-bit register, synchronous reset to 0x0000 | `/rtl/core/pc_reg.v` |
| 2.1.2 | Implement PC increment logic | PC + 2 (word-aligned) | In `pc_reg.v` |
| 2.1.3 | Implement PC mux | Select: sequential, branch target, jump target, JR target | In `pc_reg.v` |
| 2.1.4 | Add stall input | Hold PC when load-use hazard detected | In `pc_reg.v` |
| 2.1.5 | Write PC unit testbench | Test reset, increment, branch, jump, stall | `/tb/tb_pc_reg.v` |

### 2.2 Instruction Fetch (IF) Stage

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.2.1 | Create IF stage module | Instantiate PC, instruction memory interface | `/rtl/core/stage_if.v` |
| 2.2.2 | Define instruction memory interface | Address (16-bit), data out (16-bit), enable | In `stage_if.v` |
| 2.2.3 | Create IF/ID pipeline register | `ir[15:0]`, `pc_plus_2[15:0]` | `/rtl/core/if_id_reg.v` |
| 2.2.4 | Implement IF/ID stall logic | Hold values on stall signal | In `if_id_reg.v` |
| 2.2.5 | Implement IF/ID flush logic | Insert NOP (0x0000) on branch/jump taken | In `if_id_reg.v` |
| 2.2.6 | Write IF stage testbench | Test sequential fetch, stall, flush | `/tb/tb_stage_if.v` |

### 2.3 Register File

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.3.1 | Create register file module | 8 × 16-bit registers | `/rtl/core/regfile.v` |
| 2.3.2 | Implement r0 hardwired zero | Reads always return 0, writes ignored | In `regfile.v` |
| 2.3.3 | Implement dual read ports | Read rs and rt simultaneously | In `regfile.v` |
| 2.3.4 | Implement single write port | Write rd on posedge when `reg_write` asserted | In `regfile.v` |
| 2.3.5 | Implement write-first behavior | Write in first half-cycle, read in second (for WB→ID forwarding) | In `regfile.v` |
| 2.3.6 | Write register file testbench | Test r0 behavior, read/write, write-first | `/tb/tb_regfile.v` |

### 2.4 Instruction Decode (ID) Stage

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.4.1 | Create ID stage module | Decode logic, register file reads | `/rtl/core/stage_id.v` |
| 2.4.2 | Extract instruction fields | `opcode[15:12]`, `rd[11:9]`, `rs[8:6]`, `rt[5:3]`, `func[2:0]`, `imm6[5:0]`, `target11[10:0]` | In `stage_id.v` |
| 2.4.3 | Implement sign extension unit | Sign-extend 6-bit immediate to 16-bit | `/rtl/core/sign_extend.v` |
| 2.4.4 | Implement zero extension unit | Zero-extend 6-bit immediate to 16-bit | In `sign_extend.v` |
| 2.4.5 | Implement immediate mux | Select sign/zero extended based on opcode | In `stage_id.v` |
| 2.4.6 | Create control unit | Generate all control signals from opcode/func | `/rtl/core/control.v` |
| 2.4.7 | Define control signal outputs | `alu_op[2:0]`, `alu_src`, `reg_write`, `mem_read`, `mem_write`, `mem_to_reg`, `branch`, `jump`, `jump_reg`, `link`, `mem_byte`, `mem_unsigned` | In `control.v` |
| 2.4.8 | Implement R-type decode | Decode func field for R-type instructions | In `control.v` |
| 2.4.9 | Implement I-type decode | Decode opcode for immediate instructions | In `control.v` |
| 2.4.10 | Implement J-type decode | Decode J/JAL from opcode and bit 11 | In `control.v` |
| 2.4.11 | Implement branch opcode decode | BEQ vs BNE | In `control.v` |
| 2.4.12 | Implement load/store decode | LW, SW, LB, LBU, SB | In `control.v` |
| 2.4.13 | Create ID/EX pipeline register | All decoded values and control signals | `/rtl/core/id_ex_reg.v` |
| 2.4.14 | Implement ID/EX flush logic | Insert bubble on stall or branch taken | In `id_ex_reg.v` |
| 2.4.15 | Write control unit testbench | Test all 24 instruction decodes | `/tb/tb_control.v` |
| 2.4.16 | Write ID stage testbench | Test full decode path | `/tb/tb_stage_id.v` |

### 2.5 Execute (EX) Stage

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.5.1 | Create EX stage module | ALU, branch logic, forwarding muxes | `/rtl/core/stage_ex.v` |
| 2.5.2 | Create ALU module | 16-bit ALU with 7 operations | `/rtl/core/alu.v` |
| 2.5.3 | Implement ALU ADD | 16-bit addition, wrap on overflow | In `alu.v` |
| 2.5.4 | Implement ALU SUB | 16-bit subtraction, wrap on underflow | In `alu.v` |
| 2.5.5 | Implement ALU AND | 16-bit bitwise AND | In `alu.v` |
| 2.5.6 | Implement ALU OR | 16-bit bitwise OR | In `alu.v` |
| 2.5.7 | Implement ALU XOR | 16-bit bitwise XOR | In `alu.v` |
| 2.5.8 | Implement ALU SLT | Signed less-than comparison | In `alu.v` |
| 2.5.9 | Implement ALU SLTU | Unsigned less-than comparison | In `alu.v` |
| 2.5.10 | Implement ALU passthrough | Pass operand B for LUI | In `alu.v` |
| 2.5.11 | Create forwarding muxes | Select rs_val: regfile, EX/MEM forward, MEM/WB forward | In `stage_ex.v` |
| 2.5.12 | Create forwarding muxes for rt | Same for rt operand | In `stage_ex.v` |
| 2.5.13 | Implement ALU operand B mux | Select rt_val or immediate | In `stage_ex.v` |
| 2.5.14 | Implement branch comparator | Compare rs and rt for equality | In `stage_ex.v` |
| 2.5.15 | Implement branch target calculation | PC + 2 + (sign_ext(imm6) << 1) | In `stage_ex.v` |
| 2.5.16 | Implement jump target calculation | {PC[15:12], target11, 1'b0} | In `stage_ex.v` |
| 2.5.17 | Implement LUI operation | imm6 << 10 | In `stage_ex.v` |
| 2.5.18 | Create EX/MEM pipeline register | ALU result, store data, control signals | `/rtl/core/ex_mem_reg.v` |
| 2.5.19 | Write ALU testbench | Test all ALU operations, edge cases | `/tb/tb_alu.v` |
| 2.5.20 | Write EX stage testbench | Test forwarding muxes, branch logic | `/tb/tb_stage_ex.v` |

### 2.6 Memory (MEM) Stage

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.6.1 | Create MEM stage module | Data memory interface, byte handling | `/rtl/core/stage_mem.v` |
| 2.6.2 | Define data memory interface | Address, write data, read data, byte enable, read/write enables | In `stage_mem.v` |
| 2.6.3 | Implement word alignment check | Ensure address[0] = 0 for LW/SW | In `stage_mem.v` |
| 2.6.4 | Implement byte address handling | Select high/low byte based on address[0] | In `stage_mem.v` |
| 2.6.5 | Implement sign extension for LB | Sign-extend byte to 16 bits | In `stage_mem.v` |
| 2.6.6 | Implement zero extension for LBU | Zero-extend byte to 16 bits | In `stage_mem.v` |
| 2.6.7 | Implement SB byte masking | Write only addressed byte | In `stage_mem.v` |
| 2.6.8 | Implement I/O address decoder | Detect UART (0xF000) and GPIO (0xF010) regions | In `stage_mem.v` |
| 2.6.9 | Create MEM/WB pipeline register | Memory data, ALU result, control signals | `/rtl/core/mem_wb_reg.v` |
| 2.6.10 | Write MEM stage testbench | Test load/store, byte operations | `/tb/tb_stage_mem.v` |

### 2.7 Write Back (WB) Stage

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.7.1 | Create WB stage module | Result mux, register file write interface | `/rtl/core/stage_wb.v` |
| 2.7.2 | Implement result mux | Select ALU result or memory data | In `stage_wb.v` |
| 2.7.3 | Implement JAL return address | Select PC+4 for link instructions | In `stage_wb.v` |
| 2.7.4 | Generate write enable | Pass through reg_write signal | In `stage_wb.v` |
| 2.7.5 | Write WB stage testbench | Test result selection | `/tb/tb_stage_wb.v` |

### 2.8 Pipeline Integration

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 2.8.1 | Create CPU core top module | Instantiate all 5 stages, pipeline registers | `/rtl/core/nanomips_core.v` |
| 2.8.2 | Connect IF → ID | Wire IF/ID register between stages | In `nanomips_core.v` |
| 2.8.3 | Connect ID → EX | Wire ID/EX register between stages | In `nanomips_core.v` |
| 2.8.4 | Connect EX → MEM | Wire EX/MEM register between stages | In `nanomips_core.v` |
| 2.8.5 | Connect MEM → WB | Wire MEM/WB register between stages | In `nanomips_core.v` |
| 2.8.6 | Connect WB → regfile | Write port back to register file | In `nanomips_core.v` |
| 2.8.7 | Connect hazard unit | Wire stall and forward signals | In `nanomips_core.v` |
| 2.8.8 | Connect branch/jump control | Wire next PC selection | In `nanomips_core.v` |
| 2.8.9 | Write pipeline integration testbench | Test NOP sequence, simple programs | `/tb/tb_nanomips_core.v` |

---

## 3. Memory Subsystem

### 3.1 Instruction Memory (EBR)

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 3.1.1 | Create instruction memory module | 2 KB using iCE40 EBR | `/rtl/mem/imem.v` |
| 3.1.2 | Implement single-port ROM interface | Read-only, 1-cycle latency | In `imem.v` |
| 3.1.3 | Implement memory initialization | `$readmemh` from .hex file | In `imem.v` |
| 3.1.4 | Create synthesis-compatible EBR instantiation | Use `SB_RAM40_4K` primitive | In `imem.v` |
| 3.1.5 | Create hex file generation script | Python script to convert binary to hex | `/tools/bin2hex.py` |
| 3.1.6 | Write instruction memory testbench | Test read operations, initialization | `/tb/tb_imem.v` |

### 3.2 Data Memory (SPRAM)

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 3.2.1 | Create data memory module | 32 KB using iCE40 SPRAM | `/rtl/mem/dmem.v` |
| 3.2.2 | Implement SPRAM instantiation | Use `SB_SPRAM256KA` primitive | In `dmem.v` |
| 3.2.3 | Configure two SPRAM blocks | 2 × 16K×4 = 32 KB × 16-bit | In `dmem.v` |
| 3.2.4 | Implement read interface | 1-cycle read latency | In `dmem.v` |
| 3.2.5 | Implement write interface | Write on posedge with write enable | In `dmem.v` |
| 3.2.6 | Implement byte write masks | Use SPRAM mask bits for SB | In `dmem.v` |
| 3.2.7 | Write data memory testbench | Test word/byte read/write | `/tb/tb_dmem.v` |

### 3.3 Memory Bus

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 3.3.1 | Create memory bus module | Address decode, route to DMEM/UART/GPIO | `/rtl/mem/membus.v` |
| 3.3.2 | Implement address decoder | Check address ranges for each device | In `membus.v` |
| 3.3.3 | Implement read mux | Select read data from appropriate device | In `membus.v` |
| 3.3.4 | Implement write demux | Route write to appropriate device | In `membus.v` |
| 3.3.5 | Handle unmapped addresses | Return 0 for reads, ignore writes | In `membus.v` |
| 3.3.6 | Write memory bus testbench | Test address decode, routing | `/tb/tb_membus.v` |

---

## 4. Hazard Unit

### 4.1 Data Hazard Detection

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 4.1.1 | Create hazard unit module | Detect hazards, generate control signals | `/rtl/core/hazard.v` |
| 4.1.2 | Implement EX hazard detection | EX/MEM.rd matches ID/EX.rs or ID/EX.rt | In `hazard.v` |
| 4.1.3 | Implement MEM hazard detection | MEM/WB.rd matches ID/EX.rs or ID/EX.rt | In `hazard.v` |
| 4.1.4 | Implement r0 exception | Never forward from/to r0 | In `hazard.v` |
| 4.1.5 | Generate forward_a signal | 2-bit: 00=regfile, 01=EX/MEM, 10=MEM/WB | In `hazard.v` |
| 4.1.6 | Generate forward_b signal | Same for rt operand | In `hazard.v` |

### 4.2 Load-Use Stall

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 4.2.1 | Implement load-use detection | ID/EX.mem_read AND rd matches IF/ID.rs or IF/ID.rt | In `hazard.v` |
| 4.2.2 | Generate stall_if signal | Hold IF/ID register | In `hazard.v` |
| 4.2.3 | Generate stall_pc signal | Hold PC | In `hazard.v` |
| 4.2.4 | Generate bubble_id_ex signal | Insert NOP into ID/EX | In `hazard.v` |

### 4.3 Control Hazards

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 4.3.1 | Implement branch taken detection | branch AND (rs == rt for BEQ, rs != rt for BNE) | In `hazard.v` |
| 4.3.2 | Implement jump detection | J or JAL instruction in ID | In `hazard.v` |
| 4.3.3 | Implement JR detection | JR instruction in ID | In `hazard.v` |
| 4.3.4 | Generate flush_if_id signal | Flush on branch/jump taken | In `hazard.v` |
| 4.3.5 | Implement JR stall detection | JR preceded by instruction writing rs | In `hazard.v` |
| 4.3.6 | Generate JR stall signals | Stall if JR source not ready | In `hazard.v` |

### 4.4 Hazard Unit Testing

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 4.4.1 | Write hazard unit testbench | Test all hazard scenarios | `/tb/tb_hazard.v` |
| 4.4.2 | Create EX forward test | ADD r1,r2,r3; SUB r4,r1,r5 | In testbench |
| 4.4.3 | Create MEM forward test | ADD r1,r2,r3; NOP; SUB r4,r1,r5 | In testbench |
| 4.4.4 | Create load-use test | LW r1,0(r2); ADD r3,r1,r4 | In testbench |
| 4.4.5 | Create branch delay test | BEQ r0,r0,target; ADDI r1,r0,42 | In testbench |
| 4.4.6 | Create JR stall test | LW r7,0(r1); JR r7 | In testbench |

---

## 5. Peripherals

### 5.1 UART Transmitter

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 5.1.1 | Create UART TX module | Shift register, baud generator | `/rtl/periph/uart_tx.v` |
| 5.1.2 | Implement baud rate generator | Divide 12 MHz clock for 115200 baud | In `uart_tx.v` |
| 5.1.3 | Implement TX shift register | 10-bit: start + 8 data + stop | In `uart_tx.v` |
| 5.1.4 | Implement TX FIFO (optional) | Single-entry buffer | In `uart_tx.v` |
| 5.1.5 | Generate TX_READY signal | High when ready for new byte | In `uart_tx.v` |
| 5.1.6 | Write UART TX testbench | Verify bit timing, data output | `/tb/tb_uart_tx.v` |

### 5.2 UART Receiver

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 5.2.1 | Create UART RX module | Shift register, start bit detector | `/rtl/periph/uart_rx.v` |
| 5.2.2 | Implement start bit detection | Detect falling edge, sample at mid-bit | In `uart_rx.v` |
| 5.2.3 | Implement RX shift register | Sample 8 data bits at mid-bit | In `uart_rx.v` |
| 5.2.4 | Implement stop bit check | Verify stop bit is high | In `uart_rx.v` |
| 5.2.5 | Implement RX data register | Hold received byte until read | In `uart_rx.v` |
| 5.2.6 | Generate RX_VALID signal | High when byte available | In `uart_rx.v` |
| 5.2.7 | Implement overrun handling | Clear valid on read, handle overrun | In `uart_rx.v` |
| 5.2.8 | Write UART RX testbench | Verify bit timing, data capture | `/tb/tb_uart_rx.v` |

### 5.3 UART Controller

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 5.3.1 | Create UART controller module | Combine TX + RX, register interface | `/rtl/periph/uart.v` |
| 5.3.2 | Implement UART_DATA register (0xF000) | Write = TX, Read = RX | In `uart.v` |
| 5.3.3 | Implement UART_STATUS register (0xF002) | TX_READY, RX_VALID bits | In `uart.v` |
| 5.3.4 | Implement UART_BAUD register (0xF004) | Configurable baud divisor | In `uart.v` |
| 5.3.5 | Implement memory-mapped interface | Connect to memory bus | In `uart.v` |
| 5.3.6 | Write UART controller testbench | Test register access, loopback | `/tb/tb_uart.v` |

### 5.4 GPIO Controller

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 5.4.1 | Create GPIO controller module | Output, input, direction registers | `/rtl/periph/gpio.v` |
| 5.4.2 | Implement GPIO_OUT register (0xF010) | 16-bit output data | In `gpio.v` |
| 5.4.3 | Implement GPIO_IN register (0xF012) | 16-bit input data (directly sampled) | In `gpio.v` |
| 5.4.4 | Implement GPIO_DIR register (0xF014) | 1=output, 0=input per bit | In `gpio.v` |
| 5.4.5 | Implement tristate control | Drive output when dir=1 | In `gpio.v` |
| 5.4.6 | Implement memory-mapped interface | Connect to memory bus | In `gpio.v` |
| 5.4.7 | Write GPIO testbench | Test read/write, direction | `/tb/tb_gpio.v` |

### 5.5 RGB LED Controller

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 5.5.1 | Create RGB LED module | PWM control for on-board LED | `/rtl/periph/rgb_led.v` |
| 5.5.2 | Instantiate SB_RGBA_DRV primitive | Use iCE40 hard IP | In `rgb_led.v` |
| 5.5.3 | Implement PWM generator | 8-bit duty cycle per color | In `rgb_led.v` |
| 5.5.4 | Implement control register | R[7:0], G[7:0], B[7:0] | In `rgb_led.v` |
| 5.5.5 | Implement memory-mapped interface | Single 16-bit write address | In `rgb_led.v` |
| 5.5.6 | Write RGB LED testbench | Test PWM output | `/tb/tb_rgb_led.v` |

---

## 6. Testbench Infrastructure

### 6.1 Simulation Utilities

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 6.1.1 | Create clock generator | 12 MHz clock (83.33 ns period) | `/tb/tb_clk_gen.v` |
| 6.1.2 | Create reset generator | Assert for N cycles, then release | `/tb/tb_reset.v` |
| 6.1.3 | Create VCD dump utility | Generate waveform files | In testbenches |
| 6.1.4 | Create assertion macros | `ASSERT_EQ`, `ASSERT_NE`, `FAIL` | `/tb/tb_assert.vh` |
| 6.1.5 | Create test result reporter | Print PASS/FAIL, count tests | `/tb/tb_report.vh` |

### 6.2 Instruction-Level Tests

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 6.2.1 | Create test framework | Load test program, check results | `/tb/tb_isa_test.v` |
| 6.2.2 | Write ADD test | r1=5, r2=3, ADD r3,r1,r2, expect r3=8 | `/sw/tests/test_add.asm` |
| 6.2.3 | Write SUB test | Similar for subtraction | `/sw/tests/test_sub.asm` |
| 6.2.4 | Write AND test | Test bitwise AND | `/sw/tests/test_and.asm` |
| 6.2.5 | Write OR test | Test bitwise OR | `/sw/tests/test_or.asm` |
| 6.2.6 | Write XOR test | Test bitwise XOR | `/sw/tests/test_xor.asm` |
| 6.2.7 | Write SLT test | Signed comparison edge cases | `/sw/tests/test_slt.asm` |
| 6.2.8 | Write SLTU test | Unsigned comparison edge cases | `/sw/tests/test_sltu.asm` |
| 6.2.9 | Write JR test | Jump to register | `/sw/tests/test_jr.asm` |
| 6.2.10 | Write ADDI test | Immediate add, positive and negative | `/sw/tests/test_addi.asm` |
| 6.2.11 | Write ANDI test | Immediate AND | `/sw/tests/test_andi.asm` |
| 6.2.12 | Write ORI test | Immediate OR | `/sw/tests/test_ori.asm` |
| 6.2.13 | Write XORI test | Immediate XOR | `/sw/tests/test_xori.asm` |
| 6.2.14 | Write SLTI test | Signed immediate compare | `/sw/tests/test_slti.asm` |
| 6.2.15 | Write SLTIU test | Unsigned immediate compare | `/sw/tests/test_sltiu.asm` |
| 6.2.16 | Write LUI test | Load upper immediate | `/sw/tests/test_lui.asm` |
| 6.2.17 | Write LW test | Load word | `/sw/tests/test_lw.asm` |
| 6.2.18 | Write SW test | Store word | `/sw/tests/test_sw.asm` |
| 6.2.19 | Write LB test | Load byte signed | `/sw/tests/test_lb.asm` |
| 6.2.20 | Write LBU test | Load byte unsigned | `/sw/tests/test_lbu.asm` |
| 6.2.21 | Write SB test | Store byte | `/sw/tests/test_sb.asm` |
| 6.2.22 | Write BEQ test (taken) | Branch when equal | `/sw/tests/test_beq_taken.asm` |
| 6.2.23 | Write BEQ test (not taken) | Fall through when not equal | `/sw/tests/test_beq_not_taken.asm` |
| 6.2.24 | Write BNE test (taken) | Branch when not equal | `/sw/tests/test_bne_taken.asm` |
| 6.2.25 | Write BNE test (not taken) | Fall through when equal | `/sw/tests/test_bne_not_taken.asm` |
| 6.2.26 | Write J test | Unconditional jump | `/sw/tests/test_j.asm` |
| 6.2.27 | Write JAL test | Jump and link, verify r7 | `/sw/tests/test_jal.asm` |

### 6.3 Hazard Tests

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 6.3.1 | Write EX→EX forward test | Back-to-back dependent instructions | `/sw/tests/test_fwd_ex.asm` |
| 6.3.2 | Write MEM→EX forward test | 1-cycle gap dependent | `/sw/tests/test_fwd_mem.asm` |
| 6.3.3 | Write double forward test | Both rs and rt need forwarding | `/sw/tests/test_fwd_double.asm` |
| 6.3.4 | Write load-use stall test | LW followed by dependent ADD | `/sw/tests/test_load_use.asm` |
| 6.3.5 | Write load-forward test | LW, NOP, then dependent ADD | `/sw/tests/test_load_fwd.asm` |
| 6.3.6 | Write branch delay slot test | Verify delay slot always executes | `/sw/tests/test_branch_delay.asm` |
| 6.3.7 | Write branch forward test | Branch uses forwarded value | `/sw/tests/test_branch_fwd.asm` |
| 6.3.8 | Write JR forward test | JR uses forwarded address | `/sw/tests/test_jr_fwd.asm` |
| 6.3.9 | Write JR stall test | LW followed by JR | `/sw/tests/test_jr_stall.asm` |

### 6.4 Program Tests

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 6.4.1 | Write Fibonacci program | Compute first 20 Fibonacci numbers | `/sw/tests/test_fib.asm` |
| 6.4.2 | Write bubble sort program | Sort 16-element array | `/sw/tests/test_sort.asm` |
| 6.4.3 | Write GCD program | Euclidean algorithm | `/sw/tests/test_gcd.asm` |
| 6.4.4 | Write memcpy program | Block memory copy | `/sw/tests/test_memcpy.asm` |
| 6.4.5 | Write recursive factorial | Test stack, JAL/JR | `/sw/tests/test_factorial.asm` |
| 6.4.6 | Write string reverse | In-place reversal | `/sw/tests/test_strrev.asm` |

### 6.5 Co-Simulation

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 6.5.1 | Create Python reference simulator | Instruction-accurate Nano MIPS model | `/tools/nmsim.py` |
| 6.5.2 | Implement register file model | 8 registers, r0 hardwired | In `nmsim.py` |
| 6.5.3 | Implement memory model | 64 KB byte-addressed | In `nmsim.py` |
| 6.5.4 | Implement instruction decoder | All 24 instructions | In `nmsim.py` |
| 6.5.5 | Implement execution engine | Execute one instruction at a time | In `nmsim.py` |
| 6.5.6 | Implement state dump | Output registers, PC after each instruction | In `nmsim.py` |
| 6.5.7 | Create Verilog state dump | `$display` PC, registers each cycle | In testbench |
| 6.5.8 | Create comparison script | Diff reference vs RTL state | `/tools/compare_trace.py` |
| 6.5.9 | Integrate into CI | Run co-sim on all test programs | In Makefile |

---

## 7. Assembler

### 7.1 Lexer and Parser

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 7.1.1 | Create assembler main module | Command-line interface, file I/O | `/sw/asm/nmasm.py` |
| 7.1.2 | Implement lexer | Tokenize: labels, mnemonics, registers, immediates, comments | In `nmasm.py` |
| 7.1.3 | Implement label handling | Collect labels in first pass | In `nmasm.py` |
| 7.1.4 | Implement directive handling | `.text`, `.data`, `.org`, `.word`, `.byte`, `.equ` | In `nmasm.py` |
| 7.1.5 | Implement expression evaluation | Simple arithmetic on constants | In `nmasm.py` |

### 7.2 Instruction Encoding

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 7.2.1 | Implement R-type encoding | ADD, SUB, AND, OR, XOR, SLT, SLTU, JR | In `nmasm.py` |
| 7.2.2 | Implement I-type encoding | ADDI, ANDI, ORI, XORI, SLTI, SLTIU, LUI | In `nmasm.py` |
| 7.2.3 | Implement load/store encoding | LW, SW, LB, LBU, SB | In `nmasm.py` |
| 7.2.4 | Implement branch encoding | BEQ, BNE with offset calculation | In `nmasm.py` |
| 7.2.5 | Implement J-type encoding | J, JAL with target calculation | In `nmasm.py` |
| 7.2.6 | Implement register name parsing | r0-r7, zero, at, v0, a1, a2, t0, sp, ra | In `nmasm.py` |
| 7.2.7 | Implement immediate parsing | Decimal, hex (0x), binary (0b) | In `nmasm.py` |

### 7.3 Pseudo-Instructions

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 7.3.1 | Implement NOP | Expand to ADD r0, r0, r0 | In `nmasm.py` |
| 7.3.2 | Implement MOV | Expand to ADD rd, rs, r0 | In `nmasm.py` |
| 7.3.3 | Implement LI | Expand to LUI + ORI | In `nmasm.py` |
| 7.3.4 | Implement LA | Expand to LUI + ORI with label | In `nmasm.py` |
| 7.3.5 | Implement NEG | Expand to SUB rd, r0, rs | In `nmasm.py` |
| 7.3.6 | Implement B | Expand to BEQ r0, r0, offset | In `nmasm.py` |
| 7.3.7 | Implement BGT/BLT/BGE/BLE | Expand to SLT + BNE/BEQ | In `nmasm.py` |
| 7.3.8 | Implement PUSH/POP | Expand to ADDI sp + SW/LW | In `nmasm.py` |
| 7.3.9 | Implement CALL/RET | Expand to JAL/JR r7 | In `nmasm.py` |

### 7.4 Output Generation

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 7.4.1 | Implement binary output | Raw 16-bit words | In `nmasm.py` |
| 7.4.2 | Implement Intel HEX output | For FPGA memory init | In `nmasm.py` |
| 7.4.3 | Implement listing output | Address, encoding, source | In `nmasm.py` |
| 7.4.4 | Implement symbol table output | Labels and addresses | In `nmasm.py` |

### 7.5 Assembler Testing

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 7.5.1 | Write assembler unit tests | Test each instruction encoding | `/sw/asm/test_nmasm.py` |
| 7.5.2 | Test R-type encoding | Verify binary output matches spec | In test file |
| 7.5.3 | Test I-type encoding | Verify immediate handling | In test file |
| 7.5.4 | Test J-type encoding | Verify target calculation | In test file |
| 7.5.5 | Test pseudo-instructions | Verify expansion | In test file |
| 7.5.6 | Test branch offsets | Forward and backward branches | In test file |
| 7.5.7 | Test error handling | Invalid syntax, undefined labels | In test file |

---

## 8. Integration & Synthesis

### 8.1 Top-Level Design

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 8.1.1 | Create top-level module | Instantiate core, memory, peripherals | `/rtl/nanomips_top.v` |
| 8.1.2 | Instantiate clock/reset | Use iCE40 internal oscillator or external | In `nanomips_top.v` |
| 8.1.3 | Instantiate instruction memory | Connect to IF stage | In `nanomips_top.v` |
| 8.1.4 | Instantiate data memory | Connect to MEM stage via bus | In `nanomips_top.v` |
| 8.1.5 | Instantiate UART | Connect to memory bus, external pins | In `nanomips_top.v` |
| 8.1.6 | Instantiate GPIO | Connect to memory bus, external pins | In `nanomips_top.v` |
| 8.1.7 | Instantiate RGB LED | Connect to memory bus, LED driver | In `nanomips_top.v` |
| 8.1.8 | Create external pin assignments | UART TX/RX, GPIO, reset | In `nanomips_top.v` |

### 8.2 Synthesis Flow

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 8.2.1 | Create Yosys synthesis script | Read Verilog, synthesize for iCE40 | `/synth/synth.ys` |
| 8.2.2 | Configure optimization passes | `opt`, `techmap`, `abc` | In `synth.ys` |
| 8.2.3 | Configure memory mapping | Map EBR and SPRAM correctly | In `synth.ys` |
| 8.2.4 | Create nextpnr script | Place and route for UP5K | In Makefile |
| 8.2.5 | Configure timing constraints | 12 MHz clock constraint | `/synth/timing.sdc` |
| 8.2.6 | Create bitstream generation | icepack to create .bin | In Makefile |
| 8.2.7 | Create programming script | iceprog to flash UPduino | In Makefile |

### 8.3 Resource Verification

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 8.3.1 | Check LC utilization | Target ≤1800 LCs (core + peripherals) | Synthesis report |
| 8.3.2 | Check EBR utilization | Target ≤4 EBR blocks | Synthesis report |
| 8.3.3 | Check SPRAM utilization | Target 2 SPRAM blocks | Synthesis report |
| 8.3.4 | Check timing | Target ≥12 MHz (Fmax) | Timing report |
| 8.3.5 | Identify critical path | Document for optimization | Analysis document |
| 8.3.6 | Create resource report | Summarize all utilization | `/docs/resource-report.md` |

### 8.4 Simulation with Synthesis

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 8.4.1 | Generate post-synthesis netlist | Yosys output JSON | Synthesis flow |
| 8.4.2 | Run gate-level simulation | Use Icarus with timing | Makefile target |
| 8.4.3 | Compare pre/post synthesis | Verify functional equivalence | Test results |

---

## 9. Validation & Bring-up

### 9.1 Hardware Bring-up

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 9.1.1 | Program UPduino with blink test | Verify programming works | Working LED |
| 9.1.2 | Program UPduino with UART test | Verify UART TX/RX works | Serial echo |
| 9.1.3 | Run NOP loop on hardware | Verify clock and reset | Stable operation |
| 9.1.4 | Run single instruction test | ADD test on hardware | Correct result |
| 9.1.5 | Run instruction suite | All 24 instructions on hardware | All pass |
| 9.1.6 | Run hazard tests | All hazard scenarios on hardware | All pass |
| 9.1.7 | Run program tests | Fibonacci, sort, etc. on hardware | All pass |

### 9.2 UART Test Harness

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 9.2.1 | Create Python UART test harness | Serial communication with UPduino | `/tools/uart_test.py` |
| 9.2.2 | Implement command protocol | Read/write memory, start execution | In `uart_test.py` |
| 9.2.3 | Implement hex upload | Send test program over UART | In `uart_test.py` |
| 9.2.4 | Implement result verification | Read registers/memory, check results | In `uart_test.py` |
| 9.2.5 | Create automated test runner | Run all tests via UART | `/tools/run_hw_tests.py` |

### 9.3 Boot Monitor

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 9.3.1 | Create monitor main loop | Command parser, dispatcher | `/sw/monitor/monitor.asm` |
| 9.3.2 | Implement 'r' command | Read memory: `r <addr>` | In `monitor.asm` |
| 9.3.3 | Implement 'w' command | Write memory: `w <addr> <value>` | In `monitor.asm` |
| 9.3.4 | Implement 'd' command | Dump memory range: `d <start> <end>` | In `monitor.asm` |
| 9.3.5 | Implement 'g' command | Go (execute from address): `g <addr>` | In `monitor.asm` |
| 9.3.6 | Implement 'l' command | Load hex file over UART | In `monitor.asm` |
| 9.3.7 | Implement 'h' command | Help text | In `monitor.asm` |
| 9.3.8 | Implement hex input parsing | Parse hex addresses and values | In `monitor.asm` |
| 9.3.9 | Implement hex output formatting | Print values in hex | In `monitor.asm` |
| 9.3.10 | Implement UART I/O routines | `getchar`, `putchar`, `puts` | In `monitor.asm` |
| 9.3.11 | Implement boot banner | Print version on startup | In `monitor.asm` |
| 9.3.12 | Test monitor on hardware | All commands work correctly | Working monitor |

### 9.4 Final Validation

| Task ID | Task | Description | Deliverable |
|---------|------|-------------|-------------|
| 9.4.1 | Run full regression suite | All simulation tests pass | Test report |
| 9.4.2 | Run full hardware test suite | All hardware tests pass | Test report |
| 9.4.3 | Verify timing on hardware | Clock runs at 12 MHz | Scope measurement |
| 9.4.4 | Verify UART baud rate | 115200 baud correct | Scope measurement |
| 9.4.5 | Verify power consumption | Measure UPduino power draw | Measurement |
| 9.4.6 | Document known issues | Any deviations from spec | Issue list |
| 9.4.7 | Create final acceptance report | All criteria met | `/docs/acceptance-report.md` |

---

## Appendix A: Task Dependencies

```
1.x (Setup) ─────────────────────────────────────────────┐
                                                         │
2.1-2.2 (IF) ─────────┐                                  │
                      ├── 2.8 (Integration) ─────────────┤
2.3-2.4 (ID) ─────────┤                                  │
                      │                                  │
2.5 (EX) ─────────────┤                                  │
                      │                                  │
2.6 (MEM) ────────────┤                                  │
                      │                                  │
2.7 (WB) ─────────────┘                                  │
                                                         │
3.x (Memory) ────────────────────────────────────────────┤
                                                         │
4.x (Hazard) ────────────────────────────────────────────┤
                                                         │
5.x (Peripherals) ───────────────────────────────────────┤
                                                         │
                                                         ▼
7.x (Assembler) ────────────────────────────── 6.x (Tests)
                                                         │
                                                         ▼
                                              8.x (Synthesis)
                                                         │
                                                         ▼
                                              9.x (Validation)
```

---

## Appendix B: Acceptance Criteria Checklist

| ID | Criterion | Test Method | Status |
|----|-----------|-------------|--------|
| AC-1 | All 24 instructions pass individual tests | Simulation + Hardware | ☐ |
| AC-2 | EX→EX forwarding works (1-cycle RAW) | Hazard test | ☐ |
| AC-3 | MEM→EX forwarding works (2-cycle RAW) | Hazard test | ☐ |
| AC-4 | Load-use stall inserts 1 bubble | Hazard test | ☐ |
| AC-5 | Branch delay slot always executes | Control test | ☐ |
| AC-6 | Fibonacci computes 20 terms correctly | Program test | ☐ |
| AC-7 | UART echo works at 115200 baud | Hardware test | ☐ |
| AC-8 | Monitor boots and accepts commands | Hardware test | ☐ |
| AC-9 | Design fits in iCE40UP5K | Synthesis report | ☐ |
| AC-10 | Clock frequency ≥ 12 MHz | Timing report | ☐ |

---

## Appendix C: Estimated Effort

| Section | Tasks | Estimated Hours |
|---------|-------|-----------------|
| 1. Project Setup | 12 | 4 |
| 2. RTL Core Pipeline | 56 | 40 |
| 3. Memory Subsystem | 17 | 12 |
| 4. Hazard Unit | 17 | 16 |
| 5. Peripherals | 26 | 20 |
| 6. Testbench Infrastructure | 42 | 30 |
| 7. Assembler | 25 | 20 |
| 8. Integration & Synthesis | 16 | 12 |
| 9. Validation & Bring-up | 22 | 24 |
| **Total** | **233** | **178 hours** |

At 10-15 hours/week, expect 12-18 weeks to complete Phase 1.
