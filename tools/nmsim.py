#!/usr/bin/env python3
"""
Nano MIPS Reference Simulator (nmsim)

Instruction-accurate reference simulator for the Nano MIPS 16-bit ISA.
Used for co-simulation against RTL.
"""

import sys
import argparse
from dataclasses import dataclass
from typing import List, Optional, Tuple


# =============================================================================
# CONSTANTS
# =============================================================================

# R-type function codes (opcode = 0000)
R_FUNCS = {
    0b000: 'ADD',
    0b001: 'SUB',
    0b010: 'AND',
    0b011: 'OR',
    0b100: 'XOR',
    0b101: 'SLT',
    0b110: 'SLTU',
    0b111: 'JR',
}

# I-type opcodes
I_OPCODES = {
    0b0001: 'ADDI',
    0b0010: 'ANDI',
    0b0011: 'ORI',
    0b0100: 'XORI',
    0b0101: 'SLTI',
    0b0110: 'SLTIU',
    0b0111: 'LUI',
    0b1000: 'LW',
    0b1001: 'SW',
    0b1010: 'LB',
    0b1011: 'LBU',
    0b1100: 'SB',
    0b1101: 'BEQ',
    0b1110: 'BNE',
}

# J-type opcode
J_OPCODE = 0b1111


# =============================================================================
# MEMORY MODEL
# =============================================================================

class Memory:
    """64 KB byte-addressed memory, little-endian."""

    def __init__(self):
        self.data = bytearray(65536)  # 64 KB

    def reset(self):
        """Reset memory to all zeros."""
        self.data = bytearray(65536)

    def read_byte(self, addr: int) -> int:
        """Read a byte from memory."""
        addr = addr & 0xFFFF
        return self.data[addr]

    def write_byte(self, addr: int, value: int):
        """Write a byte to memory."""
        addr = addr & 0xFFFF
        self.data[addr] = value & 0xFF

    def read_word(self, addr: int) -> int:
        """Read a 16-bit word from memory (little-endian)."""
        addr = addr & 0xFFFF
        lo = self.data[addr]
        hi = self.data[(addr + 1) & 0xFFFF]
        return (hi << 8) | lo

    def write_word(self, addr: int, value: int):
        """Write a 16-bit word to memory (little-endian)."""
        addr = addr & 0xFFFF
        self.data[addr] = value & 0xFF
        self.data[(addr + 1) & 0xFFFF] = (value >> 8) & 0xFF

    def load_hex(self, filename: str):
        """Load a Verilog $readmemh format hex file."""
        addr = 0
        with open(filename, 'r') as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith('//'):
                    continue

                # Handle @address directives
                if line.startswith('@'):
                    addr = int(line[1:], 16)
                    continue

                # Parse hex values
                for part in line.split():
                    if part.startswith('//'):
                        break
                    try:
                        value = int(part, 16)
                        self.write_word(addr, value)
                        addr += 2
                    except ValueError:
                        pass


# =============================================================================
# REGISTER FILE
# =============================================================================

class RegisterFile:
    """8 x 16-bit register file with r0 hardwired to zero."""

    def __init__(self):
        self.regs = [0] * 8

    def reset(self):
        """Reset all registers to zero."""
        self.regs = [0] * 8

    def read(self, reg: int) -> int:
        """Read a register value."""
        if reg == 0:
            return 0
        return self.regs[reg & 0x7]

    def write(self, reg: int, value: int):
        """Write a register value (r0 writes are ignored)."""
        if reg != 0:
            self.regs[reg & 0x7] = value & 0xFFFF

    def get_all(self) -> List[int]:
        """Get all register values."""
        return [0] + self.regs[1:]


# =============================================================================
# INSTRUCTION DECODER
# =============================================================================

@dataclass
class DecodedInstruction:
    """Decoded instruction fields."""
    raw: int
    opcode: int
    mnemonic: str

    # R-type fields
    rd: int = 0
    rs: int = 0
    rt: int = 0
    func: int = 0

    # I-type fields
    imm6: int = 0
    imm6_sext: int = 0  # Sign-extended
    imm6_zext: int = 0  # Zero-extended

    # J-type fields
    target11: int = 0
    link: bool = False

    def __str__(self) -> str:
        return f"{self.mnemonic:5} (0x{self.raw:04X})"


