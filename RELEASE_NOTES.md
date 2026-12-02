# v0.1.0 — Initial source/build-enablement release

This is the first documented release of the Lenovo Legion Tiger Lake-H I2C enablement package.

## Included

- Pinned VoodooI2C upstream source revision and submodule dependency revisions.
- Tiger Lake-H PCI personality validation for Intel `8086:43E8–43EB`.
- Lenovo DSDT read-only verification for the documented `8086:43E9` / Synaptics `SYNA2BA6` configuration.
- macOS/Xcode preparation and unsigned x86_64 build helpers.
- First-boot test plan and troubleshooting checkpoints.

## Important status

This release contains source, configuration fragments, scripts, and documentation only. It does **not** contain a prebuilt `.kext`. A successful Xcode build and physical touchpad validation on the target Lenovo Legion have not yet been completed.

## Upstream

The Tiger Lake-H controller support is based on the official VoodooI2C upstream implementation, including [PR #586](https://github.com/VoodooI2C/VoodooI2C/pull/586). This project does not fork or reimplement the I2C controller engine.
