#!/usr/bin/env python3
"""
Unit tests for Nano MIPS Assembler (nmasm)
"""

import unittest
import sys
import os

# Add the directory containing nmasm.py to the path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from nmasm import (
    Assembler, Lexer, ExpressionEvaluator, InstructionEncoder,
    PseudoExpander, SourceLine, AssemblyError, REGISTERS,
    R_FUNCS, I_OPCODES, J_OPCODE
)


class TestLexer(unittest.TestCase):
    """Test the lexer/tokenizer."""

    def setUp(self):
        self.lexer = Lexer()

    def test_empty_line(self):
        """Empty lines should be skipped."""
        lines = self.lexer.tokenize("\n\n\n")
        self.assertEqual(len(lines), 0)

    def test_comment_only(self):
        """Comment-only lines should be skipped."""
        lines = self.lexer.tokenize("; this is a comment")
        self.assertEqual(len(lines), 0)

    def test_hash_comment(self):
        """Hash comments should also be recognized."""
        lines = self.lexer.tokenize("# this is a comment")
        self.assertEqual(len(lines), 0)

    def test_label_only(self):
        """Label-only lines should be parsed."""
        lines = self.lexer.tokenize("loop:")
        self.assertEqual(len(lines), 1)
        self.assertEqual(lines[0].label, "LOOP")
        self.assertIsNone(lines[0].mnemonic)

    def test_instruction_only(self):
        """Simple instruction should be parsed."""
        lines = self.lexer.tokenize("ADD r1, r2, r3")
        self.assertEqual(len(lines), 1)
        self.assertIsNone(lines[0].label)
        self.assertEqual(lines[0].mnemonic, "ADD")
        self.assertEqual(lines[0].operands, ['r1', 'r2', 'r3'])

    def test_label_and_instruction(self):
        """Label + instruction on same line."""
        lines = self.lexer.tokenize("start: ADD r1, r2, r3")
        self.assertEqual(len(lines), 1)
        self.assertEqual(lines[0].label, "START")
        self.assertEqual(lines[0].mnemonic, "ADD")

    def test_memory_operand(self):
        """Memory operand syntax should be preserved."""
        lines = self.lexer.tokenize("LW r1, 4(r2)")
        self.assertEqual(len(lines), 1)
        self.assertEqual(lines[0].operands, ['r1', '4(r2)'])

    def test_negative_offset(self):
        """Negative memory offsets should work."""
        lines = self.lexer.tokenize("SW r3, -2(sp)")
        self.assertEqual(len(lines), 1)
        self.assertEqual(lines[0].operands, ['r3', '-2(sp)'])

    def test_inline_comment(self):
        """Comments after instruction should be stripped."""
        lines = self.lexer.tokenize("ADD r1, r2, r3 ; add them")
        self.assertEqual(len(lines), 1)
        self.assertEqual(lines[0].operands, ['r1', 'r2', 'r3'])

    def test_case_insensitive(self):
        """Mnemonics should be case-insensitive."""
        lines = self.lexer.tokenize("add R1, r2, R3")
        self.assertEqual(lines[0].mnemonic, "ADD")


class TestExpressionEvaluator(unittest.TestCase):
    """Test expression evaluation."""

    def setUp(self):
        self.symbols = {'FOO': 0x100, 'BAR': 0x200}
        self.evaluator = ExpressionEvaluator(self.symbols)

    def test_decimal(self):
        """Decimal numbers."""
        self.assertEqual(self.evaluator.evaluate("42", 1), 42)
        self.assertEqual(self.evaluator.evaluate("-10", 1), -10)

    def test_hex(self):
        """Hexadecimal numbers."""
        self.assertEqual(self.evaluator.evaluate("0x1000", 1), 0x1000)
        self.assertEqual(self.evaluator.evaluate("0xFF", 1), 255)
        self.assertEqual(self.evaluator.evaluate("0XAB", 1), 0xAB)

    def test_binary(self):
        """Binary numbers."""
        self.assertEqual(self.evaluator.evaluate("0b1010", 1), 10)
        self.assertEqual(self.evaluator.evaluate("0B1111", 1), 15)

    def test_symbol(self):
        """Symbol lookup."""
        self.assertEqual(self.evaluator.evaluate("FOO", 1), 0x100)
        self.assertEqual(self.evaluator.evaluate("bar", 1), 0x200)  # case insensitive

    def test_arithmetic(self):
        """Simple arithmetic expressions."""
        self.assertEqual(self.evaluator.evaluate("10 + 5", 1), 15)
        self.assertEqual(self.evaluator.evaluate("10 - 3", 1), 7)

    def test_invalid_expression(self):
        """Invalid expressions should raise error."""
        with self.assertRaises(AssemblyError):
            self.evaluator.evaluate("undefined_symbol", 1)