def sign_extend_6(value: int) -> int:
    """Sign-extend a 6-bit value to 16 bits."""
    if value & 0x20:  # Bit 5 is sign bit
        return value | 0xFFC0
    return value


def sign_extend_8(value: int) -> int:
    """Sign-extend an 8-bit value to 16 bits."""
    if value & 0x80:
        return value | 0xFF00
    return value


def to_signed_16(value: int) -> int:
    """Convert unsigned 16-bit to signed."""
    value = value & 0xFFFF
    if value & 0x8000:
        return value - 0x10000
    return value


def decode(instruction: int) -> DecodedInstruction:
    """Decode a 16-bit instruction."""
    opcode = (instruction >> 12) & 0xF

    if opcode == 0b0000:
        # R-type
        rd = (instruction >> 9) & 0x7
        rs = (instruction >> 6) & 0x7
        rt = (instruction >> 3) & 0x7
        func = instruction & 0x7
        mnemonic = R_FUNCS.get(func, 'UNKNOWN')

        return DecodedInstruction(
            raw=instruction,
            opcode=opcode,
            mnemonic=mnemonic,
            rd=rd,
            rs=rs,
            rt=rt,
            func=func
        )

    elif opcode == J_OPCODE:
        # J-type
        link = bool((instruction >> 11) & 0x1)
        target11 = instruction & 0x7FF
        mnemonic = 'JAL' if link else 'J'

        return DecodedInstruction(
            raw=instruction,
            opcode=opcode,
            mnemonic=mnemonic,
            target11=target11,
            link=link
        )

    else:
        # I-type
        rd = (instruction >> 9) & 0x7
        rs = (instruction >> 6) & 0x7
        imm6 = instruction & 0x3F
        mnemonic = I_OPCODES.get(opcode, 'UNKNOWN')

        return DecodedInstruction(
            raw=instruction,
            opcode=opcode,
            mnemonic=mnemonic,
            rd=rd,
            rs=rs,
            imm6=imm6,
            imm6_sext=sign_extend_6(imm6) & 0xFFFF,
            imm6_zext=imm6
        )


# =============================================================================
# SIMULATOR CORE
# =============================================================================

