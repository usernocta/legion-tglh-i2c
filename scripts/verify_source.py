#!/usr/bin/env python3
"""Static validation for the pinned VoodooI2C Tiger Lake-H source/profile."""
from __future__ import annotations
import argparse
import plistlib
import sys
import subprocess
from pathlib import Path

NAME = "VoodooI2CPCITigerLakeHController"
EXPECTED = {
    "CFBundleIdentifier": "com.alexandred.VoodooI2C",
    "I2CClkRate": 133000000,
    "I2CSdaHoldTimeNs": 42,
    "I2CSdaFallingTimeNs": 171,
    "I2CSclFallingTimeNs": 208,
    "IOClass": "VoodooI2CPCIController",
    "IOPCIMatch": "0x43e88086&0xFFFCFFFF",
    "IOProbeScore": 9999,
    "IOProviderClass": "IOPCIDevice",
}


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--source", required=True, type=Path)
    args = ap.parse_args()
    root = args.source.resolve()
    plist = root / "VoodooI2C/VoodooI2C/Info.plist"
    driver = root / "VoodooI2C/VoodooI2C/VoodooI2CController/VoodooI2CControllerDriver.cpp"
    gpio = root / "Dependencies/VoodooGPIO"
    hid = root / "VoodooI2C Satellites/VoodooI2CHID"
    if not plist.is_file() or not driver.is_file():
        sys.exit("Source checkout is incomplete or path is wrong.")

    # Refuse accidental builds from a moving branch or an old release tag.
    try:
        head = subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip()
    except (OSError, subprocess.CalledProcessError):
        sys.exit("Source path is not a valid Git checkout.")
    if head != "3e30404d201626a322660dd13e6902805035ea2c":
        sys.exit(f"Unexpected VoodooI2C source revision: {head}. Run prepare_upstream.sh to pin the tested source.")
    with plist.open("rb") as f:
        data = plistlib.load(f)
    profile = data.get("IOKitPersonalities", {}).get(NAME)
    if profile != EXPECTED:
        sys.exit("Tiger Lake-H personality does not match the expected upstream values.")
    src = driver.read_text(errors="replace")
    if "getNumProperty(kI2CPropClkKey)" not in src:
        sys.exit("Controller source does not consume I2CClkRate; do not build this checkout for this profile.")
    # IOPCIMatch is a masked 32-bit value: 0x43e88086 & 0xFFFCFFFF.
    mask = 0xFFFCFFFF
    base = 0x43E88086 & mask
    ids = [0x43E8, 0x43E9, 0x43EA, 0x43EB]
    for device_id in ids:
        combined = (device_id << 16) | 0x8086
        assert (combined & mask) == base, f"PCI ID 8086:{device_id:04X} is not covered"
    outside = (0x43EC << 16) | 0x8086
    assert (outside & mask) != base, "Mask unexpectedly includes 43EC"
    print("PASS: Tiger Lake-H personality and controller timing profile")
    print("PASS: masked PCI match covers 8086:43E8–43EB only")
    expected_submodules = {
        gpio: "d415406ecf25b5e322d3db9a4abab5719106fac1",
        hid: "27277936bc16c215ae7f9b31e76e3231778d04bd",
    }
    for submodule, expected_sha in expected_submodules.items():
        if not submodule.is_dir():
            sys.exit(f"Missing required submodule: {submodule.relative_to(root)}")
        try:
            actual_sha = subprocess.check_output(["git", "-C", str(submodule), "rev-parse", "HEAD"], text=True).strip()
        except (OSError, subprocess.CalledProcessError):
            sys.exit(f"Uninitialized submodule: {submodule.relative_to(root)}")
        if actual_sha != expected_sha:
            sys.exit(f"Unexpected {submodule.relative_to(root)} revision: {actual_sha}; expected {expected_sha}")
    print("PASS: VoodooGPIO and VoodooI2CHID submodules are pinned to the expected TGL-H revisions")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