class TestInstructionEncoding(unittest.TestCase):
    """Test instruction encoding."""

    def setUp(self):
        self.symbols = {'LOOP': 0x0010, 'TARGET': 0x0100}
        self.encoder = InstructionEncoder(self.symbols)

    # =========================================================================
    # R-type instructions
    # =========================================================================

    def test_add(self):
        """ADD rd, rs, rt -> 0000 ddd sss ttt 000"""
        line = SourceLine(1, "ADD r1, r2, r3", None, "ADD", ['r1', 'r2', 'r3'])
        word = self.encoder.encode(line, 0)
        # r1=1, r2=2, r3=3, func=000
        # 0000 001 010 011 000 = 0x0298
        self.assertEqual(word, 0x0298)

    def test_sub(self):
        """SUB rd, rs, rt -> 0000 ddd sss ttt 001"""
        line = SourceLine(1, "SUB r4, r5, r6", None, "SUB", ['r4', 'r5', 'r6'])
        word = self.encoder.encode(line, 0)
        # r4=4, r5=5, r6=6, func=001
        # 0000 100 101 110 001 = 0x0971
        self.assertEqual(word, 0x0971)

    def test_and(self):
        """AND rd, rs, rt -> 0000 ddd sss ttt 010"""
        line = SourceLine(1, "AND r1, r1, r2", None, "AND", ['r1', 'r1', 'r2'])
        word = self.encoder.encode(line, 0)
        # r1=1, r1=1, r2=2, func=010
        # 0000 001 001 010 010 = 0x0252
        self.assertEqual(word, 0x0252)

    def test_or(self):
        """OR rd, rs, rt -> 0000 ddd sss ttt 011"""
        line = SourceLine(1, "OR r1, r2, r3", None, "OR", ['r1', 'r2', 'r3'])
        word = self.encoder.encode(line, 0)
        # 0000 001 010 011 011 = 0x029B
        self.assertEqual(word, 0x029B)

    def test_xor(self):
        """XOR rd, rs, rt -> 0000 ddd sss ttt 100"""
        line = SourceLine(1, "XOR r1, r2, r3", None, "XOR", ['r1', 'r2', 'r3'])
        word = self.encoder.encode(line, 0)
        # 0000 001 010 011 100 = 0x029C
        self.assertEqual(word, 0x029C)

    def test_slt(self):
        """SLT rd, rs, rt -> 0000 ddd sss ttt 101"""
        line = SourceLine(1, "SLT r1, r2, r3", None, "SLT", ['r1', 'r2', 'r3'])
        word = self.encoder.encode(line, 0)
        # 0000 001 010 011 101 = 0x029D
        self.assertEqual(word, 0x029D)

    def test_sltu(self):
        """SLTU rd, rs, rt -> 0000 ddd sss ttt 110"""
        line = SourceLine(1, "SLTU r1, r2, r3", None, "SLTU", ['r1', 'r2', 'r3'])
        word = self.encoder.encode(line, 0)
        # 0000 001 010 011 110 = 0x029E
        self.assertEqual(word, 0x029E)

    def test_jr(self):
        """JR rs -> 0000 000 sss 000 111"""
        line = SourceLine(1, "JR r7", None, "JR", ['r7'])
        word = self.encoder.encode(line, 0)
        # 0000 000 111 000 111 = 0x01C7
        self.assertEqual(word, 0x01C7)

    def test_jr_ra(self):
        """JR ra (using alias)."""
        line = SourceLine(1, "JR ra", None, "JR", ['ra'])
        word = self.encoder.encode(line, 0)
        self.assertEqual(word, 0x01C7)

    # =========================================================================
    # I-type instructions
    # =========================================================================

    def test_addi_positive(self):
        """ADDI rd, rs, imm -> 0001 ddd sss iiiiii"""
        line = SourceLine(1, "ADDI r1, r2, 5", None, "ADDI", ['r1', 'r2', '5'])
        word = self.encoder.encode(line, 0)
        # 0001 001 010 000101 = 0x1285
        self.assertEqual(word, 0x1285)

    def test_addi_negative(self):
        """ADDI with negative immediate."""
        line = SourceLine(1, "ADDI r1, r2, -1", None, "ADDI", ['r1', 'r2', '-1'])
        word = self.encoder.encode(line, 0)
        # -1 as 6-bit = 0x3F
        # 0001 001 010 111111 = 0x12BF
        self.assertEqual(word, 0x12BF)

    def test_andi(self):
        """ANDI rd, rs, imm -> 0010 ddd sss iiiiii"""
        line = SourceLine(1, "ANDI r1, r2, 0x3F", None, "ANDI", ['r1', 'r2', '0x3F'])
        word = self.encoder.encode(line, 0)
        # 0010 001 010 111111 = 0x22BF
        self.assertEqual(word, 0x22BF)

    def test_ori(self):
        """ORI rd, rs, imm -> 0011 ddd sss iiiiii"""
        line = SourceLine(1, "ORI r1, r2, 7", None, "ORI", ['r1', 'r2', '7'])
        word = self.encoder.encode(line, 0)
        # 0011 001 010 000111 = 0x3287
        self.assertEqual(word, 0x3287)

    def test_xori(self):
        """XORI rd, rs, imm -> 0100 ddd sss iiiiii"""
        line = SourceLine(1, "XORI r1, r2, 15", None, "XORI", ['r1', 'r2', '15'])
        word = self.encoder.encode(line, 0)
        # 0100 001 010 001111 = 0x428F
        self.assertEqual(word, 0x428F)

    def test_slti(self):
        """SLTI rd, rs, imm -> 0101 ddd sss iiiiii"""
        line = SourceLine(1, "SLTI r1, r2, 10", None, "SLTI", ['r1', 'r2', '10'])
        word = self.encoder.encode(line, 0)
        # 0101 001 010 001010 = 0x528A
        self.assertEqual(word, 0x528A)

    def test_sltiu(self):
        """SLTIU rd, rs, imm -> 0110 ddd sss iiiiii"""
        line = SourceLine(1, "SLTIU r1, r2, 20", None, "SLTIU", ['r1', 'r2', '20'])
        word = self.encoder.encode(line, 0)
        # 0110 001 010 010100 = 0x6294
        self.assertEqual(word, 0x6294)

    def test_lui(self):
        """LUI rd, imm -> 0111 ddd 000 iiiiii"""
        line = SourceLine(1, "LUI r1, 0x3F", None, "LUI", ['r1', '0x3F'])
        word = self.encoder.encode(line, 0)
        # 0111 001 000 111111 = 0x723F
        self.assertEqual(word, 0x723F)

    def test_lw(self):
        """LW rd, imm(rs) -> 1000 ddd sss iiiiii"""
        line = SourceLine(1, "LW r1, 4(r2)", None, "LW", ['r1', '4(r2)'])
        word = self.encoder.encode(line, 0)
        # 1000 001 010 000100 = 0x8284
        self.assertEqual(word, 0x8284)

    def test_lw_negative_offset(self):
        """LW with negative offset."""
        line = SourceLine(1, "LW r1, -2(sp)", None, "LW", ['r1', '-2(sp)'])
        word = self.encoder.encode(line, 0)
        # r1=1, sp=6, -2 as 6-bit = 0x3E
        # 1000 001 110 111110 = 0x83BE
        self.assertEqual(word, 0x83BE)

    def test_sw(self):
        """SW rd, imm(rs) -> 1001 ddd sss iiiiii"""
        line = SourceLine(1, "SW r3, 0(r4)", None, "SW", ['r3', '0(r4)'])
        word = self.encoder.encode(line, 0)
        # 1001 011 100 000000 = 0x9700
        self.assertEqual(word, 0x9700)

    def test_lb(self):
        """LB rd, imm(rs) -> 1010 ddd sss iiiiii"""
        line = SourceLine(1, "LB r1, 0(r2)", None, "LB", ['r1', '0(r2)'])
        word = self.encoder.encode(line, 0)
        # 1010 001 010 000000 = 0xA280
        self.assertEqual(word, 0xA280)

    def test_lbu(self):
        """LBU rd, imm(rs) -> 1011 ddd sss iiiiii"""
        line = SourceLine(1, "LBU r1, 1(r2)", None, "LBU", ['r1', '1(r2)'])
        word = self.encoder.encode(line, 0)
        # 1011 001 010 000001 = 0xB281
        self.assertEqual(word, 0xB281)

    def test_sb(self):
        """SB rd, imm(rs) -> 1100 ddd sss iiiiii"""
        line = SourceLine(1, "SB r5, 2(r6)", None, "SB", ['r5', '2(r6)'])
        word = self.encoder.encode(line, 0)
        # 1100 101 110 000010 = 0xCB82
        self.assertEqual(word, 0xCB82)

    def test_beq_offset(self):
        """BEQ rs, rd, offset -> 1101 ddd sss iiiiii"""
        line = SourceLine(1, "BEQ r1, r2, 5", None, "BEQ", ['r1', 'r2', '5'])
        word = self.encoder.encode(line, 0)
        # rd=2, rs=1, offset=5
        # 1101 010 001 000101 = 0xD445
        self.assertEqual(word, 0xD445)

    def test_beq_negative_offset(self):
        """BEQ with negative offset."""
        line = SourceLine(1, "BEQ r0, r0, -3", None, "BEQ", ['r0', 'r0', '-3'])
        word = self.encoder.encode(line, 0)
        # rd=0, rs=0, -3 as 6-bit = 0x3D
        # 1101 000 000 111101 = 0xD03D
        self.assertEqual(word, 0xD03D)

    def test_bne(self):
        """BNE rs, rd, offset -> 1110 ddd sss iiiiii"""
        line = SourceLine(1, "BNE r3, r4, 10", None, "BNE", ['r3', 'r4', '10'])
        word = self.encoder.encode(line, 0)
        # rd=4, rs=3, offset=10
        # 1110 100 011 001010 = 0xE8CA
        self.assertEqual(word, 0xE8CA)

    # =========================================================================
    # J-type instructions
    # =========================================================================

    def test_j(self):
        """J target -> 1111 0 ttttttttttt"""
        line = SourceLine(1, "J 0x0100", None, "J", ['0x0100'])
        word = self.encoder.encode(line, 0)
        # target11 = (0x100 >> 1) = 0x80
        # 1111 0 00010000000 = 0xF080
        self.assertEqual(word, 0xF080)

    def test_jal(self):
        """JAL target -> 1111 1 ttttttttttt"""
        line = SourceLine(1, "JAL 0x0100", None, "JAL", ['0x0100'])
        word = self.encoder.encode(line, 0)
        # target11 = 0x80, link bit = 1
        # 1111 1 00010000000 = 0xF880
        self.assertEqual(word, 0xF880)

    def test_j_to_label(self):
        """J with label target."""
        line = SourceLine(1, "J TARGET", None, "J", ['TARGET'])
        word = self.encoder.encode(line, 0)
        # TARGET = 0x0100, target11 = 0x80
        self.assertEqual(word, 0xF080)

    # =========================================================================
    # Register aliases
    # =========================================================================

    def test_register_aliases(self):
        """Test that all register aliases work."""
        aliases = [
            ('zero', 0), ('at', 1), ('v0', 2), ('a1', 3),
            ('a2', 4), ('t0', 5), ('sp', 6), ('ra', 7)
        ]
        for alias, expected_num in aliases:
            line = SourceLine(1, f"ADD r0, {alias}, r0", None, "ADD",
                             ['r0', alias, 'r0'])
            word = self.encoder.encode(line, 0)
            # Check that rs field (bits 8:6) has expected register number
            rs = (word >> 6) & 0x7
            self.assertEqual(rs, expected_num, f"Alias '{alias}' should be r{expected_num}")