class NanoMIPSSimulator:
    """Instruction-accurate simulator for Nano MIPS."""

    def __init__(self):
        self.mem = Memory()
        self.regs = RegisterFile()
        self.pc = 0
        self.cycle = 0
        self.halted = False

        # Delayed branch state
        self.delay_slot_active = False
        self.delay_slot_target = 0

        # Trace history
        self.trace_history: List[str] = []

    def reset(self):
        """Reset the simulator."""
        self.mem.reset()
        self.regs.reset()
        self.pc = 0
        self.cycle = 0
        self.halted = False
        self.delay_slot_active = False
        self.delay_slot_target = 0
        self.trace_history = []

    def load_program(self, filename: str):
        """Load a program from a hex file."""
        self.mem.load_hex(filename)

    def get_trace_line(self, inst: int) -> str:
        """Generate a trace line for co-simulation."""
        regs = self.regs.get_all()
        return (f"PC={self.pc:04X} INST={inst:04X} "
                f"R0={regs[0]:04X} R1={regs[1]:04X} R2={regs[2]:04X} R3={regs[3]:04X} "
                f"R4={regs[4]:04X} R5={regs[5]:04X} R6={regs[6]:04X} R7={regs[7]:04X}")

    def step(self, trace: bool = False) -> Optional[str]:
        """Execute one instruction. Returns trace line if tracing enabled."""
        if self.halted:
            return None

        # Fetch instruction
        inst = self.mem.read_word(self.pc)

        # Generate trace before execution (shows state at instruction fetch)
        trace_line = self.get_trace_line(inst) if trace else None

        # Decode
        decoded = decode(inst)

        # Calculate next PC (default: PC + 2)
        next_pc = (self.pc + 2) & 0xFFFF

        # Handle delayed branch from previous instruction
        if self.delay_slot_active:
            # Execute this instruction, then take the branch
            next_pc = self.delay_slot_target
            self.delay_slot_active = False

        # Execute based on instruction type
        take_branch = False
        branch_target = 0

        if decoded.opcode == 0b0000:
            # R-type
            rs_val = self.regs.read(decoded.rs)
            rt_val = self.regs.read(decoded.rt)

            if decoded.func == 0b000:  # ADD
                result = (rs_val + rt_val) & 0xFFFF
                self.regs.write(decoded.rd, result)

            elif decoded.func == 0b001:  # SUB
                result = (rs_val - rt_val) & 0xFFFF
                self.regs.write(decoded.rd, result)

            elif decoded.func == 0b010:  # AND
                result = rs_val & rt_val
                self.regs.write(decoded.rd, result)

            elif decoded.func == 0b011:  # OR
                result = rs_val | rt_val
                self.regs.write(decoded.rd, result)

            elif decoded.func == 0b100:  # XOR
                result = rs_val ^ rt_val
                self.regs.write(decoded.rd, result)

            elif decoded.func == 0b101:  # SLT (signed)
                rs_signed = to_signed_16(rs_val)
                rt_signed = to_signed_16(rt_val)
                result = 1 if rs_signed < rt_signed else 0
                self.regs.write(decoded.rd, result)

            elif decoded.func == 0b110:  # SLTU (unsigned)
                result = 1 if rs_val < rt_val else 0
                self.regs.write(decoded.rd, result)

            elif decoded.func == 0b111:  # JR
                # JR is a delayed branch
                take_branch = True
                branch_target = rs_val & 0xFFFE  # Ensure alignment

        elif decoded.opcode == J_OPCODE:
            # J-type: J or JAL
            # Target: { PC[15:12], target11, 1'b0 }
            # But we use the delay slot's PC for the upper bits
            delay_slot_pc = (self.pc + 2) & 0xFFFF
            branch_target = (delay_slot_pc & 0xF000) | (decoded.target11 << 1)

            if decoded.link:
                # JAL: r7 = PC + 4 (address after delay slot)
                return_addr = (self.pc + 4) & 0xFFFF
                self.regs.write(7, return_addr)

            take_branch = True

        else:
            # I-type
            rs_val = self.regs.read(decoded.rs)
            rd_val = self.regs.read(decoded.rd)  # For branches and stores

            if decoded.opcode == 0b0001:  # ADDI
                imm = to_signed_16(decoded.imm6_sext)
                result = (rs_val + imm) & 0xFFFF
                self.regs.write(decoded.rd, result)

            elif decoded.opcode == 0b0010:  # ANDI
                result = rs_val & decoded.imm6_zext
                self.regs.write(decoded.rd, result)

            elif decoded.opcode == 0b0011:  # ORI
                result = rs_val | decoded.imm6_zext
                self.regs.write(decoded.rd, result)

            elif decoded.opcode == 0b0100:  # XORI
                result = rs_val ^ decoded.imm6_zext
                self.regs.write(decoded.rd, result)

            elif decoded.opcode == 0b0101:  # SLTI (signed)
                rs_signed = to_signed_16(rs_val)
                imm_signed = to_signed_16(decoded.imm6_sext)
                result = 1 if rs_signed < imm_signed else 0
                self.regs.write(decoded.rd, result)

            elif decoded.opcode == 0b0110:  # SLTIU
                # Sign-extend immediate, then compare as unsigned
                imm_sext = decoded.imm6_sext
                result = 1 if rs_val < imm_sext else 0
                self.regs.write(decoded.rd, result)

            elif decoded.opcode == 0b0111:  # LUI
                # Load imm6 into bits [15:10], clear [9:0]
                result = (decoded.imm6 << 10) & 0xFFFF
                self.regs.write(decoded.rd, result)

            elif decoded.opcode == 0b1000:  # LW
                offset = to_signed_16(decoded.imm6_sext)
                addr = (rs_val + offset) & 0xFFFF
                value = self.mem.read_word(addr)
                self.regs.write(decoded.rd, value)

            elif decoded.opcode == 0b1001:  # SW
                offset = to_signed_16(decoded.imm6_sext)
                addr = (rs_val + offset) & 0xFFFF
                self.mem.write_word(addr, rd_val)

            elif decoded.opcode == 0b1010:  # LB (sign-extended)
                offset = to_signed_16(decoded.imm6_sext)
                addr = (rs_val + offset) & 0xFFFF
                value = self.mem.read_byte(addr)
                value = sign_extend_8(value) & 0xFFFF
                self.regs.write(decoded.rd, value)

            elif decoded.opcode == 0b1011:  # LBU (zero-extended)
                offset = to_signed_16(decoded.imm6_sext)
                addr = (rs_val + offset) & 0xFFFF
                value = self.mem.read_byte(addr)
                self.regs.write(decoded.rd, value)

            elif decoded.opcode == 0b1100:  # SB
                offset = to_signed_16(decoded.imm6_sext)
                addr = (rs_val + offset) & 0xFFFF
                self.mem.write_byte(addr, rd_val & 0xFF)

            elif decoded.opcode == 0b1101:  # BEQ
                if rs_val == rd_val:
                    # Branch offset is relative to PC+2, in words
                    offset = to_signed_16(decoded.imm6_sext)
                    branch_target = (self.pc + 2 + offset * 2) & 0xFFFF
                    take_branch = True

            elif decoded.opcode == 0b1110:  # BNE
                if rs_val != rd_val:
                    offset = to_signed_16(decoded.imm6_sext)
                    branch_target = (self.pc + 2 + offset * 2) & 0xFFFF
                    take_branch = True

        # Handle delayed branch setup
        if take_branch:
            self.delay_slot_active = True
            self.delay_slot_target = branch_target

        # Update PC
        self.pc = next_pc
        self.cycle += 1

        if trace_line:
            self.trace_history.append(trace_line)

        return trace_line

    def run(self, max_cycles: int = 1000, trace: bool = False) -> int:
        """Run until halted or max cycles reached. Returns cycle count."""
        cycles = 0
        while cycles < max_cycles and not self.halted:
            trace_line = self.step(trace)
            if trace and trace_line:
                print(trace_line)
            cycles += 1

            # Check for infinite loop (same instruction executing repeatedly)
            # This is a simple heuristic for detecting program completion
            if len(self.trace_history) >= 4:
                last_pcs = [line.split()[0] for line in self.trace_history[-4:]]
                if len(set(last_pcs)) == 1:
                    # Same PC for last 4 instructions - likely an infinite loop
                    break

        return cycles

    def dump_registers(self):
        """Print register dump."""
        regs = self.regs.get_all()
        print("Register File:")
        print("-" * 40)
        names = ['r0/zero', 'r1/at', 'r2/v0', 'r3/a1',
                 'r4/a2', 'r5/t0', 'r6/sp', 'r7/ra']
        for i, (name, val) in enumerate(zip(names, regs)):
            print(f"  {name:8} = 0x{val:04X} ({val:5d})")

    def dump_memory(self, addr: int, count: int = 16):
        """Print memory dump."""
        print(f"Memory at 0x{addr:04X}:")
        print("-" * 40)
        for i in range(0, count, 8):
            line_addr = addr + i
            values = [self.mem.read_byte(line_addr + j) for j in range(8)]
            hex_str = ' '.join(f"{v:02X}" for v in values)
            ascii_str = ''.join(chr(v) if 32 <= v < 127 else '.' for v in values)
            print(f"  {line_addr:04X}: {hex_str}  |{ascii_str}|")


