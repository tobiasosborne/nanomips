# Nano MIPS Specification

**Version**: 0.1  
**Status**: Draft  
**Target**: Lattice iCE40UP5K (UPduino v3.1)

---

## 1. Overview

Nano MIPS is a minimal 16-bit processor inspired by the MIPS architecture. It implements the smallest practical instruction set that is Turing complete and capable of running real programs. The design targets the iCE40UP5K FPGA with approximately 5K logic cells and 32 KB of single-port RAM.

### 1.1 Design Goals

1. **Minimalism**: Smallest instruction set that supports structured programming
2. **Regularity**: Consistent instruction encoding, no special cases
3. **Pipelineable**: Clean 5-stage pipeline without architectural hazards
4. **Practicality**: Sufficient to implement a monitor, assembler, and simple OS

### 1.2 Non-Goals

- Binary compatibility with MIPS I/II/III
- Floating point
- Virtual memory
- Multiprocessing support
- Backward compatibility with any existing ISA

### 1.3 Architectural Summary

| Parameter | Value |
|-----------|-------|
| Data width | 16 bits |
| Instruction width | 16 bits |
| Address space | 64 KB (16-bit addresses) |
| Byte addressing | Yes |
| Endianness | Little-endian |
| Registers | 8 general-purpose, 16-bit |
| Pipeline | 5 stages (IF, ID, EX, MEM, WB) |
| Branch model | Delayed (1 delay slot) |

---

## 2. Programmer's Model

### 2.1 General-Purpose Registers

Nano MIPS has 8 general-purpose registers, each 16 bits wide. Register 0 is hardwired to zero.

| Register | Name | Description | Calling Convention |
|----------|------|-------------|-------------------|
| r0 | zero | Hardwired zero | — |
| r1 | at | Assembler temporary | Caller-saved |
| r2 | v0 | Return value / argument 0 | Caller-saved |
| r3 | a1 | Argument 1 | Caller-saved |
| r4 | a2 | Argument 2 | Caller-saved |
| r5 | t0 | Temporary | Caller-saved |
| r6 | sp | Stack pointer | Callee-saved |
| r7 | ra | Return address | Callee-saved |

#### 2.1.1 Register r0 (zero)

Register r0 always reads as zero. Writes to r0 are ignored. This provides a constant zero without requiring an immediate field and enables several pseudo-instructions.

#### 2.1.2 Register r7 (ra)

The JAL instruction unconditionally writes the return address to r7. This is not configurable.

### 2.2 Program Counter

The program counter (PC) is a 16-bit register containing the address of the currently executing instruction. The PC is always aligned to a 2-byte boundary; bit 0 is architecturally zero.

After reset, PC = 0x0000.

### 2.3 No Status/Flag Register

Nano MIPS has no condition code or status register. All comparisons produce results in general-purpose registers via SLT/SLTU. Branches compare register values directly.

---

## 3. Memory Model

### 3.1 Address Space

The processor implements a 16-bit byte-addressed memory space (64 KB). All memory accesses are aligned:

| Access Type | Alignment Requirement |
|-------------|----------------------|
| Instruction fetch | 2-byte aligned |
| Word load/store (LW/SW) | 2-byte aligned |
| Byte load/store (LB/LBU/SB) | None |

Unaligned word access is **undefined behavior**. The implementation may produce incorrect results, hang, or behave unpredictably.

### 3.2 Memory Map

The following memory map is the reference implementation for UPduino v3.1:

```
0x0000 - 0x07FF   Instruction memory (2 KB, block RAM)
0x0800 - 0x0FFF   Reserved
0x1000 - 0x8FFF   Data memory (32 KB, SPRAM)
0x9000 - 0xEFFF   Reserved (unmapped)
0xF000 - 0xF00F   UART registers
0xF010 - 0xF01F   GPIO registers
0xF020 - 0xFFFF   Reserved (I/O expansion)
```

#### 3.2.1 Instruction Memory (0x0000 - 0x07FF)

2 KB of read-only instruction memory implemented in block RAM. Initialized at synthesis time or via external programmer. The processor fetches instructions exclusively from this region.

Executing from other regions is **undefined behavior**.

#### 3.2.2 Data Memory (0x1000 - 0x8FFF)

32 KB of read-write data memory implemented in SPRAM. Used for stack, heap, and static data. Uninitialized at reset; contents are undefined.

#### 3.2.3 UART Registers (0xF000 - 0xF00F)

