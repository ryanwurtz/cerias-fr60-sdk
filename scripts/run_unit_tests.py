#!/usr/bin/env python3

import os
import re
import subprocess
from pathlib import Path
from shutil import copyfile
from sys import argv, stderr
from tempfile import TemporaryDirectory

REGISTER_ALIASES = {"ac": "r13", "fp": "r14", "sp": "r15"}
COP_SELECTORS = {str(i) for i in range(16)}
COP_REGISTER_POSITIONS = {"copop": (2, 3), "copld": (3,), "copst": (2,), "copsv": (2,)}


def source_cases(path):
    lines = (line.partition(";")[0].strip() for line in path.read_text().splitlines())
    instructions = filter(None, lines)
    cases = {}
    for line in instructions:
        if line.startswith("case_"):
            label, instruction = line.split(":", 1)
            cases[label] = instruction.strip() or next(instructions)
    if not cases:
        raise ValueError("No instruction cases in the fixture")
    return cases


def canonical(text: str, symbols: dict[str, int]):
    mnemonic, *rest = text.split(maxsplit=1)
    mnemonic = mnemonic.lower()
    operands = rest[0].split(",") if rest else []
    for index in COP_REGISTER_POSITIONS.get(mnemonic, ()):
        if index < len(operands):
            field = operands[index].strip().lower()
            if field.startswith("cr") and field[2:] in COP_SELECTORS:
                operands[index] = field[2:]

    tokens = []
    for token in re.findall(r"-?\d\w*|[\w.]+|\S", ",".join(operands)):
        if token in symbols:
            token = str(symbols[token])
        elif token.removeprefix("-")[:1].isdigit():
            base = 16 if "x" in token.lower() else 10
            value = int(token, base)
            if -(1 << 31) <= value < 0:
                value += 1 << 32
            token = str(value)
        else:
            token = REGISTER_ALIASES.get(token.lower(), token.lower())
        tokens.append(token)
    return mnemonic, tokens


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
        failures += not passed
        where = f"0x{address:x}" if address is not None else "missing symbol"
        status = "PASS" if passed else "FAIL"
        print(f"{status} {name} ({where})")
        print(f"  expected: {expected} [{size} bytes]")
        print(f"  Ghidra:   {actual} [{actual_size} bytes]\n")
    summary = f"{len(cases) - failures}/{len(cases)} cases passed, {failures} failed."
    print(summary)
    return bool(failures)

def run(work):
    root = Path(__file__).resolve().parents[1]
    prefix = os.environ.get("CROSS_PREFIX") or str(root / ".tools/cross/bin/fr30-elf-")
    ghidra = Path(os.environ.get("GHIDRA_INSTALL_DIR") or root / ".tools/ghidra")

    def tool(name, *args):
        return subprocess.check_output([prefix + name, *args], cwd=work, text=True)

    tool("gcc", "-E", "-P", "-x", "assembler-with-cpp", root / "tests/asm/unit.S", "-o", "unit.s")
    tool("as", "-L", "unit.s", "-o", "unit.o")
    tool("ld", "--discard-none", "-e", "unit_tests", "-Ttext=0x40000", "unit.o", "-o", "unit.elf")
    symbols = {}
    for line in tool("nm", "-n", "unit.elf").splitlines():
        address, _, name = line.split()
        symbols[name] = int(address, 16)

    lengths = {}
    for line in tool("objdump", "-d", "-z", "--insn-width=6", "unit.elf").splitlines():
        fields = line.split("\t")
        if len(fields) >= 3 and fields[0].endswith(":"):
            address = int(fields[0][:-1], 16)
            lengths[address] = len(bytes.fromhex(fields[1]))
    cases = source_cases(work / "unit.s")
    listing = work / "disassembly.S"
    result = subprocess.run([
        ghidra / "support/analyzeHeadless", work, "unit", "-import", work / "unit.elf",
        "-loader", "ElfLoader", "-processor", "FR:BE:32:60",
        "-cspec", "gcc", "-scriptPath", root / "fr60/ghidra_scripts",
        "-postScript", "ExportDecompiled.java", work / "decomp.c", listing, work / "p-code.txt",
    ], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    if result.returncode or not listing.is_file():
        raise SystemExit(result.stdout)
    output = root / "tests/output/unit/disassembly.S"
    output.parent.mkdir(parents=True, exist_ok=True)
    copyfile(listing, output)
    print(f"Disassembly saved to {output}")
    return compare(cases, symbols, lengths, output)


if __name__ == "__main__":
    if len(argv) > 1:
        print(f"Unexpected argument: {argv[1]}", file=stderr)
        raise SystemExit(2)
    with TemporaryDirectory() as directory:
        raise SystemExit(run(Path(directory)))
