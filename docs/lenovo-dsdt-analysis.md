# Lenovo DSDT analysis (from the user's supplied System DSDT.dsl)

This note records only the input-device path and resources relevant to the I2C driver.

## ACPI namespace

The DSDT defines `Scope (\_SB.PC00.I2C1)` and then `Device (TPD0)` beneath it. For `TPTY == 0x02`, `TPD0._INI` assigns:

- `_HID = "SYNA2BA6"`
- `_SUB = "SYNA0001"`
- `BADR = 0x2C`
- `HID2 = 0x20`

The device declares `_CID = "PNP0C50"`, `_S0W = 3`, and a firmware `_DSM` that delegates HID descriptor handling to `HIDD(Arg0, Arg1, Arg2, Arg3, HID2)` when `Arg0 == HIDG`.

The I2C resource is produced by `I2CM(I2CX, BADR, SPED)`. The parent scope sets `I2CX = One`; `SPED` is created from the I2C resource's `_SPE` field and the compiled value is 400 kHz. The ACPI address is `0x2C` (7-bit).

`TPD0._CRS` returns:

- `SBFI` when `OSYS < 0x07DC`;
- `I2CM(I2CX, BADR, SPED) + SBFG` when `TPDM == 0`;
- `I2CM(I2CX, BADR, SPED) + SBFI` otherwise.

`SBFG` is a GPIO interrupt resource on `\\_SB.GPI0`, with its pin patched at `_INI`. This is why the default build instructions preserve the firmware `_CRS` and `_DSM` and test polling mode first; the ACPI resource model is not obviously absent.

## PCI function

The IORegistry dump identifies:

- `vendor-id = 8086`
- `device-id = 43E9`
- `subsystem-vendor-id = 17AA`
- `subsystem-id = 3814`
- `compatible = pci17aa,3814; pci8086,43e9; ...`
- `pcidebug = 0:21:1`
- `acpi-path = IOACPIPlane:/_SB/PC00@0/I2C1@150001`

Do not encode the Lenovo subsystem ID into the generic upstream family profile. Other OEMs have different subsystem IDs; the controller family is selected by Intel PCI ID.


## Exact source artifact identity

The supplied original files were inspected locally:

- `System DSDT.aml`: 323,780 bytes, SHA-256 `0f8cd74ea326b26b31952dbfd2077c76523b03f4b3eb7eb92803473ef8582b61`.
- `System DSDT.dsl`: 2,412,325 bytes, SHA-256 `67b6a2c10c5d431b01bcf2e3b327d32007fa2caf5bca7924c998ef16f4c6b8dd`.

The decompiled source block is around lines 61195–61305. `TPD0._CRS` returns `SBFI` for older OSYS, otherwise combines `I2CM(I2CX, BADR, SPED)` with `SBFG` when `TPDM == 0`, or with `SBFI` otherwise. Thus the existing resource layout depends on firmware-selected interrupt mode and should be preserved in the first controller bring-up test.