| Address | Register | R/W | Description |
|---------|----------|-----|-------------|
| 0xF000 | UART_DATA | R/W | Transmit/receive data (8 bits, upper 8 bits read as zero) |
| 0xF002 | UART_STATUS | R | Status register |
| 0xF004 | UART_BAUD | R/W | Baud rate divisor |
| 0xF006 - 0xF00F | — | — | Reserved |

**UART_STATUS bits**:
| Bit | Name | Description |
|-----|------|-------------|
| 0 | TX_READY | 1 = transmitter ready for new byte |
| 1 | RX_VALID | 1 = received byte available |
| 2-15 | — | Reserved (read as zero) |

#### 3.2.4 GPIO Registers (0xF010 - 0xF01F)

| Address | Register | R/W | Description |
|---------|----------|-----|-------------|
| 0xF010 | GPIO_OUT | R/W | Output data |
| 0xF012 | GPIO_IN | R | Input data |
| 0xF014 | GPIO_DIR | R/W | Direction (1 = output, 0 = input) |
| 0xF016 - 0xF01F | — | — | Reserved |

### 3.3 Endianness

Nano MIPS is **little-endian**. For a 16-bit word stored at address A:
- Byte at address A contains bits [7:0] (least significant)
- Byte at address A+1 contains bits [15:8] (most significant)

---

## 4. Instruction Formats

All instructions are 16 bits wide. There are three formats:

### 4.1 R-Type (Register)

Used for register-to-register operations.

```
15  12 11   9 8    6 5    3 2    0
+------+------+------+------+------+
| 0000 |  rd  |  rs  |  rt  | func |
+------+------+------+------+------+
   4      3      3      3      3
```

| Field | Bits | Description |
|-------|------|-------------|
| opcode | [15:12] | Always 0000 for R-type |
| rd | [11:9] | Destination register |
| rs | [8:6] | Source register 1 |
| rt | [5:3] | Source register 2 |
| func | [2:0] | Function selector |

### 4.2 I-Type (Immediate)

Used for immediate operations, loads, stores, and branches.

```
15  12 11   9 8    6 5          0
+------+------+------+------------+
|  op  |  rd  |  rs  |   imm6     |
+------+------+------+------------+
   4      3      3        6
```

| Field | Bits | Description |
|-------|------|-------------|
| opcode | [15:12] | Operation code |
| rd | [11:9] | Destination register (or second source for branches/stores) |
| rs | [8:6] | Source register |
| imm6 | [5:0] | 6-bit immediate value |

#### 4.2.1 Immediate Interpretation

The 6-bit immediate is interpreted differently depending on the instruction:

| Instruction | Interpretation | Range |
|-------------|----------------|-------|
| ADDI | Sign-extended to 16 bits | -32 to +31 |
| ANDI, ORI, XORI | Zero-extended to 16 bits | 0 to 63 |
| LW, SW, LB, LBU, SB | Sign-extended byte offset | -32 to +31 |
| BEQ, BNE | Sign-extended word offset | -32 to +31 words |
| LUI | Placed in bits [15:10] | Upper 6 bits |
| SLTI | Sign-extended to 16 bits | -32 to +31 |
| SLTIU | Sign-extended, then unsigned compare | -32 to +31 (as unsigned) |

### 4.3 J-Type (Jump)

Used for unconditional jumps.

```
15  12 11                       0
+------+-------------------------+
|  op  |        target12         |
+------+-------------------------+
   4              12
```

| Field | Bits | Description |
|-------|------|-------------|
| opcode | [15:12] | Operation code (0111 or 1000) |
| target12 | [11:0] | 12-bit target address field |

#### 4.3.1 Jump Target Calculation

The jump target is computed as:
```
target_address = { PC[15:13], target12, 1'b0 }
```

The 12-bit field is concatenated with the upper 3 bits of the PC (of the instruction in the delay slot) and a trailing zero (word alignment). This provides a 13-bit word-aligned address within each 8 KB region.

To jump outside the current 8 KB region, use JR with a register containing the full 16-bit target.

---

## 5. Instruction Set

### 5.1 Instruction Summary