# =============================================================================
# DISASSEMBLER
# =============================================================================

def disassemble(inst: int, pc: int = 0) -> str:
    """Disassemble a single instruction."""
    decoded = decode(inst)

    reg_names = ['r0', 'r1', 'r2', 'r3', 'r4', 'r5', 'r6', 'r7']

    if decoded.opcode == 0b0000:
        # R-type
        if decoded.func == 0b111:  # JR
            return f"JR {reg_names[decoded.rs]}"
        else:
            return f"{decoded.mnemonic} {reg_names[decoded.rd]}, {reg_names[decoded.rs]}, {reg_names[decoded.rt]}"

    elif decoded.opcode == J_OPCODE:
        # J-type
        delay_slot_pc = (pc + 2) & 0xFFFF
        target = (delay_slot_pc & 0xF000) | (decoded.target11 << 1)
        return f"{decoded.mnemonic} 0x{target:04X}"

    else:
        # I-type
        if decoded.opcode == 0b0111:  # LUI
            return f"LUI {reg_names[decoded.rd]}, {decoded.imm6}"

        elif decoded.opcode in (0b1000, 0b1001, 0b1010, 0b1011, 0b1100):  # Memory ops
            offset = to_signed_16(decoded.imm6_sext)
            return f"{decoded.mnemonic} {reg_names[decoded.rd]}, {offset}({reg_names[decoded.rs]})"

        elif decoded.opcode in (0b1101, 0b1110):  # Branches
            offset = to_signed_16(decoded.imm6_sext)
            target = (pc + 2 + offset * 2) & 0xFFFF
            return f"{decoded.mnemonic} {reg_names[decoded.rs]}, {reg_names[decoded.rd]}, 0x{target:04X}"

        else:
            # Other I-type (ADDI, etc.)
            if decoded.opcode in (0b0001, 0b0101, 0b0110):  # Signed immediate
                imm = to_signed_16(decoded.imm6_sext)
            else:
                imm = decoded.imm6_zext
            return f"{decoded.mnemonic} {reg_names[decoded.rd]}, {reg_names[decoded.rs]}, {imm}"


