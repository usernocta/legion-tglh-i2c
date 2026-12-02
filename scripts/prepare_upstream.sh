#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:-$ROOT/upstream/VoodooI2C}"
VOODOO_COMMIT="3e30404d201626a322660dd13e6902805035ea2c"
MACKERNELSDK_COMMIT="3f750085caa17ec3a7880f11c11bf4f48cd6a164"

if ! command -v git >/dev/null 2>&1; then
  echo "git is required." >&2
  exit 2
fi

mkdir -p "$(dirname "$SRC")"
SRC="$(cd "$(dirname "$SRC")" && pwd)/$(basename "$SRC")"
if [[ ! -d "$SRC/.git" ]]; then
  git clone https://github.com/VoodooI2C/VoodooI2C.git "$SRC"
fi

git -C "$SRC" fetch origin
# Pin the main tree; recursive submodule SHAs come from this exact commit.
git -C "$SRC" checkout --detach "$VOODOO_COMMIT"
git -C "$SRC" submodule sync --recursive
git -C "$SRC" submodule update --init --recursive

if [[ ! -d "$SRC/MacKernelSDK/.git" ]]; then
  git clone https://github.com/acidanthera/MacKernelSDK.git "$SRC/MacKernelSDK"
fi
git -C "$SRC/MacKernelSDK" fetch origin
git -C "$SRC/MacKernelSDK" checkout --detach "$MACKERNELSDK_COMMIT"

if [[ ! -f "$SRC/Dependencies/VoodooInput/Release/VoodooInput.kext/Contents/Info.plist" ]]; then
  cat >&2 <<MSG
VoodooInput's build SDK is missing. Upstream VoodooI2C documents this bootstrap step.
Run the official script from the VoodooI2C repository root:

  cd "$SRC"
  src=\$(/usr/bin/curl -Lfs https://raw.githubusercontent.com/acidanthera/VoodooInput/d897813718c2ef9ad143b6a86240fe52dcb1693e/VoodooInput/Scripts/bootstrap.sh)
  eval "\$src" && mv VoodooInput Dependencies

Then rerun:
  "$ROOT/scripts/prepare_upstream.sh" "$SRC"

The bootstrap downloads the official prebuilt VoodooInput SDK; it is a separate
upstream dependency, not Lenovo-specific code.
MSG
  exit 3
fi

python3 "$ROOT/scripts/verify_source.py" --source "$SRC"
echo "Prepared pinned VoodooI2C source at: $SRC"
echo "Next: run scripts/build_release.sh \"$SRC\" on macOS with Xcode installed."
