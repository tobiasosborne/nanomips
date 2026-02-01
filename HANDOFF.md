# Handoff - 2026-02-01 (Session 4)

## What Was Done
- **ID Stage & Control Unit** (mips-r0.1x-3ym): Implemented complete instruction decode
  - control.v: Decodes all 24 instructions to control signals
  - stage_id.v: Field extraction, immediate extension, register read
  - id_ex_reg.v: Pipeline register with flush support
  - 24 control tests + 46 ID stage tests pass
  - Synthesizes to 277 LUTs + 112 DFFs (stage_id with embedded regfile)
  - ID/EX register: 104 LUTs + 103 DFFs

## Current State
- **6 issues closed**, IF and ID stages complete
- Pipeline: IF → ID stages fully implemented
- Ready for EX stage implementation (now unblocked!)

## Module Summary
| Module | Tests | Resources |
|--------|-------|-----------|
| regfile.v | 12 pass | 112 DFFs + 239 LUTs |
| imem.v | 8 pass | EBR (2KB) |
| dmem.v | 14 pass | 1 SPRAM (32KB) |
| pc_reg.v | 18 pass | ~20 LUTs |
| stage_if.v + if_id_reg.v | 7 pass | 50 LUTs + 16 DFFs |
| control.v | 24 pass | ~100 LUTs (combinational) |
| stage_id.v | 46 pass | 277 LUTs + 112 DFFs |
| id_ex_reg.v | - | 104 LUTs + 103 DFFs |

## Control Signals Generated
- alu_op[3:0]: ALU operation code
- alu_src: 0=rt_val, 1=immediate
- mem_read, mem_write: Memory access
- mem_byte, mem_unsigned: Byte operations (LB/LBU/SB)
- reg_write, mem_to_reg: Writeback control
- branch, branch_ne: Branch instructions
- jump, jump_reg, link: Jump control

## Next Steps
Ready issues:
1. `mips-r0.1x-rh0` - Execute Stage & ALU (now unblocked!)
2. `mips-r0.1x-ikn` - Memory Bus & Address Decoder
3. `mips-r0.1x-9o9` - UART Peripheral
4. `mips-r0.1x-e2u` - Assembler

**Recommended**: EX Stage next to continue pipeline flow.

## Hardware Test
- `id_test.v` running on UPduino - RGB LED shows decoded instruction type
- Green=ALU, Red=Memory, Blue=Control flow
- Cycles through all instruction types, verifying control unit decode
- Note: Uses simplified test (counter + combinational lookup) to avoid pipeline timing issues

## Test Commands
```bash
# ID Stage tests
iverilog -o build/tb_control.vvp -I rtl rtl/core/control.v tb/tb_control.v && vvp build/tb_control.vvp
iverilog -o build/tb_stage_id.vvp -I rtl rtl/core/control.v rtl/core/regfile.v rtl/core/stage_id.v tb/tb_stage_id.v && vvp build/tb_stage_id.vvp

# Previous tests
iverilog -o build/tb_pc_reg.vvp -I rtl rtl/core/pc_reg.v tb/tb_pc_reg.v && vvp build/tb_pc_reg.vvp
iverilog -o build/tb_regfile.vvp -I rtl rtl/core/regfile.v tb/tb_regfile.v && vvp build/tb_regfile.vvp
iverilog -o build/tb_dmem.vvp -I rtl rtl/mem/dmem.v tb/tb_dmem.v && vvp build/tb_dmem.vvp
```
