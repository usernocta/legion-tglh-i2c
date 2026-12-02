# Contributing

Contributions for other Tiger Lake-H laptops are welcome. Please keep machine-specific observations separate from generally applicable controller support.

## Before opening an issue or pull request

1. Record the laptop model and CPU generation.
2. Record the I2C controller PCI vendor/device ID, subsystem ID, and PCI path.
3. Record the touchpad ACPI path, `_HID`, `_CID`, I2C address, and interrupt type where available.
4. State the exact macOS version, OpenCore version, VoodooI2C commit, and boot arguments.
5. Attach relevant `kmutil showloaded`, IORegistry, and filtered kernel-log output. Remove serial numbers, UUIDs, usernames, and other personal identifiers.
6. Say exactly which test stage passed or failed. Do not report a device as working based only on successful kext loading.

## Scope

- Keep ACPI changes opt-in and backed by before/after evidence.
- Do not add machine-specific AML to the generic profile.
- Do not vendor or redistribute upstream binaries without checking their licenses and provenance.
- Keep the stable upstream controller implementation as the source of truth unless a reproducible upstream defect is demonstrated.

## Local checks

```sh
python3 -m unittest discover -s tests -v
bash -n scripts/prepare_upstream.sh scripts/build_release.sh scripts/publish_github.sh
```

The DSDT verifier is read-only. Run it against your own decompiled DSDT export; use `--require-exact-hash` only for the original Lenovo DSDT documented by this project.
