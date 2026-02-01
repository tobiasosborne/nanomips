#!/usr/bin/env python3
"""
bin2hex.py - Convert binary files to Verilog hex memory format

Usage:
    bin2hex.py input.bin -o output.hex
    bin2hex.py input.bin                  # outputs to stdout

The output format is compatible with Verilog $readmemh():
    XXXX  // address 0
    XXXX  // address 1
    ...

Each line is a 16-bit word in hexadecimal (little-endian).
"""

import argparse
import sys


def bin_to_hex(input_path, output_path=None, word_size=2, words_per_line=1):
    """Convert binary file to Verilog hex format.

    Args:
        input_path: Path to input binary file
        output_path: Path to output hex file (None for stdout)
        word_size: Bytes per word (2 for 16-bit)
        words_per_line: Words per output line
    """
    try:
        with open(input_path, 'rb') as f:
            data = f.read()
    except FileNotFoundError:
        print(f"Error: File not found: {input_path}", file=sys.stderr)
        sys.exit(1)

    # Pad to word boundary
    if len(data) % word_size != 0:
        data += b'\x00' * (word_size - len(data) % word_size)

    # Convert to hex words (little-endian)
    lines = []
    for i in range(0, len(data), word_size):
        word = int.from_bytes(data[i:i+word_size], byteorder='little')
        lines.append(f"{word:04X}")

    # Output
    output = '\n'.join(lines) + '\n'

    if output_path:
        with open(output_path, 'w') as f:
            f.write(output)
        print(f"Wrote {len(lines)} words to {output_path}", file=sys.stderr)
    else:
        print(output, end='')

    return len(lines)


def hex_to_bin(input_path, output_path, word_size=2):
    """Convert Verilog hex file to binary.

    Args:
        input_path: Path to input hex file
        output_path: Path to output binary file
        word_size: Bytes per word (2 for 16-bit)
    """
    try:
        with open(input_path, 'r') as f:
            lines = f.readlines()
    except FileNotFoundError:
        print(f"Error: File not found: {input_path}", file=sys.stderr)
        sys.exit(1)

    data = bytearray()
    for line in lines:
        # Strip comments and whitespace
        line = line.split('//')[0].strip()
        if not line:
            continue

        # Parse hex word
        try:
            word = int(line, 16)
            data += word.to_bytes(word_size, byteorder='little')
        except ValueError:
            print(f"Warning: Skipping invalid line: {line}", file=sys.stderr)

    with open(output_path, 'wb') as f:
        f.write(data)

    print(f"Wrote {len(data)} bytes to {output_path}", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(
        description='Convert binary files to Verilog hex memory format'
    )
    parser.add_argument('input', help='Input file')
    parser.add_argument('-o', '--output', help='Output file (default: stdout)')
    parser.add_argument('-r', '--reverse', action='store_true',
                        help='Reverse: convert hex to binary')
    parser.add_argument('-w', '--word-size', type=int, default=2,
                        help='Word size in bytes (default: 2)')

    args = parser.parse_args()

    if args.reverse:
        if not args.output:
            print("Error: Output file required for reverse conversion",
                  file=sys.stderr)
            sys.exit(1)
        hex_to_bin(args.input, args.output, args.word_size)
    else:
        bin_to_hex(args.input, args.output, args.word_size)


if __name__ == '__main__':
    main()