# =============================================================================
# COMMAND LINE INTERFACE
# =============================================================================

def main():
    parser = argparse.ArgumentParser(
        description='Nano MIPS Reference Simulator',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  nmsim.py program.hex --trace
  nmsim.py program.hex --max-cycles 1000 --dump-regs
  nmsim.py program.hex --dump-mem 0x1000
        """
    )

    parser.add_argument('program', help='Input hex file (Verilog $readmemh format)')
    parser.add_argument('--trace', action='store_true',
                        help='Print state after each instruction')
    parser.add_argument('--max-cycles', type=int, default=1000,
                        help='Stop after N cycles (default 1000)')
    parser.add_argument('--dump-regs', action='store_true',
                        help='Print final register state')
    parser.add_argument('--dump-mem', type=str,
                        help='Print memory at address (hex)')
    parser.add_argument('--dump-mem-count', type=int, default=16,
                        help='Number of bytes to dump (default 16)')
    parser.add_argument('--disasm', action='store_true',
                        help='Disassemble program instead of running')
    parser.add_argument('--disasm-count', type=int, default=32,
                        help='Number of instructions to disassemble (default 32)')

    args = parser.parse_args()

    # Create simulator and load program
    sim = NanoMIPSSimulator()

    try:
        sim.load_program(args.program)
    except FileNotFoundError:
        print(f"Error: File not found: {args.program}", file=sys.stderr)
        sys.exit(1)
    except Exception as e:
        print(f"Error loading program: {e}", file=sys.stderr)
        sys.exit(1)

    if args.disasm:
        # Disassemble mode
        print("Disassembly:")
        print("-" * 40)
        for i in range(args.disasm_count):
            addr = i * 2
            inst = sim.mem.read_word(addr)
            if inst == 0:
                continue
            asm = disassemble(inst, addr)
            print(f"{addr:04X}: {inst:04X}  {asm}")
        return

    # Run simulation
    cycles = sim.run(max_cycles=args.max_cycles, trace=args.trace)

    print(f"\nSimulation completed after {cycles} cycles")
    print(f"Final PC: 0x{sim.pc:04X}")

    if args.dump_regs:
        print()
        sim.dump_registers()

    if args.dump_mem:
        addr = int(args.dump_mem, 16) if args.dump_mem.startswith('0x') else int(args.dump_mem)
        print()
        sim.dump_memory(addr, args.dump_mem_count)


if __name__ == '__main__':
    main()