| Opcode | Mnemonic | Format | Description |
|--------|----------|--------|-------------|
| 0000 | (R-type) | R | Register operations (see func) |
| 0001 | ADDI | I | Add immediate |
| 0010 | ANDI | I | AND immediate |
| 0011 | ORI | I | OR immediate |
| 0100 | XORI | I | XOR immediate |
| 0101 | SLTI | I | Set less than immediate (signed) |
| 0110 | SLTIU | I | Set less than immediate (unsigned) |
| 0111 | LUI | I | Load upper immediate |
| 1000 | LW | I | Load word |
| 1001 | SW | I | Store word |
| 1010 | LB | I | Load byte (sign-extended) |
| 1011 | LBU | I | Load byte (zero-extended) |
| 1100 | SB | I | Store byte |
| 1101 | BEQ | I | Branch if equal |
| 1110 | BNE | I | Branch if not equal |
| 1111 | J/JAL | J | Jump / Jump and link |

### 5.2 R-Type Instructions (Opcode 0000)

| Func | Mnemonic | Operation |
|------|----------|-----------|
| 000 | ADD | rd ← rs + rt |
| 001 | SUB | rd ← rs - rt |
| 010 | AND | rd ← rs & rt |
| 011 | OR | rd ← rs \| rt |
| 100 | XOR | rd ← rs ^ rt |
| 101 | SLT | rd ← (rs < rt) ? 1 : 0 (signed) |
| 110 | SLTU | rd ← (rs < rt) ? 1 : 0 (unsigned) |
| 111 | JR | PC ← rs (rd, rt ignored) |

### 5.3 Detailed Instruction Descriptions

---

#### ADD — Add

**Format**: R-type  
**Assembler**: `ADD rd, rs, rt`  
**Encoding**: `0000 ddd sss ttt 000`  
**Operation**: `rd ← rs + rt`

Adds the contents of rs and rt, storing the result in rd. Overflow is ignored; the result wraps modulo 2^16.

---

#### SUB — Subtract

**Format**: R-type  
**Assembler**: `SUB rd, rs, rt`  
**Encoding**: `0000 ddd sss ttt 001`  
**Operation**: `rd ← rs - rt`

Subtracts rt from rs, storing the result in rd. Overflow is ignored; the result wraps modulo 2^16.

---

#### AND — Bitwise AND

**Format**: R-type  
**Assembler**: `AND rd, rs, rt`  
**Encoding**: `0000 ddd sss ttt 010`  
**Operation**: `rd ← rs & rt`

Performs bitwise AND of rs and rt, storing the result in rd.

---

#### OR — Bitwise OR

**Format**: R-type  
**Assembler**: `OR rd, rs, rt`  
**Encoding**: `0000 ddd sss ttt 011`  
**Operation**: `rd ← rs | rt`

Performs bitwise OR of rs and rt, storing the result in rd.

---

#### XOR — Bitwise XOR

**Format**: R-type  
**Assembler**: `XOR rd, rs, rt`  
**Encoding**: `0000 ddd sss ttt 100`  
**Operation**: `rd ← rs ^ rt`

Performs bitwise exclusive OR of rs and rt, storing the result in rd.

---

#### SLT — Set Less Than (Signed)

**Format**: R-type  
**Assembler**: `SLT rd, rs, rt`  
**Encoding**: `0000 ddd sss ttt 101`  
**Operation**: `rd ← (rs <ₛ rt) ? 1 : 0`

Compares rs and rt as signed two's complement integers. Sets rd to 1 if rs < rt, otherwise sets rd to 0.

---

#### SLTU — Set Less Than (Unsigned)

**Format**: R-type  
**Assembler**: `SLTU rd, rs, rt`  
**Encoding**: `0000 ddd sss ttt 110`  
**Operation**: `rd ← (rs <ᵤ rt) ? 1 : 0`

Compares rs and rt as unsigned integers. Sets rd to 1 if rs < rt, otherwise sets rd to 0.

---

#### JR — Jump Register

**Format**: R-type  
**Assembler**: `JR rs`  
**Encoding**: `0000 000 sss 000 111`  
**Operation**: `PC ← rs`

Transfers control to the address in rs. The rd and rt fields should be encoded as zero but are ignored.

**Delay slot**: The instruction immediately following JR is executed before the jump takes effect.

**Alignment**: If rs[0] ≠ 0, behavior is undefined.

---

#### ADDI — Add Immediate

**Format**: I-type  
**Assembler**: `ADDI rd, rs, imm`  
**Encoding**: `0001 ddd sss iiiiii`  
**Operation**: `rd ← rs + sign_extend(imm6)`

Adds the sign-extended 6-bit immediate to rs, storing the result in rd.

---

#### ANDI — AND Immediate

**Format**: I-type  
**Assembler**: `ANDI rd, rs, imm`  
**Encoding**: `0010 ddd sss iiiiii`  
**Operation**: `rd ← rs & zero_extend(imm6)`

