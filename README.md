# Lenovo Legion — Tiger Lake-H I2C enablement

A reproducible source/build package for Lenovo Legion laptops using Intel Tiger Lake-H Serial IO I2C controllers. First target: i5-11400H, PCI `8086:43E9` / subsystem `17AA:3814`, Synaptics `SYNA2BA6` (`PNP0C50`).

This is **not a new standalone I2C engine or a prebuilt kext**. Official VoodooI2C upstream already gained Tiger Lake-H support in PR #586. This package pins that source, validates the family PCI profile, prepares build dependencies, and provides a macOS Xcode build helper for `VoodooI2C + VoodooI2CHID`.

## Finding

[PR #586](https://github.com/VoodooI2C/VoodooI2C/pull/586), merged 2026-10-25, added Tiger Lake-H, Alder Lake and Raptor Lake I2C support plus GPIO support updates. The pinned upstream commit from 2026-12-01 contains this Tiger Lake-H personality:

```text
IOPCIMatch          = 0x43e88086&0xFFFCFFFF
I2CClkRate          = 133000000
I2CSdaHoldTimeNs    = 42
I2CSdaFallingTimeNs = 171
I2CSclFallingTimeNs = 208
```

The mask covers Intel `8086:43E8`, `43E9`, `43EA`, and `43EB` but not `43EC`. It intentionally does not restrict the OEM subsystem ID. Timing values match the Intel LPSS BXT I2C profile in Linux v6.17.

Do not confuse the controller's 133 MHz reference clock with the touchpad's 400 kHz I2C bus speed recorded in the Lenovo DSDT.

## Lenovo hardware facts

- PCI controller `8086:43E9`, BDF `00:15.1`, subsystem `17AA:3814`.
- ACPI controller path `\\_SB.PC00.I2C1`.
- Touchpad path `\\_SB.PC00.I2C1.TPD0`.
- Firmware sets `_HID = SYNA2BA6` when `TPTY == 2`.
- `_CID = PNP0C50`, I2C address `0x2C`, bus speed `400 kHz`, HID2 `0x20`.
- Firmware `_DSM` obtains the HID descriptor through `HIDD(...)`; preserve it.
- `_CRS` publishes I2C resources and chooses an interrupt resource depending on `TPDM`.

The initial satellite is `VoodooI2CHID` because the firmware exposes `PNP0C50`. That establishes the I2C-HID class, not guaranteed compatibility with every vendor-specific Synaptics report variant.

## Why not patch v2.9.1 in place

The `v2.9.1` source predates the Tiger Lake-H personality. Its controller setup also uses the older ACPI-name clock lookup, rather than the newer property-driven timing configuration. Editing only the Info.plist of the old binary does not update the C++ controller implementation.

## Package contents

- `profiles/VoodooI2CPCITigerLakeHController.plist`: documented family profile fragment.
- `scripts/prepare_upstream.sh`: checks out the pinned upstream revision and initializes its submodules and MacKernelSDK.
- `scripts/apply_tglh_profile.py`: verifies the family profile or adds it to a compatible source checkout. The pinned commit should report that the profile is already present.
- `scripts/verify_source.py`: validates source properties, exact submodule revisions, profile values and PCI mask boundaries.
- `scripts/verify_lenovo_dsdt.py`: read-only validation of the supplied MaciASL DSDT export.
- `docs/first-boot-test-plan.md`: first-boot checkpoints and log interpretation.
- `scripts/build_release.sh`: builds the core, embedded dependencies and separate HID satellite on macOS/Xcode.
- `tests/test_family_match.py`: verifies `43E8–43EB` are matched and adjacent IDs are excluded.

## Prepare on macOS

Requirements: macOS, Xcode, Command Line Tools, Git, curl, Python 3.

From the extracted package directory:

```sh
./scripts/prepare_upstream.sh
```

This pins VoodooI2C to `3e30404d201626a322660dd13e6902805035ea2c`, initializes the exact submodule revisions from that tree (including VoodooGPIO `d415406ecf25b5e322d3db9a4abab5719106fac1`), and pins MacKernelSDK to `3f750085caa17ec3a7880f11c11bf4f48cd6a164`.

If the VoodooInput build SDK is missing, run the official upstream bootstrap from the checkout root:

```sh
cd "$(pwd)/upstream/VoodooI2C"
src=$(/usr/bin/curl -Lfs https://raw.githubusercontent.com/acidanthera/VoodooInput/d897813718c2ef9ad143b6a86240fe52dcb1693e/VoodooInput/Scripts/bootstrap.sh)
eval "$src" && mv VoodooInput Dependencies
```

Then rerun `./scripts/prepare_upstream.sh`. This obtains the official prebuilt VoodooInput SDK for Release; it is not Lenovo-specific code.

The exact uploaded Lenovo DSDT can be checked without modification:

```sh
python3 scripts/verify_lenovo_dsdt.py "/path/to/System DSDT.dsl" --require-exact-hash
```

For another laptop, omit `--require-exact-hash` to check only the expected I2C-HID/ACPI markers.

## Build

```sh
./scripts/build_release.sh
```

The upstream root target has Xcode target dependencies on VoodooGPIO, VoodooI2CServices and the satellite projects, including VoodooI2CHID. The helper collects:

```text
build/Products/VoodooI2C.kext
build/Products/VoodooI2CHID.kext
```

The core bundle should contain VoodooGPIO, VoodooI2CServices and VoodooInput plugins. The result is an unsigned test build. This package contains no compiled binaries and has not been hardware-validated on the Lenovo Legion.

## Initial EFI test

See `docs/first-boot-test-plan.md` for the pass/fail checkpoints and log interpretation. Back up the complete working EFI first. Replace only the I2C stack with `VoodooI2C.kext` and `VoodooI2CHID.kext` from the same checkout. Add the core's embedded plugins separately in OpenCore Kernel → Add: VoodooGPIO, VoodooI2CServices, VoodooInput. Keep VoodooPS2Controller/Keyboard for the keyboard, but disable PS/2 mouse/trackpad handlers. Keep `-vi2c-force-polling` for the first smoke test. Do not use VoodooRMI/VoodooSMBus for this I2C-HID path.

Do not initially apply the experimental `SSDT-TPD0-I2C1` or rename `_CRS`/`_DSM`. The original DSDT already describes TPD0, PNP0C50, the I2C resources and firmware HID descriptor method. First confirm controller and child-device publication.

Loaded-kext check:

```sh
kmutil showloaded | grep -iE 'VoodooI2C|VoodooGPIO|VoodooInput|VoodooI2CHID'
```

Recent kernel messages:

```sh
log show --last 5m --style compact --predicate 'eventMessage CONTAINS[c] "VoodooI2C" OR eventMessage CONTAINS[c] "VoodooGPIO" OR eventMessage CONTAINS[c] "SYNA2BA6"'
```

Diagnose by layer: core not loaded → build/injection/dependencies; core loaded but no PCI controller → personality/match; controller but no TPD0 nub → ACPI resources/GPIO; nub but no HID service → descriptor/matching; HID service but no movement → polling/report parsing/protocol.

## Applicability and limitations

The controller personality covers Intel `8086:43E8–43EB`, independently of OEM subsystem ID. It is therefore relevant to other Tiger Lake-H systems using this LPSS controller family. It is not a universal touchpad driver: ACPI paths, GPIO wiring, descriptors and vendor reports vary between laptops and must be verified per machine.

This is a reproducible source/build enablement package, not a new custom C++ engine or a confirmed touchpad fix. It does not modify WhateverXe, NullMoth, graphics settings, Wi-Fi, audio, Windows or the rest of the working EFI.

## Publish to GitHub

The repository includes a one-command publisher and a CI workflow. Install GitHub CLI, authenticate with `gh auth login`, then run:

```sh
./scripts/publish_github.sh
```

By default this creates a public `legion-tglh-i2c` repository under the authenticated account, pushes `main`, and publishes `v0.1.0` with a source archive. Review `PUBLISH.md` first; repository visibility can be changed with `GITHUB_REPO_VISIBILITY=private`. This first release is source-only, not a compiled or hardware-validated kext.
