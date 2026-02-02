#!/usr/bin/env python3
"""
Trace Comparison Script for Nano MIPS Co-Simulation

Compares RTL simulation trace against reference simulator trace.
Reports first divergence with context for debugging.
"""

import sys
import argparse
import re
from dataclasses import dataclass
from typing import List, Optional, Tuple


@dataclass
class TraceEntry:
    """Parsed trace entry."""
    pc: int
    inst: int
    regs: List[int]
    raw_line: str
    line_num: int

    def __str__(self) -> str:
        regs_str = ' '.join(f"R{i}={v:04X}" for i, v in enumerate(self.regs))
        return f"PC={self.pc:04X} INST={self.inst:04X} {regs_str}"


def parse_trace_line(line: str, line_num: int) -> Optional[TraceEntry]:
    """Parse a trace line into a TraceEntry.

    Expected format:
    PC=xxxx INST=xxxx R0=xxxx R1=xxxx R2=xxxx R3=xxxx R4=xxxx R5=xxxx R6=xxxx R7=xxxx
    """
    line = line.strip()
    if not line or line.startswith('#') or line.startswith('//'):
        return None

    # Try to parse the standard format
    match = re.match(
        r'PC=([0-9A-Fa-f]+)\s+INST=([0-9A-Fa-f]+)\s+'
        r'R0=([0-9A-Fa-f]+)\s+R1=([0-9A-Fa-f]+)\s+'
        r'R2=([0-9A-Fa-f]+)\s+R3=([0-9A-Fa-f]+)\s+'
        r'R4=([0-9A-Fa-f]+)\s+R5=([0-9A-Fa-f]+)\s+'
        r'R6=([0-9A-Fa-f]+)\s+R7=([0-9A-Fa-f]+)',
        line, re.IGNORECASE
    )

    if not match:
        return None

    pc = int(match.group(1), 16)
    inst = int(match.group(2), 16)
    regs = [int(match.group(i), 16) for i in range(3, 11)]

    return TraceEntry(
        pc=pc,
        inst=inst,
        regs=regs,
        raw_line=line,
        line_num=line_num
    )


def load_trace(filename: str) -> List[TraceEntry]:
    """Load trace entries from a file."""
    entries = []
    with open(filename, 'r') as f:
        for line_num, line in enumerate(f, 1):
            entry = parse_trace_line(line, line_num)
            if entry:
                entries.append(entry)
    return entries


def compare_entries(ref: TraceEntry, rtl: TraceEntry) -> Tuple[bool, List[str]]:
    """Compare two trace entries. Returns (match, list_of_differences)."""
    differences = []

    if ref.pc != rtl.pc:
        differences.append(f"PC: ref=0x{ref.pc:04X}, rtl=0x{rtl.pc:04X}")

    if ref.inst != rtl.inst:
        differences.append(f"INST: ref=0x{ref.inst:04X}, rtl=0x{rtl.inst:04X}")

    for i in range(8):
        if ref.regs[i] != rtl.regs[i]:
            differences.append(f"R{i}: ref=0x{ref.regs[i]:04X}, rtl=0x{rtl.regs[i]:04X}")

    return (len(differences) == 0, differences)


def find_divergence(ref_trace: List[TraceEntry], rtl_trace: List[TraceEntry],
                    pipeline_offset: int = 0,
                    pc_align: bool = False) -> Optional[int]:
    """Find the first cycle where traces diverge.

    Args:
        ref_trace: Reference simulator trace
        rtl_trace: RTL simulation trace
        pipeline_offset: Number of RTL cycles before first instruction completes
        pc_align: If True, align traces by PC instead of cycle count

    Returns:
        Index of first divergence, or None if traces match
    """
    if pc_align:
        # Align traces by PC value
        ref_idx = 0
        rtl_idx = 0

        while ref_idx < len(ref_trace) and rtl_idx < len(rtl_trace):
            ref_entry = ref_trace[ref_idx]
            rtl_entry = rtl_trace[rtl_idx]

            # Find matching PC in RTL trace
            if rtl_entry.pc != ref_entry.pc:
                # Skip RTL entries until we find matching PC
                found = False
                for scan_idx in range(rtl_idx, min(rtl_idx + 10, len(rtl_trace))):
                    if rtl_trace[scan_idx].pc == ref_entry.pc:
                        rtl_idx = scan_idx
                        found = True
                        break
                if not found:
                    return ref_idx

            # Now compare
            rtl_entry = rtl_trace[rtl_idx]
            match, _ = compare_entries(ref_entry, rtl_entry)
            if not match:
                return ref_idx

            ref_idx += 1
            rtl_idx += 1

        return None
    else:
        # Simple cycle-by-cycle comparison with offset
        offset_rtl = rtl_trace[pipeline_offset:]
        min_len = min(len(ref_trace), len(offset_rtl))

        for i in range(min_len):
            match, _ = compare_entries(ref_trace[i], offset_rtl[i])
            if not match:
                return i

        return None