ANDs rs with the zero-extended 6-bit immediate, storing the result in rd.

---

#### ORI — OR Immediate

**Format**: I-type  
**Assembler**: `ORI rd, rs, imm`  
**Encoding**: `0011 ddd sss iiiiii`  
**Operation**: `rd ← rs | zero_extend(imm6)`

ORs rs with the zero-extended 6-bit immediate, storing the result in rd.

---

#### XORI — XOR Immediate

**Format**: I-type  
**Assembler**: `XORI rd, rs, imm`  
**Encoding**: `0100 ddd sss iiiiii`  
**Operation**: `rd ← rs ^ zero_extend(imm6)`

XORs rs with the zero-extended 6-bit immediate, storing the result in rd.

---

#### SLTI — Set Less Than Immediate (Signed)

**Format**: I-type  
**Assembler**: `SLTI rd, rs, imm`  
**Encoding**: `0101 ddd sss iiiiii`  
**Operation**: `rd ← (rs <ₛ sign_extend(imm6)) ? 1 : 0`

Compares rs with the sign-extended immediate as signed integers. Sets rd to 1 if rs is less, otherwise 0.

---

#### SLTIU — Set Less Than Immediate (Unsigned)

**Format**: I-type  
**Assembler**: `SLTIU rd, rs, imm`  
**Encoding**: `0110 ddd sss iiiiii`  
**Operation**: `rd ← (rs <ᵤ sign_extend(imm6)) ? 1 : 0`

The immediate is sign-extended (to allow small negative offsets), then compared with rs as unsigned integers. Sets rd to 1 if rs is less, otherwise 0.

Note: The sign extension of the immediate before unsigned comparison matches MIPS convention.

---

#### LUI — Load Upper Immediate

**Format**: I-type  
**Assembler**: `LUI rd, imm`  
**Encoding**: `0111 ddd 000 iiiiii`  
**Operation**: `rd ← imm6 << 10`

Loads the 6-bit immediate into bits [15:10] of rd, clearing bits [9:0].

Use with ORI to construct arbitrary 16-bit constants:
```
LUI  r1, 0x3F      # r1 = 0xFC00
ORI  r1, r1, 0x3F  # r1 = 0xFC3F
```

Note: The rs field should be encoded as zero but is ignored.

---

#### LW — Load Word

**Format**: I-type  
**Assembler**: `LW rd, imm(rs)`  
**Encoding**: `1000 ddd sss iiiiii`  
**Operation**: `rd ← mem16[rs + sign_extend(imm6)]`

Loads a 16-bit word from memory at address (rs + offset) into rd. The effective address must be 2-byte aligned.

---

#### SW — Store Word

**Format**: I-type  
**Assembler**: `SW rd, imm(rs)`  
**Encoding**: `1001 ddd sss iiiiii`  
**Operation**: `mem16[rs + sign_extend(imm6)] ← rd`

Stores the 16-bit value in rd to memory at address (rs + offset). The effective address must be 2-byte aligned.

Note: rd is the source of data (not destination). This matches MIPS convention where the rt field provides store data.

---

#### LB — Load Byte (Sign-Extended)

**Format**: I-type  
**Assembler**: `LB rd, imm(rs)`  
**Encoding**: `1010 ddd sss iiiiii`  
**Operation**: `rd ← sign_extend(mem8[rs + sign_extend(imm6)])`

Loads an 8-bit byte from memory and sign-extends it to 16 bits.

---

#### LBU — Load Byte (Zero-Extended)

**Format**: I-type  
**Assembler**: `LBU rd, imm(rs)`  
**Encoding**: `1011 ddd sss iiiiii`  
**Operation**: `rd ← zero_extend(mem8[rs + sign_extend(imm6)])`

Loads an 8-bit byte from memory and zero-extends it to 16 bits.

---

#### SB — Store Byte

**Format**: I-type  
**Assembler**: `SB rd, imm(rs)`  
**Encoding**: `1100 ddd sss iiiiii`  
**Operation**: `mem8[rs + sign_extend(imm6)] ← rd[7:0]`

Stores the low 8 bits of rd to memory.

---

#### BEQ — Branch if Equal

**Format**: I-type  
**Assembler**: `BEQ rs, rd, offset`  
**Encoding**: `1101 ddd sss iiiiii`  
**Operation**: `if (rs == rd) PC ← PC + 2 + sign_extend(imm6) × 2`

