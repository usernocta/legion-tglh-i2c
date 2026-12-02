#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PRODUCTS="$ROOT/build/Products"
OUT="$ROOT/dist/v0.2.0"
STAGE="$OUT/Legion-TGLH-I2C"
ZIP="$OUT/legion-tglh-i2c-v0.2.0-x86_64.zip"
NOTES="$STAGE/INSTALL.txt"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

for bundle in VoodooI2C.kext VoodooI2CHID.kext; do
  [[ -d "$PRODUCTS/$bundle" ]] || fail "Missing $PRODUCTS/$bundle. Run scripts/build_release.sh first."
  [[ -f "$PRODUCTS/$bundle/Contents/Info.plist" ]] || fail "Missing Info.plist in $bundle."
done

CORE_BIN="$PRODUCTS/VoodooI2C.kext/Contents/MacOS/VoodooI2C"
HID_BIN="$PRODUCTS/VoodooI2CHID.kext/Contents/MacOS/VoodooI2CHID"
[[ -f "$CORE_BIN" ]] || fail "Missing VoodooI2C executable."
[[ -f "$HID_BIN" ]] || fail "Missing VoodooI2CHID executable."

lipo "$CORE_BIN" -verify_arch x86_64 >/dev/null || fail "VoodooI2C is not x86_64."
lipo "$HID_BIN" -verify_arch x86_64 >/dev/null || fail "VoodooI2CHID is not x86_64."

CORE_PLUGINS="$PRODUCTS/VoodooI2C.kext/Contents/PlugIns"
for plugin in VoodooGPIO.kext VoodooI2CServices.kext VoodooInput.kext; do
  [[ -f "$CORE_PLUGINS/$plugin/Contents/Info.plist" ]] || fail "Missing embedded plugin $plugin."
done

PCI_MATCH=$(/usr/libexec/PlistBuddy -c 'Print :IOKitPersonalities:VoodooI2CPCITigerLakeHController:IOPCIMatch' "$PRODUCTS/VoodooI2C.kext/Contents/Info.plist") || fail "Tiger Lake-H PCI personality is missing."
[[ "$PCI_MATCH" == "0x43e88086&0xFFFCFFFF" ]] || fail "Unexpected Tiger Lake-H PCI match: $PCI_MATCH"

rm -rf "$STAGE"
mkdir -p "$STAGE"
ditto "$PRODUCTS/VoodooI2C.kext" "$STAGE/VoodooI2C.kext"
ditto "$PRODUCTS/VoodooI2CHID.kext" "$STAGE/VoodooI2CHID.kext"

cat > "$NOTES" <<'EOF'
Lenovo Legion — Tiger Lake-H I2C enablement
Binary package v0.2.0 (x86_64)

Contents:
- VoodooI2C.kext (includes VoodooGPIO, VoodooI2CServices and VoodooInput plugins)
- VoodooI2CHID.kext

Controller PCI match: Intel 8086:43E8–43EB.
Upstream VoodooI2C commit: 3e30404d201626a322660dd13e6902805035ea2c.

This is an unsigned test build. It is not a complete EFI and does not include
a config.plist, ACPI tables, SMBIOS data, serial numbers, or any user's EFI.
Back up your EFI before testing. Install only after checking your laptop's
I2C controller, ACPI resources, GPIO interrupt wiring, and touchpad HID device.

The PCI match does not guarantee that every laptop in this controller family
has compatible ACPI, GPIO, HID descriptors, or touchpad report format.
Initial hardware validation: Lenovo Legion, Intel Core i5-11400H,
PCI 8086:43E9, Synaptics SYNA2BA6. Other models remain community testing targets.

Use the same-version VoodooI2C.kext and VoodooI2CHID.kext together.
EOF

mkdir -p "$OUT"
rm -f "$ZIP" "$ZIP.sha256"
ditto -c -k --sequesterRsrc --keepParent "$STAGE" "$ZIP"
(
  cd "$OUT"
  shasum -a 256 "$(basename "$ZIP")" > "$(basename "$ZIP").sha256"
)

echo
echo "Package created:"
echo "  $ZIP"
echo "Checksum:"
echo "  $ZIP.sha256"
echo
echo "Validated x86_64 executables and embedded core plugins."
echo "PCI match: $PCI_MATCH"
echo "Review INSTALL.txt before publishing the binary release."