def print_context(ref_trace: List[TraceEntry], rtl_trace: List[TraceEntry],
                  divergence_idx: int, context: int = 3,
                  pipeline_offset: int = 0):
    """Print context around the divergence point."""
    start_idx = max(0, divergence_idx - context)
    end_idx = min(len(ref_trace), divergence_idx + context + 1)

    print("\n" + "=" * 80)
    print("REFERENCE TRACE:")
    print("-" * 80)

    for i in range(start_idx, end_idx):
        marker = ">>> " if i == divergence_idx else "    "
        print(f"{marker}[{i:4d}] {ref_trace[i]}")

    rtl_start = start_idx + pipeline_offset
    rtl_end = min(len(rtl_trace), end_idx + pipeline_offset)

    print("\n" + "-" * 80)
    print("RTL TRACE:")
    print("-" * 80)

    for i in range(max(0, rtl_start), rtl_end):
        ref_idx = i - pipeline_offset
        marker = ">>> " if ref_idx == divergence_idx else "    "
        print(f"{marker}[{i:4d}] {rtl_trace[i]}")

    # Print detailed differences
    print("\n" + "-" * 80)
    print("DIFFERENCES:")
    print("-" * 80)

    rtl_idx = divergence_idx + pipeline_offset
    if rtl_idx < len(rtl_trace) and divergence_idx < len(ref_trace):
        match, diffs = compare_entries(ref_trace[divergence_idx],
                                       rtl_trace[rtl_idx])
        for diff in diffs:
            print(f"  {diff}")

    print("=" * 80)


def main():
    parser = argparse.ArgumentParser(
        description='Compare Nano MIPS RTL trace against reference trace',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  compare_trace.py reference.trace rtl.trace
  compare_trace.py reference.trace rtl.trace --offset 5
  compare_trace.py reference.trace rtl.trace --pc-align
        """
    )

    parser.add_argument('reference', help='Reference simulator trace file')
    parser.add_argument('rtl', help='RTL simulation trace file')
    parser.add_argument('--offset', type=int, default=0,
                        help='RTL pipeline offset (cycles before first instruction)')
    parser.add_argument('--pc-align', action='store_true',
                        help='Align traces by PC instead of cycle count')
    parser.add_argument('--context', type=int, default=3,
                        help='Number of context lines to show (default 3)')
    parser.add_argument('--max-compare', type=int, default=0,
                        help='Maximum cycles to compare (0 = all)')
    parser.add_argument('-v', '--verbose', action='store_true',
                        help='Verbose output')

    args = parser.parse_args()

    # Load traces
    try:
        ref_trace = load_trace(args.reference)
        if args.verbose:
            print(f"Loaded {len(ref_trace)} entries from reference trace")
    except FileNotFoundError:
        print(f"Error: Reference trace not found: {args.reference}", file=sys.stderr)
        sys.exit(1)
    except Exception as e:
        print(f"Error loading reference trace: {e}", file=sys.stderr)
        sys.exit(1)

    try:
        rtl_trace = load_trace(args.rtl)
        if args.verbose:
            print(f"Loaded {len(rtl_trace)} entries from RTL trace")
    except FileNotFoundError:
        print(f"Error: RTL trace not found: {args.rtl}", file=sys.stderr)
        sys.exit(1)
    except Exception as e:
        print(f"Error loading RTL trace: {e}", file=sys.stderr)
        sys.exit(1)

    # Limit comparison if requested
    if args.max_compare > 0:
        ref_trace = ref_trace[:args.max_compare]
        rtl_trace = rtl_trace[:args.max_compare + args.offset]

    # Check for empty traces
    if not ref_trace:
        print("Error: Reference trace is empty", file=sys.stderr)
        sys.exit(1)
    if not rtl_trace:
        print("Error: RTL trace is empty", file=sys.stderr)
        sys.exit(1)

    # Find divergence
    divergence_idx = find_divergence(
        ref_trace, rtl_trace,
        pipeline_offset=args.offset,
        pc_align=args.pc_align
    )

    if divergence_idx is None:
        # Check if one trace is longer
        ref_len = len(ref_trace)
        rtl_len = len(rtl_trace) - args.offset

        if ref_len != rtl_len:
            print(f"WARNING: Trace lengths differ (ref={ref_len}, rtl={rtl_len})")
            print(f"Compared {min(ref_len, rtl_len)} cycles successfully")
        else:
            print(f"SUCCESS: Traces match ({ref_len} cycles)")
        sys.exit(0)
    else:
        print(f"DIVERGENCE at cycle {divergence_idx}")

        # Print context
        print_context(ref_trace, rtl_trace, divergence_idx,
                      context=args.context, pipeline_offset=args.offset)

        sys.exit(1)


if __name__ == '__main__':
    main()