class TestPseudoInstructions(unittest.TestCase):
    """Test pseudo-instruction expansion."""

    def setUp(self):
        self.asm = Assembler()

    def test_nop(self):
        """NOP -> ADD r0, r0, r0"""
        self.asm.assemble("NOP")
        self.assertEqual(len(self.asm.output), 1)
        # ADD r0, r0, r0 = 0x0000
        self.assertEqual(self.asm.output[0].value, 0x0000)

    def test_mov(self):
        """MOV rd, rs -> ADD rd, rs, r0"""
        self.asm.assemble("MOV r1, r2")
        self.assertEqual(len(self.asm.output), 1)
        # ADD r1, r2, r0: 0000 001 010 000 000 = 0x0280
        self.assertEqual(self.asm.output[0].value, 0x0280)

    def test_neg(self):
        """NEG rd, rs -> SUB rd, r0, rs"""
        self.asm.assemble("NEG r1, r2")
        self.assertEqual(len(self.asm.output), 1)
        # SUB r1, r0, r2: 0000 001 000 010 001 = 0x0211
        self.assertEqual(self.asm.output[0].value, 0x0211)

    def test_b(self):
        """B offset -> BEQ r0, r0, offset"""
        self.asm.assemble("B 5")
        self.assertEqual(len(self.asm.output), 1)
        # BEQ r0, r0, 5: 1101 000 000 000101 = 0xD005
        self.assertEqual(self.asm.output[0].value, 0xD005)

    def test_ret(self):
        """RET -> JR r7"""
        self.asm.assemble("RET")
        self.assertEqual(len(self.asm.output), 1)
        # JR r7: 0000 000 111 000 111 = 0x01C7
        self.assertEqual(self.asm.output[0].value, 0x01C7)

    def test_call(self):
        """CALL label -> JAL label"""
        self.asm.assemble("""
            CALL target
            NOP
        target:
            NOP
        """)
        self.assertEqual(len(self.asm.output), 3)
        # First instruction should be JAL
        self.assertTrue((self.asm.output[0].value & 0xF800) == 0xF800)

    def test_push(self):
        """PUSH rd -> ADDI sp, sp, -2 + SW rd, 0(sp)"""
        self.asm.assemble("PUSH r1")
        self.assertEqual(len(self.asm.output), 2)
        # First: ADDI sp, sp, -2
        # 0001 110 110 111110 = 0x1DBE
        self.assertEqual(self.asm.output[0].value, 0x1DBE)
        # Second: SW r1, 0(sp)
        # 1001 001 110 000000 = 0x9380
        self.assertEqual(self.asm.output[1].value, 0x9380)

    def test_pop(self):
        """POP rd -> LW rd, 0(sp) + ADDI sp, sp, 2"""
        self.asm.assemble("POP r1")
        self.assertEqual(len(self.asm.output), 2)
        # First: LW r1, 0(sp)
        # 1000 001 110 000000 = 0x8380
        self.assertEqual(self.asm.output[0].value, 0x8380)
        # Second: ADDI sp, sp, 2
        # 0001 110 110 000010 = 0x1D82
        self.assertEqual(self.asm.output[1].value, 0x1D82)

    def test_li(self):
        """LI rd, imm -> LUI + ORI"""
        self.asm.assemble("LI r1, 0xFC3F")
        self.assertEqual(len(self.asm.output), 2)
        # LUI r1, 0x3F: 0111 001 000 111111 = 0x723F
        self.assertEqual(self.asm.output[0].value, 0x723F)
        # ORI r1, r1, 0x3F: 0011 001 001 111111 = 0x327F
        self.assertEqual(self.asm.output[1].value, 0x327F)

    def test_bgt(self):
        """BGT rs, rt, offset -> SLT at, rt, rs + BNE at, r0, offset"""
        self.asm.assemble("BGT r2, r3, 5")
        self.assertEqual(len(self.asm.output), 2)
        # SLT at(r1), r3, r2: 0000 001 011 010 101 = 0x02D5
        self.assertEqual(self.asm.output[0].value, 0x02D5)
        # BNE at, r0, 5: 1110 000 001 000101 = 0xE045
        self.assertEqual(self.asm.output[1].value, 0xE045)

    def test_blt(self):
        """BLT rs, rt, offset -> SLT at, rs, rt + BNE at, r0, offset"""
        self.asm.assemble("BLT r2, r3, 5")
        self.assertEqual(len(self.asm.output), 2)
        # SLT at, r2, r3: 0000 001 010 011 101 = 0x029D
        self.assertEqual(self.asm.output[0].value, 0x029D)
        # BNE at, r0, 5
        self.assertEqual(self.asm.output[1].value, 0xE045)


