#!/usr/bin/env python3
"""Verify or add the upstream Tiger Lake-H IOKit personality to VoodooI2C source."""
from __future__ import annotations
import argparse
import plistlib
import shutil
import sys
from pathlib import Path

PROFILE_NAME = "VoodooI2CPCITigerLakeHController"
PROFILE = {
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
    ap.add_argument("--source", required=True, type=Path,
                    help="VoodooI2C git checkout root (not EFI/OC/Kexts)")
    ap.add_argument("--replace", action="store_true",
                    help="replace a conflicting existing Tiger Lake-H profile after backing it up")
    args = ap.parse_args()
    root = args.source.resolve()
    plist_path = root / "VoodooI2C/VoodooI2C/Info.plist"
    driver_path = root / "VoodooI2C/VoodooI2C/VoodooI2CController/VoodooI2CControllerDriver.cpp"
    constants_path = root / "VoodooI2C/VoodooI2C/VoodooI2CController/VoodooI2CControllerConstants.hpp"
    for p in (plist_path, driver_path, constants_path):
        if not p.is_file():
            sys.exit(f"Not a supported VoodooI2C source checkout; missing: {p}")

    driver_src = driver_path.read_text(errors="replace")
    constants_src = constants_path.read_text(errors="replace")
    if "getNumProperty(kI2CPropClkKey)" not in driver_src or '"I2CClkRate"' not in constants_src:
        sys.exit("Refusing this source: it does not read I2CClkRate controller-personality properties. "
                 "Use the pinned upstream commit in this package, not the old v2.9.1 tag.")

    with plist_path.open("rb") as f:
        data = plistlib.load(f)
    if data.get("CFBundleIdentifier") not in (None, "com.alexandred.VoodooI2C"):
        sys.exit("Unexpected CFBundleIdentifier; refusing to patch a different kext.")
    personalities = data.setdefault("IOKitPersonalities", {})
    existing = personalities.get(PROFILE_NAME)
    if existing == PROFILE:
        print("Tiger Lake-H family profile is already present and exact; no change needed.")
        return 0
    if existing is not None and not args.replace:
        sys.exit(f"A conflicting {PROFILE_NAME} already exists. Review it or rerun with --replace.")

    backup = plist_path.with_name(plist_path.name + ".before-Legion-TGLH")
    if backup.exists():
        sys.exit(f"Backup already exists: {backup}; inspect it before retrying.")
    shutil.copy2(plist_path, backup)
    personalities[PROFILE_NAME] = PROFILE
    tmp = plist_path.with_suffix(plist_path.suffix + ".tmp")
    with tmp.open("wb") as f:
        plistlib.dump(data, f, fmt=plistlib.FMT_XML, sort_keys=False)
    tmp.replace(plist_path)
    with plist_path.open("rb") as f:
        check = plistlib.load(f)
    if check["IOKitPersonalities"][PROFILE_NAME] != PROFILE:
        shutil.copy2(backup, plist_path)
        sys.exit("Post-write validation failed; original plist restored.")
    print("Tiger Lake-H family profile installed in source Info.plist.")
    print(f"Backup: {backup}")
    print("Match covers 8086:43E8, 43E9, 43EA and 43EB; subsystem ID is intentionally not restricted.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
