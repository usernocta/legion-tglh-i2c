# First boot test: Lenovo Legion Tiger Lake-H I2C1

This is a controlled test of the newly built upstream stack. It is not a promise that the touchpad is fixed before hardware validation.

## Before editing EFI

- Keep the current bootable EFI backup on a separate medium.
- Keep the existing working EFI and Windows boot entries unchanged.
- Test with the internal SSD EFI, but keep an external recovery option available.
- Do not apply the experimental `SSDT-TPD0-I2C1` from the earlier attempt.

## Candidate stack

Use one build output only:

- `VoodooI2C.kext` from the pinned VoodooI2C checkout.
- Nested `VoodooGPIO.kext`, `VoodooI2CServices.kext` and `VoodooInput.kext` from that same built core bundle.
- `VoodooI2CHID.kext` from the same checkout's satellite project.

Retain the keyboard portion of `VoodooPS2Controller`. Disable its mouse/trackpad plugins to avoid a competing PS/2 pointer path. Do not mix the candidate with `VoodooRMI` or `VoodooSMBus`.

## Initial launch settings

- Keep `-vi2c-force-polling` for the first smoke test.
- Keep the original ACPI `_CRS` and `_DSM` methods.
- Do not change GPIO pin mappings or introduce an APIC/GPIO patch until the log shows that the core controller itself is working.

## Pass/fail checkpoints

1. **Kernel extension load:** `kmutil showloaded` lists VoodooI2C core, VoodooGPIO, VoodooI2CServices, VoodooInput and VoodooI2CHID.
2. **PCI match:** IORegistry shows `8086:43E9` attached to `VoodooI2CPCIController` (or its corresponding controller service) and a controller nub.
3. **ACPI child publication:** the nub enumerates `TPD0` under `I2C1`.
4. **HID binding:** VoodooI2CHID publishes an HID service for the `PNP0C50` child.
5. **Input test:** pointer movement, physical click, tap-to-click and two-finger scroll all work.
6. **Stability:** test reboot, sleep and wake separately only after pointer input works.

## Logs to capture

```sh
kmutil showloaded | grep -iE 'VoodooI2C|VoodooGPIO|VoodooInput|VoodooI2CHID'
```

```sh
log show --last 5m --style compact --predicate 'eventMessage CONTAINS[c] "VoodooI2C" OR eventMessage CONTAINS[c] "VoodooGPIO" OR eventMessage CONTAINS[c] "SYNA2BA6"'
```

## Interpret the result

- Core missing from `kmutil`: binary, OpenCore injection, dependency order or kernel compatibility issue.
- Core loaded but PCI controller not matched: personality/PCI-match issue.
- Controller matched but no TPD0 nub: ACPI resource publication or GPIO/interrupt issue.
- TPD0 nub exists but no HID service: HID descriptor or IOKit personality matching issue.
- HID service exists but no motion: polling/report parser/protocol issue. At this point compare generic HID with the proprietary Synaptics satellite as a separate controlled test.

Change one layer at a time and save the matching log with each EFI revision. Do not change boot arguments, ACPI and kext versions simultaneously.