class TestDirectives(unittest.TestCase):
    """Test assembler directives."""

    def setUp(self):
        self.asm = Assembler()

    def test_org(self):
        """Test .org directive."""
        self.asm.assemble("""
            .org 0x0100
            NOP
        """)
        self.assertEqual(len(self.asm.output), 1)
        self.assertEqual(self.asm.output[0].address, 0x0100)

    def test_equ(self):
        """Test .equ directive."""
        self.asm.assemble("""
            .equ CONSTANT, 0x10
            ADDI r1, r0, CONSTANT
        """)
        self.assertEqual('CONSTANT' in self.asm.symbols, True)
        self.assertEqual(self.asm.symbols['CONSTANT'], 0x10)

    def test_word(self):
        """Test .word directive."""
        self.asm.assemble("""
            .word 0x1234, 0x5678
        """)
        self.assertEqual(len(self.asm.output), 2)
        self.assertEqual(self.asm.output[0].value, 0x1234)
        self.assertEqual(self.asm.output[1].value, 0x5678)

    def test_text_and_data_sections(self):
        """Test .text and .data directives."""
        self.asm.assemble("""
            .text
            NOP
            .data
            .word 0xABCD
        """)
        # Should have 2 outputs
        self.assertEqual(len(self.asm.output), 2)


