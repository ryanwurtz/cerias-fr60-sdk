#!/usr/bin/env python3

import argparse
import os
import re
import subprocess
import tempfile
import sys
from pathlib import Path

# SLEIGH displays these four-bit coprocessor register selectors as numbers.
COP_REGISTER_POSITIONS = {"copop": (2, 3), "copld": (3,), "copst": (2,), "copsv": (2,)}

def source_cases(path):
    cases = {}
    pending = None
    for line in path.read_text().splitlines():
        line = line.partition(";")[0].strip()
        if not line:
            continue
        label = re.match(r"^(case_\w+):\s*(.*)$", line)
        if label:
            if pending or label[1] in cases:
                raise ValueError(f"Duplicate or empty case near {label[1]}")
            pending, line = label.groups()
        if pending and line:
            cases[pending] = line
            pending = None
    if pending or not cases:
        raise ValueError("Fixture is empty or ends with a label without an instruction")
    return cases

def canonical(text, symbols):
    parts = text.strip().split(None, 1)
    aliases = {"ac": "r13", "fp": "r14", "sp": "r15"}

    def operand(match):
        token = match[0]
        if token in symbols:
            return str(symbols[token])
        if re.fullmatch(r"-?(?:0[xX][0-9a-fA-F]+|[0-9]+)", token):
            value = int(token, 16 if "x" in token.lower() else 10)
            return str(value % (1 << 32)) if -(1 << 31) <= value < (1 << 32) else str(value)
        return aliases.get(token.lower(), token.lower())

    operands = parts[1] if len(parts) == 2 else ""
    operands = re.sub(r"-?0[xX][\da-fA-F]+|-?\d+|[.a-zA-Z_][.\w]*", operand, operands)
    mnemonic = parts[0].lower()
    operands = "".join(operands.split())
    if mnemonic in COP_REGISTER_POSITIONS:
        fields = operands.split(",")
        for i, field in enumerate(fields):
            if i in COP_REGISTER_POSITIONS[mnemonic] and re.fullmatch(r"cr(?:[0-9]|1[0-5])", field):
                fields[i] = field[2:]
        operands = ",".join(fields)
    return mnemonic, operands

def compare(cases, symbols, lengths, listing):
    decoded = {}
    for row in listing.read_text().splitlines():
        address, text = row.split(": ", 1)
        decoded[int(address, 16)] = text

    addresses = sorted(decoded)
    text_end = max(start + size for start, size in lengths.items())
    spans = {a: b - a for a, b in zip(addresses, addresses[1:] + [text_end])}

    failures = 0
    for name, expected in cases.items():
        address = symbols.get(name)
        size = lengths.get(address)
        actual = decoded.get(address, "<missing decode>")
        actual_size = spans.get(address, 0)
        passed = size is not None and actual_size == size and canonical(expected, symbols) == canonical(actual, {})
        if not passed:
            failures += 1
        where = f"0x{address:x}" if address is not None else "missing symbol"
        print(f"{'PASS' if passed else 'FAIL'} {name} ({where})\n  expected: {expected} [{size} bytes]"
              f"\n  Ghidra:   {actual} [{actual_size} bytes]\n")
    print(f"{len(cases) - failures}/{len(cases)} cases passed, {failures} failed.")
    return int(bool(failures))

def run(work):
    root = Path(__file__).resolve().parents[1]
    prefix = os.environ.get("CROSS_PREFIX") or str(root / ".tools/cross/bin/fr30-elf-")
    ghidra = Path(os.environ.get("GHIDRA_INSTALL_DIR") or root / ".tools/ghidra")
    base = "0x40000"

    def tool(name, *args):
        return subprocess.check_output([prefix + name, *args], cwd=work, text=True)

    tool("gcc", "-E", "-P", "-x", "assembler-with-cpp", root / "tests/asm/unit.S", "-o", "unit.s")
    tool("as", "-L", "unit.s", "-o", "unit.o")
    tool("ld", "--discard-none", "-e", "unit_tests", "-Ttext=" + base, "unit.o", "-o", "unit.elf")
    symbols = {name: int(address, 16) for address, _, name in
               (row.split() for row in tool("nm", "-n", "unit.elf").splitlines())}
    encodings = tool("objdump", "-d", "-z", "--insn-width=6", "unit.elf")
    lengths = {int(address, 16): len(bytes.fromhex(raw)) for address, raw in re.findall(
        r"^[ \t]*([\da-fA-F]+):\t([\da-fA-F ]+)\t", encodings, re.M)}
    cases = source_cases(work / "unit.s")
    listing = work / "disassembly.S"
    result = subprocess.run([
        ghidra / "support/analyzeHeadless", work, "unit", "-import", work / "unit.elf",
        "-loader", "ElfLoader", "-processor", "FR:BE:32:60",
        "-cspec", "gcc", "-scriptPath", root / "fr60/ghidra_scripts",
        "-postScript", "ExportDecompiled.java", work / "decomp.c", listing, work / "p-code.txt",
    ], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode or not listing.is_file():
        sys.exit(result.stdout)
    return compare(cases, symbols, lengths, listing)


if __name__ == "__main__":
    argparse.ArgumentParser(description=__doc__).parse_args()
    try:
        with tempfile.TemporaryDirectory() as directory:
            sys.exit(run(Path(directory)))
    except (OSError, subprocess.CalledProcessError, ValueError) as error:
        sys.exit(f"Unit test error: {error}")