Compares rs and rd. If equal, branches to PC + 2 + (offset × 2), where offset is the sign-extended immediate.

**Delay slot**: The instruction immediately following BEQ is always executed, regardless of whether the branch is taken.

**Branch range**: -64 to +62 bytes relative to the delay slot instruction (-32 to +31 words).

---

#### BNE — Branch if Not Equal

**Format**: I-type  
**Assembler**: `BNE rs, rd, offset`  
**Encoding**: `1110 ddd sss iiiiii`  
**Operation**: `if (rs != rd) PC ← PC + 2 + sign_extend(imm6) × 2`

Compares rs and rd. If not equal, branches to PC + 2 + (offset × 2).

**Delay slot**: Same as BEQ.

---

#### J — Jump

**Format**: J-type  
**Assembler**: `J target`  
**Encoding**: `1111 0 ttttttttttt`  
**Operation**: `PC ← { PC[15:13], target12, 1'b0 }`

Unconditionally jumps to the target address. The target is computed by concatenating the upper 3 bits of the PC (of the delay slot instruction) with the 12-bit target field and a trailing zero.

**Delay slot**: The instruction immediately following J is always executed.

**Encoding note**: Bit 11 of the instruction (the MSB of target12) distinguishes J from JAL. For J, this bit is 0, giving an effective 11-bit target field with implied bit 11 = 0.

Actually, let me revise: We need a cleaner encoding.

**Revised J-type encoding**:
- Opcode 1111, bit 11 = 0: J (target in bits [10:0], left-shifted by 1)
- Opcode 1111, bit 11 = 1: JAL (target in bits [10:0], left-shifted by 1)

```
J:   1111 0 ttttttttttt    target = { PC[15:12], imm11, 1'b0 }
JAL: 1111 1 ttttttttttt    target = { PC[15:12], imm11, 1'b0 }, r7 ← PC + 4
```

This gives an 11-bit immediate, addressing 2K words (4 KB) per 4 KB region.

---

#### JAL — Jump and Link

**Format**: J-type  
**Assembler**: `JAL target`  
**Encoding**: `1111 1 ttttttttttt`  
**Operation**: 
```
r7 ← PC + 4
PC ← { PC[15:12], target11, 1'b0 }
```

Unconditionally jumps to the target address and stores the return address (address of instruction after the delay slot) in r7.

**Delay slot**: The instruction immediately following JAL is always executed.

---

## 6. Pipeline Architecture

### 6.1 Pipeline Stages

Nano MIPS implements a classic 5-stage pipeline:

```
┌────┐   ┌────┐   ┌────┐   ┌────┐   ┌────┐
│ IF │──▶│ ID │──▶│ EX │──▶│MEM │──▶│ WB │
└────┘   └────┘   └────┘   └────┘   └────┘
```

| Stage | Name | Function |
|-------|------|----------|
| IF | Instruction Fetch | Fetch instruction from memory; compute next PC |
| ID | Instruction Decode | Decode instruction; read register file; detect hazards |
| EX | Execute | ALU operation; compute branch target; evaluate branch condition |
| MEM | Memory Access | Read/write data memory |
| WB | Write Back | Write result to register file |

### 6.2 Pipeline Registers

Between each pair of stages, pipeline registers hold the intermediate state:

**IF/ID Register**:
- `ir` — 16-bit instruction
- `pc_plus_2` — PC + 2 (for branch offset calculation)

**ID/EX Register**:
- `rs_val` — Value read from rs
- `rt_val` — Value read from rt (rd field for stores/branches)
- `imm_ext` — Sign/zero-extended immediate
- `rd_addr` — Destination register address (3 bits)
- `alu_op` — ALU operation selector
- `mem_read` — Memory read enable
- `mem_write` — Memory write enable
- `reg_write` — Register write enable
- `mem_to_reg` — Select memory data for writeback
- `branch` — Branch instruction flag
- `jump` — Jump instruction flag
- `jump_reg` — JR instruction flag
- `link` — JAL instruction flag

**EX/MEM Register**:
- `alu_result` — ALU output
- `rt_val` — Store data (forwarded from ID/EX)
- `rd_addr` — Destination register address
- `mem_read`, `mem_write`, `reg_write`, `mem_to_reg` — Control signals

**MEM/WB Register**:
- `alu_result` — ALU output (for non-load instructions)
- `mem_data` — Data read from memory
- `rd_addr` — Destination register address
- `reg_write`, `mem_to_reg` — Control signals

### 6.3 Data Hazards

#### 6.3.1 RAW Hazards (Read After Write)