class TestLabels(unittest.TestCase):
    """Test label handling."""

    def setUp(self):
        self.asm = Assembler()

    def test_forward_reference(self):
        """Test forward reference to label."""
        result = self.asm.assemble("""
            J target
            NOP
        target:
            NOP
        """)
        self.assertTrue(result)
        self.assertEqual(self.asm.symbols['TARGET'], 0x0004)

    def test_backward_reference(self):
        """Test backward reference to label."""
        result = self.asm.assemble("""
        loop:
            NOP
            BEQ r0, r0, loop
        """)
        self.assertTrue(result)

    def test_branch_to_label(self):
        """Test branch instruction with label."""
        result = self.asm.assemble("""
        start:
            BEQ r1, r0, skip
            NOP
        skip:
            NOP
        """)
        self.assertTrue(result)
        # BEQ at 0x0000 should branch to 0x0004 (skip)
        # offset = (0x0004 - 0x0002) / 2 = 1
        beq_word = self.asm.output[0].value
        offset = beq_word & 0x3F
        self.assertEqual(offset, 1)


class TestFullPrograms(unittest.TestCase):
    """Test complete assembly programs."""

    def setUp(self):
        self.asm = Assembler()

    def test_fibonacci_program(self):
        """Test the Fibonacci example from spec."""
        result = self.asm.assemble("""
            ; Compute Fibonacci numbers
            LUI   r5, 0x04      ; r5 = 0x1000 (data base)
            ADD   r2, r0, r0    ; r2 = fib(0) = 0
            ADDI  r3, r0, 1     ; r3 = fib(1) = 1
            SW    r2, 0(r5)     ; store fib(0)
            SW    r3, 2(r5)     ; store fib(1)
            ADDI  r5, r5, 4     ; advance pointer
            ADDI  r4, r0, 10    ; r4 = loop counter

        loop:
            ADD   r1, r2, r3    ; r1 = fib(n-2) + fib(n-1)
            SW    r1, 0(r5)     ; store fib(n)
            ADD   r2, r3, r0    ; r2 = fib(n-1)
            ADD   r3, r1, r0    ; r3 = fib(n)
            ADDI  r5, r5, 2     ; advance pointer
            ADDI  r4, r4, -1    ; decrement counter
            BNE   r4, r0, loop  ; loop if counter != 0
            NOP                 ; delay slot

        done:
            BEQ   r0, r0, done  ; infinite loop
            NOP                 ; delay slot
        """)
        self.assertTrue(result)
        self.assertGreater(len(self.asm.output), 10)

    def test_subroutine_call(self):
        """Test subroutine call and return."""
        result = self.asm.assemble("""
            CALL sub
            NOP         ; delay slot
            B done
            NOP

        sub:
            ADD r2, r0, r0
            RET
            NOP         ; delay slot

        done:
            NOP
        """)
        self.assertTrue(result)
        # Verify JAL is generated
        self.assertTrue((self.asm.output[0].value & 0xF800) == 0xF800)


