#!/usr/bin/env python3
"""Report FR60 instruction forms present in compiled test ELFs."""

import argparse
import os
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SPEC = ROOT / "fr60/data/languages/fr60.sinc"
ROW = re.compile(
    r"^[ \t]*[0-9a-fA-F]+:\t([0-9a-fA-F]{2}) ([0-9a-fA-F]{2})[^\t\n]*\t(\S+)",
    re.MULTILINE,
)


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
        token, *rest = display.split(maxsplit=1)
        operands = "".join(rest).replace('"', "").replace("^", "")
        base = token.removesuffix('^":D"')
        suffix = ":D" if base != token else ""
        if base == "B^condition" and conditions:
            names = ["B" + cc.upper() + suffix for cc in conditions]
        elif re.fullmatch(r"[A-Za-z][A-Za-z0-9:]*", base):
            names = [base.upper() + suffix]
        else:
            raise ValueError(f"Unrecognized mnemonic: {token}")
        for name in names:
            form = f"{name} {operands}".rstrip()
            if inventory[name].setdefault(encoding, form) != form:
                raise ValueError(f"Ambiguous opcode for {name}")
    if not inventory:
        raise ValueError(f"No instruction constructors in {SPEC}")
    return inventory


def instructions(objdump, elf):
    result = subprocess.run(
        [objdump, "-d", "--insn-width=6", elf], stdout=subprocess.PIPE,
        text=True, check=True, env={**os.environ, "LC_ALL": "C"},
    )
    # The leading big-endian word distinguishes forms sharing a mnemonic.
    words = {(name.upper(), int(hi + lo, 16)) for hi, lo, name in ROW.findall(result.stdout)}
    if not words:
        raise ValueError(f"No disassembled instructions in {elf}")
    return words


def report():
    prefix = os.environ.get("CROSS_PREFIX") or str(ROOT / ".tools/cross/bin/fr30-elf-")
    elfs = sorted((ROOT / "tests/output").rglob("*.elf"))
    inventory = load_inventory()
    forms = {form for encodings in inventory.values() for form in encodings.values()}
    present = set()
    present_names = set()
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
                present_names.add(name)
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
    print(f"Mnemonics: {len(present_names)}/{len(inventory)}")


if __name__ == "__main__":
    argparse.ArgumentParser(
        description=__doc__, epilog="Live count: watch -n 2 ./scripts/coverage.py"
    ).parse_args()
    try:
        report()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(f"Instruction coverage failed: {error}")
