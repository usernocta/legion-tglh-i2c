#!/usr/bin/env python3
"""Read-only checks for the Lenovo Legion SYNA2BA6 / I2C1 DSDT block."""
from __future__ import annotations
import argparse
import hashlib
import sys
from pathlib import Path

EXPECTED_SHA256 = "67b6a2c10c5d431b01bcf2e3b327d32007fa2caf5bca7924c998ef16f4c6b8dd"
CHECKS = {
    "TPD0 ACPI device": "Device (TPD0)",
    "I2C1 controller path": '\\\\_SB.PC00.I2C1',
    "Synaptics hardware ID": '"SYNA2BA6"',
    "I2C-HID compatible ID": '"PNP0C50"',
    "7-bit I2C address": "BADR = 0x2C",
    "400 kHz bus speed": "0x00061A80",
    "firmware HID descriptor method": "HIDD (Arg0, Arg1, Arg2, Arg3, HID2)",
    "native I2C resource construction": "I2CM (I2CX, BADR, SPED)",
    "GPIO interrupt resource": "SBFG",
    "legacy interrupt resource": "SBFI",
}


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("dsl", type=Path, help="MaciASL decompiled DSDT source (.dsl)")
    ap.add_argument("--require-exact-hash", action="store_true",
                    help="require the exact DSDT uploaded for the original Legion analysis")
    args = ap.parse_args()
    raw = args.dsl.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    text = raw.decode("utf-8", errors="replace")

    # The decompiler's comments can contain the text "Device (" (for example
    # "HID Protocol Device (I2C bus)"), so do not split the ASL by that token.
    # These descriptor/resource markers are unique in this uploaded DSDT.
    failures = []
    for label, needle in CHECKS.items():
        ok = needle in text
        print(f"{'PASS' if ok else 'FAIL'}: {label}")
        if not ok:
            failures.append(label)

    print(f"DSDT SHA-256: {digest}")
    if args.require_exact_hash and digest != EXPECTED_SHA256:
        failures.append("exact uploaded DSDT hash")
        print("FAIL: this is not the exact DSDT used for the initial Lenovo analysis")
    if failures:
        print("This DSDT does not match the recorded Legion profile; do not reuse its ACPI assumptions.", file=sys.stderr)
        return 1
    print("PASS: recorded Legion TPD0/I2C1 facts match. This is inspection only; no ACPI table was modified.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
