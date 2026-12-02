#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$ROOT/upstream/VoodooI2C}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "This builds macOS kernel extensions and must run on macOS." >&2
  exit 2
fi
if ! command -v xcodebuild >/dev/null 2>&1; then
  echo "xcodebuild is required. Install Xcode and Command Line Tools." >&2
  exit 2
fi
if [[ ! -d "$SRC/VoodooI2C.xcworkspace" ]]; then
  echo "Missing VoodooI2C.xcworkspace. Run scripts/prepare_upstream.sh first." >&2
  exit 2
fi
if [[ ! -f "$SRC/MacKernelSDK/Library/x86_64/libkmod.a" ]]; then
  echo "MacKernelSDK is missing or incomplete. Run scripts/prepare_upstream.sh." >&2
  exit 2
fi
if [[ ! -f "$SRC/Dependencies/VoodooInput/Release/VoodooInput.kext/Contents/Info.plist" ]]; then
  echo "VoodooInput SDK is missing. Follow the bootstrap instructions in README.ru.md." >&2
  exit 2
fi

python3 "$ROOT/scripts/verify_source.py" --source "$SRC"
OUT="$ROOT/build/DerivedData"
PRODUCTS="$OUT/Build/Products/Release"
rm -rf "$OUT" "$ROOT/build/Products"
mkdir -p "$OUT" "$ROOT/build/Products"

# The root target has explicit Xcode target dependencies on VoodooGPIO,
# VoodooI2CServices and the satellite projects, including VoodooI2CHID.
xcodebuild -workspace "$SRC/VoodooI2C.xcworkspace" \
  -scheme VoodooI2C -configuration Release -arch x86_64 \
  -derivedDataPath "$OUT" CODE_SIGNING_ALLOWED=NO build

copy_product() {
  local name="$1"
  local found="$(find "$PRODUCTS" -type d -name "$name" -print -quit)"
  if [[ -z "$found" ]]; then
    echo "Build completed but product $name was not found under $PRODUCTS" >&2
    exit 4
  fi
  ditto "$found" "$ROOT/build/Products/$name"
  echo "Collected $name from $found"
}

copy_product "VoodooI2C.kext"
copy_product "VoodooI2CHID.kext"

# Check that the core contains its required plugins after the upstream copy phase.
CORE="$ROOT/build/Products/VoodooI2C.kext/Contents/PlugIns"
for plugin in VoodooGPIO.kext VoodooI2CServices.kext VoodooInput.kext; do
  if [[ ! -f "$CORE/$plugin/Contents/Info.plist" ]]; then
    echo "Missing embedded plugin: $plugin" >&2
    exit 5
  fi
done

for binary in \
  "$ROOT/build/Products/VoodooI2C.kext/Contents/MacOS/VoodooI2C" \
  "$ROOT/build/Products/VoodooI2CHID.kext/Contents/MacOS/VoodooI2CHID"; do
  if [[ ! -f "$binary" ]]; then
    echo "Missing kext executable: $binary" >&2
    exit 6
  fi
  # Apple's lipo syntax expects the input file before the verification operation.
  lipo "$binary" -verify_arch x86_64 >/dev/null
done

/usr/libexec/PlistBuddy -c 'Print :IOKitPersonalities:VoodooI2CPCITigerLakeHController:IOPCIMatch' \
  "$ROOT/build/Products/VoodooI2C.kext/Contents/Info.plist"
printf "\nBuild products: %s\n" "$ROOT/build/Products"
echo "This is an unsigned test build. Keep a full EFI backup before testing it on hardware."