When an instruction reads a register that a preceding instruction writes:

```
ADD r1, r2, r3    ; writes r1 in cycle 5
SUB r4, r1, r5    ; reads r1 in cycle 3 — hazard!
```

**Resolution**: Forwarding (bypassing).

- **EX hazard**: Forward from EX/MEM.alu_result to EX stage input
- **MEM hazard**: Forward from MEM/WB.result to EX stage input

Forwarding conditions:
```
EX hazard:
  EX/MEM.reg_write AND
  EX/MEM.rd_addr ≠ 0 AND
  EX/MEM.rd_addr == ID/EX.rs_addr (or rt_addr)

MEM hazard:
  MEM/WB.reg_write AND
  MEM/WB.rd_addr ≠ 0 AND
  NOT (EX hazard for same register) AND
  MEM/WB.rd_addr == ID/EX.rs_addr (or rt_addr)
```

#### 6.3.2 Load-Use Hazard

When an instruction immediately following a load uses the loaded value:

```
LW  r1, 0(r2)    ; data available after MEM stage
ADD r3, r1, r4   ; needs r1 in EX stage — cannot forward!
```

**Resolution**: Stall for one cycle.

Detection in ID stage:
```
ID/EX.mem_read AND
(ID/EX.rd_addr == IF/ID.rs_addr OR ID/EX.rd_addr == IF/ID.rt_addr)
```

On detection:
- Insert bubble (NOP) into ID/EX register
- Stall IF/ID register (keep same instruction)
- Stall PC (do not advance)

### 6.4 Control Hazards

#### 6.4.1 Branches

Branches are resolved in the EX stage. The branch delay slot (instruction after the branch) is always executed, regardless of branch outcome.

**Pipeline behavior**:
```
Cycle:     1    2    3    4    5    6    7
BEQ:      IF   ID   EX  MEM   WB
delay:         IF   ID   EX  MEM   WB
target:             IF   ID   EX  MEM   WB   (if taken)
fall-thru:          IF   ID   EX  MEM   WB   (if not taken)
```

The branch target is computed in EX and used for the fetch in cycle 4. The delay slot instruction (fetched in cycle 2) completes normally.

**Software responsibility**: The compiler/assembler must fill the delay slot with a useful instruction or NOP.

#### 6.4.2 Jumps (J, JAL)

Jump target is known in ID stage (extracted from instruction). One delay slot.

```
Cycle:     1    2    3    4    5
J:        IF   ID   EX  MEM   WB
delay:         IF   ID   EX  MEM   WB
target:             IF   ID   EX  MEM  WB
```

#### 6.4.3 Jump Register (JR)

JR requires the register value, which may need forwarding. If the value is not yet available (e.g., preceded by a load), a stall is required.

```
LW  r7, 0(r1)    ; r7 available after MEM
JR  r7           ; needs r7 in ID — stall 2 cycles
```

The delay slot instruction still executes.

### 6.5 Structural Hazards

The reference implementation uses separate instruction and data memories (Harvard architecture), eliminating memory structural hazards.

The register file supports two reads and one write per cycle. Write occurs in the first half of the cycle; reads occur in the second half. This eliminates WB→ID hazards.

---

## 7. Reset and Initialization

### 7.1 Reset Behavior

On assertion of reset:
1. PC is set to 0x0000
2. All pipeline registers are cleared
3. Register file contents are undefined (not cleared)
4. Data memory contents are undefined

### 7.2 Boot Sequence

After reset, the processor begins fetching from address 0x0000. The instruction memory should contain valid code at this address.

Typical boot code initializes the stack pointer and jumps to the main program:

```
; Boot vector at 0x0000
    LUI  r6, 0x20       ; sp = 0x8000 (top of SPRAM)
    ORI  r6, r6, 0x00
    J    main
    NOP                 ; delay slot
```

---

## 8. Pseudo-Instructions

The assembler should support the following pseudo-instructions, which expand to one or more real instructions:

