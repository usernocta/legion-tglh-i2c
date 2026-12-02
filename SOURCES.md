# Sources and provenance

1. VoodooI2C upstream master, pinned source revision `3e30404d201626a322660dd13e6902805035ea2c`:
   <https://github.com/VoodooI2C/VoodooI2C/tree/3e30404d201626a322660dd13e6902805035ea2c>
2. Upstream PR #586, merged 2026-10-25, introducing Tiger Lake-H, Alder Lake, Raptor Lake and corresponding GPIO support:
   <https://github.com/VoodooI2C/VoodooI2C/pull/586>
3. Linux v6.17 Intel LPSS PCI controller table and BXT I2C timing profile:
   <https://github.com/torvalds/linux/blob/v6.17/drivers/mfd/intel-lpss-pci.c>
4. VoodooI2C satellite documentation: `PNP0C50` is the I2C-HID compatible ID supported by VoodooI2CHID:
   <https://github.com/VoodooI2C/VoodooI2C/blob/master/Documentation/Satellites.md>
5. Near-peer hardware reference, ASUS i5-11400H / Tiger Lake-H `8086:43E8`, using VoodooI2C + VoodooI2CHID:
   <https://github.com/2001xiaoli/Asus-FX506HEB_i5-11400H_Hackintosh>

Additional pinned build inputs are recorded in `UPSTREAM-PIN.txt`: MacKernelSDK and the VoodooInput bootstrap script. The package also contains a read-only verifier for the supplied DSDT export and a first-boot test plan.

This package contains original scripts and notes plus an IOKit personality fragment derived from the upstream BSD-licensed project. It does not redistribute upstream kext binaries or the user's complete DSDT.