class TestOutputFormats(unittest.TestCase):
    """Test output format generation."""

    def setUp(self):
        self.asm = Assembler()
        self.asm.assemble("""
            ADD r1, r2, r3
            NOP
        """)

    def test_binary_output(self):
        """Test binary output generation."""
        binary = self.asm.get_binary()
        self.assertEqual(len(binary), 4)  # 2 words = 4 bytes
        # Check little-endian byte order
        word1 = binary[0] | (binary[1] << 8)
        self.assertEqual(word1, 0x0298)  # ADD r1, r2, r3

    def test_hex_output(self):
        """Test Intel HEX output generation."""
        hex_out = self.asm.get_hex()
        self.assertIn(':02', hex_out)  # Record type
        self.assertIn(':00000001FF', hex_out)  # EOF record

    def test_listing_output(self):
        """Test listing output generation."""
        listing = self.asm.get_listing()
        self.assertIn('Addr', listing)
        self.assertIn('Code', listing)
        self.assertIn('0000', listing)

    def test_symbol_table_output(self):
        """Test symbol table output."""
        self.asm.symbols['TEST'] = 0x1234
        symbols = self.asm.get_symbol_table()
        self.assertIn('TEST', symbols)

    def test_verilog_hex_output(self):
        """Test Verilog hex output generation."""
        vhex = self.asm.get_verilog_hex()
        lines = vhex.strip().split('\n')
        self.assertEqual(len(lines), 2)  # 2 words
        self.assertEqual(lines[0], '0298')