| Pseudo | Expansion | Description |
|--------|-----------|-------------|
| `NOP` | `ADD r0, r0, r0` | No operation |
| `MOV rd, rs` | `ADD rd, rs, r0` | Copy register |
| `LI rd, imm16` | `LUI rd, hi6` + `ORI rd, rd, lo6` | Load 16-bit immediate |
| `LA rd, label` | `LUI rd, hi6` + `ORI rd, rd, lo6` | Load address |
| `NOT rd, rs` | `XOR rd, rs, r0` then... | Requires -1 in a register; better: `XORI rd, rs, 0x3F` + more |
| `NEG rd, rs` | `SUB rd, r0, rs` | Two's complement negate |
| `B offset` | `BEQ r0, r0, offset` | Unconditional branch |
| `BGT rs, rt, off` | `SLT at, rt, rs` + `BNE at, r0, off` | Branch if greater than |
| `BLT rs, rt, off` | `SLT at, rs, rt` + `BNE at, r0, off` | Branch if less than |
| `BGE rs, rt, off` | `SLT at, rs, rt` + `BEQ at, r0, off` | Branch if greater or equal |
| `BLE rs, rt, off` | `SLT at, rt, rs` + `BEQ at, r0, off` | Branch if less or equal |
| `PUSH rd` | `ADDI sp, sp, -2` + `SW rd, 0(sp)` | Push to stack |
| `POP rd` | `LW rd, 0(sp)` + `ADDI sp, sp, 2` | Pop from stack |
| `CALL label` | `JAL label` | Call subroutine |
| `RET` | `JR r7` | Return from subroutine |

Note: Some pseudo-instructions use r1 (at) as a temporary. Code should not rely on r1 being preserved across pseudo-instructions.

---

## 9. Calling Convention

### 9.1 Register Usage

| Register | Name | Saver | Usage |
|----------|------|-------|-------|
| r0 | zero | — | Always zero |
| r1 | at | Caller | Assembler temporary |
| r2 | v0 | Caller | Return value, argument 0 |
| r3 | a1 | Caller | Argument 1 |
| r4 | a2 | Caller | Argument 2 |
| r5 | t0 | Caller | Temporary |
| r6 | sp | Callee | Stack pointer |
| r7 | ra | Callee | Return address |

### 9.2 Function Call Protocol

**Caller responsibilities**:
1. Place up to 3 arguments in r2, r3, r4
2. Additional arguments pushed to stack (rightmost first)
3. Execute JAL (or JR for indirect calls)
4. After return, retrieve result from r2

**Callee responsibilities**:
1. Save r6 (sp) and r7 (ra) if modified
2. Allocate stack frame by decrementing sp
3. Execute function body
4. Place return value in r2
5. Restore saved registers
6. Deallocate stack frame
7. Execute JR r7 (in delay slot of nothing, or useful instruction)

### 9.3 Stack Frame

The stack grows downward (toward lower addresses). Example frame:

```
High addresses
        ┌─────────────────┐
        │ Argument 4+     │  ← Caller's frame
        ├─────────────────┤
        │ Saved ra        │  ← Current frame
        ├─────────────────┤
        │ Saved regs      │
        ├─────────────────┤
        │ Local variables │
        ├─────────────────┤
  sp ──▶│ (next free)     │
        └─────────────────┘
Low addresses
```

---

## 10. Instruction Encoding Summary

### 10.1 Complete Opcode Map

```
0000 — R-type (func determines operation)
0001 — ADDI
0010 — ANDI
0011 — ORI
0100 — XORI
0101 — SLTI
0110 — SLTIU
0111 — LUI
1000 — LW
1001 — SW
1010 — LB
1011 — LBU
1100 — SB
1101 — BEQ
1110 — BNE
1111 — J (bit 11 = 0) / JAL (bit 11 = 1)
```

### 10.2 R-type Function Map

```
000 — ADD
001 — SUB
010 — AND
011 — OR
100 — XOR
101 — SLT
110 — SLTU
111 — JR
```

### 10.3 Binary Encoding Reference

```
R-type:  0000 ddd sss ttt fff
ADDI:    0001 ddd sss iiiiii
ANDI:    0010 ddd sss iiiiii
ORI:     0011 ddd sss iiiiii
XORI:    0100 ddd sss iiiiii
SLTI:    0101 ddd sss iiiiii
SLTIU:   0110 ddd sss iiiiii
LUI:     0111 ddd 000 iiiiii
LW:      1000 ddd sss iiiiii
SW:      1001 ddd sss iiiiii
LB:      1010 ddd sss iiiiii
LBU:     1011 ddd sss iiiiii
SB:      1100 ddd sss iiiiii
BEQ:     1101 ddd sss iiiiii
BNE:     1110 ddd sss iiiiii
J:       1111 0 ttttttttttt
JAL:     1111 1 ttttttttttt
```

---

## 11. Implementation Notes

### 11.1 FPGA Resource Estimates (iCE40UP5K)

