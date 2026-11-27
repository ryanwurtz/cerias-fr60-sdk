#!/usr/bin/env python3

import os
import re
import subprocess
from collections import defaultdict
from pathlib import Path
from sys import argv, stderr


ROOT = Path(__file__).resolve().parents[1]
SPEC = ROOT / "fr60/data/languages/fr60.sinc"


def load_inventory():
    source = SPEC.read_text()
    conditions = re.findall(r'^[ \t]*condition:\s*"(\w+)"', source, re.MULTILINE)
    inventory = defaultdict(dict)
    for header in re.findall(r"^[ \t]*:(.+)", source, re.MULTILINE):
        display, _, pattern = header.partition(" is ")
        bits = re.search(r"\bop(4|5|8|12|16)\s*=\s*(0x[0-9a-fA-F]+)", pattern)
        if not bits:
            raise ValueError(f"Missing opcode in constructor: {header}")
        encoding = (int(bits[1]), int(bits[2], 16))
        token, *tail = display.split(maxsplit=1)
        operands = "".join(tail).strip().replace('"', "").replace("^", "")
        base = token.removesuffix('^":D"')
        suffix = ":D" if base != token else ""
        names = ["B" + cc.upper() for cc in conditions] if base == "B^condition" else [base.upper()]
        for name in names:
            mnemonic = name + suffix
            inventory[mnemonic][encoding] = f"{mnemonic} {operands}".rstrip()
    return inventory


def instructions(objdump, elf):
    output = subprocess.check_output(
        [objdump, "-d", "--insn-width=6", elf],
        text=True, env={**os.environ, "LC_ALL": "C"},
    )
    words = set()
    for line in output.splitlines():
        fields = line.split("\t")
        if len(fields) >= 3 and fields[0].endswith(":"):
            raw = bytes.fromhex(fields[1])
            mnemonic = fields[2].split()[0].upper()
            words.add((mnemonic, int.from_bytes(raw[:2], "big")))
    if not words:
        raise ValueError(f"No disassembled instructions in {elf}")
    return words


def report():
    prefix = os.environ.get("CROSS_PREFIX") or str(ROOT / ".tools/cross/bin/fr30-elf-")
    elfs = sorted((ROOT / "tests/output").rglob("*.elf"))
    inventory = load_inventory()
    forms = {form for encodings in inventory.values() for form in encodings.values()}
    present = set()
    unmatched = set()
    for elf in elfs:
        for name, word in instructions(prefix + "objdump", elf):
            matches = [
                form for (width, opcode), form in inventory.get(name, {}).items()
                if word >> (16 - width) == opcode
            ]
            if len(matches) > 1:
                raise ValueError(f"Ambiguous instruction form for {name} (0x{word:04x})")
            if matches:
                present.add(matches[0])
            else:
                unmatched.add(f"{name} (0x{word:04x})")

    missing = forms - present
    print("Missing instruction forms:")
    for form in sorted(missing):
        print(f"  {form}")
    if unmatched:
        print("Outside the SLEIGH inventory:")
        for entry in sorted(unmatched):
            print(f"  {entry}")

    print()
    print(f"ELFs scanned: {len(elfs)}")
    print(f"Missing: {len(missing)} instruction forms")
    print(f"Present: {len(present)}/{len(forms)} FR60 instruction forms ({len(present)/len(forms):.1%})")
    mnemonics = {form.split()[0] for form in present}
    print(f"Mnemonics: {len(mnemonics)}/{len(inventory)}")


if __name__ == "__main__":
    if len(argv) > 1:
        print(f"Unexpected argument: {argv[1]}", file=stderr)
        raise SystemExit(2)
    report()