class TestErrorHandling(unittest.TestCase):
    """Test error handling."""

    def setUp(self):
        self.asm = Assembler()

    def test_unknown_instruction(self):
        """Unknown instruction should raise error."""
        result = self.asm.assemble("BADOP r1, r2, r3")
        self.assertFalse(result)
        self.assertGreater(len(self.asm.errors), 0)

    def test_wrong_operand_count(self):
        """Wrong operand count should raise error."""
        result = self.asm.assemble("ADD r1, r2")  # Missing third operand
        self.assertFalse(result)

    def test_immediate_out_of_range(self):
        """Immediate out of range should raise error."""
        result = self.asm.assemble("ADDI r1, r2, 100")  # 100 > 31
        self.assertFalse(result)

    def test_branch_out_of_range(self):
        """Branch offset out of range should raise error."""
        result = self.asm.assemble("BEQ r1, r2, 100")  # 100 > 31
        self.assertFalse(result)

    def test_duplicate_label(self):
        """Duplicate labels should raise error."""
        result = self.asm.assemble("""
        label:
            NOP
        label:
            NOP
        """)
        self.assertFalse(result)

    def test_unknown_register(self):
        """Unknown register should raise error."""
        result = self.asm.assemble("ADD r1, r8, r3")  # r8 doesn't exist
        self.assertFalse(result)


class TestEdgeCases(unittest.TestCase):
    """Test edge cases and boundary conditions."""

    def setUp(self):
        self.asm = Assembler()

    def test_max_positive_immediate(self):
        """Test maximum positive immediate (31)."""
        result = self.asm.assemble("ADDI r1, r0, 31")
        self.assertTrue(result)

    def test_max_negative_immediate(self):
        """Test maximum negative immediate (-32)."""
        result = self.asm.assemble("ADDI r1, r0, -32")
        self.assertTrue(result)

    def test_zero_immediate(self):
        """Test zero immediate."""
        result = self.asm.assemble("ADDI r1, r0, 0")
        self.assertTrue(result)
        self.assertEqual(self.asm.output[0].value & 0x3F, 0)

    def test_max_lui_immediate(self):
        """Test maximum LUI immediate (63)."""
        result = self.asm.assemble("LUI r1, 63")
        self.assertTrue(result)

    def test_branch_max_forward(self):
        """Test maximum forward branch offset."""
        result = self.asm.assemble("BEQ r0, r0, 31")
        self.assertTrue(result)

    def test_branch_max_backward(self):
        """Test maximum backward branch offset."""
        result = self.asm.assemble("BEQ r0, r0, -32")
        self.assertTrue(result)

    def test_all_registers_r_type(self):
        """Test using all registers in R-type."""
        for i in range(8):
            result = self.asm.assemble(f"ADD r{i}, r{i}, r{i}")
            self.assertTrue(result)
            self.asm.output.clear()
            self.asm.symbols.clear()

    def test_hex_immediate(self):
        """Test hexadecimal immediate."""
        result = self.asm.assemble("ADDI r1, r0, 0x1F")
        self.assertTrue(result)
        self.assertEqual(self.asm.output[0].value & 0x3F, 0x1F)

    def test_binary_immediate(self):
        """Test binary immediate."""
        result = self.asm.assemble("ADDI r1, r0, 0b11111")
        self.assertTrue(result)
        self.assertEqual(self.asm.output[0].value & 0x3F, 31)


if __name__ == '__main__':
    unittest.main(verbosity=2)