| Component | Estimated LCs | Notes |
|-----------|---------------|-------|
| Register file (8×16) | ~150 | Dual-port inferred |
| ALU (16-bit) | ~200 | Add/sub/logic/compare |
| Control unit | ~100 | Decode, control signals |
| Pipeline registers | ~300 | 5 stages worth |
| Hazard unit | ~150 | Forwarding, stall logic |
| PC/branch logic | ~100 | Next-PC muxing |
| Memory interface | ~100 | SPRAM/BRAM wrappers |
| UART | ~200 | TX and RX |
| **Total core** | ~1300 | Well within 5280 LC budget |

### 11.2 Memory Implementation

**Instruction memory**: Use EBR (embedded block RAM) configured as single-port ROM. Initialize from a memory initialization file (.hex or .mem).

**Data memory**: Use SPRAM (single-port RAM). The UP5K has 4 SPRAM blocks of 16K×4 bits each. Configure as 32K×16 using two blocks.

### 11.3 Clock Domain

The design uses a single clock domain. The UPduino v3.1 has a 12 MHz oscillator. Internal PLL can generate higher frequencies if needed, but 12 MHz is a reasonable starting point.

---

## 12. Revision History

| Version | Date | Changes |
|---------|------|---------|
| 0.1 | Draft | Initial specification |

---

## Appendix A: Example Programs

### A.1 Fibonacci Sequence

```
; Compute Fibonacci numbers, store in memory starting at 0x1000
; Assumes sp initialized

        LUI   r5, 0x04      ; r5 = 0x1000 (data base)
        ADD   r2, r0, r0    ; r2 = fib(0) = 0
        ADDI  r3, r0, 1     ; r3 = fib(1) = 1
        SW    r2, 0(r5)     ; store fib(0)
        SW    r3, 2(r5)     ; store fib(1)
        ADDI  r5, r5, 4     ; advance pointer
        ADDI  r4, r0, 10    ; r4 = loop counter

loop:   ADD   r1, r2, r3    ; r1 = fib(n-2) + fib(n-1)
        SW    r1, 0(r5)     ; store fib(n)
        ADD   r2, r3, r0    ; r2 = fib(n-1)
        ADD   r3, r1, r0    ; r3 = fib(n)
        ADDI  r5, r5, 2     ; advance pointer
        ADDI  r4, r4, -1    ; decrement counter
        BNE   r4, r0, loop  ; loop if counter != 0
        NOP                 ; delay slot

done:   BEQ   r0, r0, done  ; infinite loop
        NOP                 ; delay slot
```

### A.2 UART Echo

```
; Echo characters received on UART
UART_DATA   = 0xF000
UART_STATUS = 0xF002

        LUI   r5, 0x3C      ; r5 = 0xF000 (UART base)

poll:   LW    r1, 2(r5)     ; r1 = UART_STATUS
        ANDI  r1, r1, 2     ; check RX_VALID bit
        BEQ   r1, r0, poll  ; loop if no data
        NOP                 ; delay slot

        LW    r2, 0(r5)     ; r2 = received byte

wait_tx:LW    r1, 2(r5)     ; r1 = UART_STATUS
        ANDI  r1, r1, 1     ; check TX_READY bit
        BEQ   r1, r0, wait_tx
        NOP                 ; delay slot

        SW    r2, 0(r5)     ; transmit byte
        BEQ   r0, r0, poll  ; back to polling
        NOP                 ; delay slot
```

---

## Appendix B: Comparison with MIPS I

| Feature | MIPS I (R2000) | Nano MIPS |
|---------|----------------|-----------|
| Data width | 32 bits | 16 bits |
| Instruction width | 32 bits | 16 bits |
| Registers | 32 | 8 |
| Address space | 4 GB | 64 KB |
| Instructions | ~60 | 24 |
| Coprocessors | CP0-CP3 | None |
| Exceptions | Yes | No |
| Multiply/divide | Yes (HI/LO) | No |
| Branch delay slots | Yes | Yes |
| Load delay slots | Yes (MIPS I) | No (interlocked) |

---

## Appendix C: Future Extensions

Possible extensions for later revisions:

1. **Shift instructions**: SLL, SRL, SRA (currently omitted to save opcodes)
2. **Exception support**: Illegal instruction, syscall for OS traps
3. **Interrupt support**: External interrupt input, simple handler
4. **Multiply**: 8×8 or 16×16 using DSP blocks
5. **Extended addressing**: Bank switching for larger programs
6. **Cache**: Direct-mapped instruction cache for external memory
