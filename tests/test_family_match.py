#!/usr/bin/env python3
"""No external dependencies; validates Tiger Lake-H PCI mask arithmetic."""
import unittest

MASK = 0xFFFCFFFF
BASE = 0x43E88086 & MASK


class TigerLakeHFamilyMatchTests(unittest.TestCase):
    def test_supported_device_ids_match(self):
        for dev in (0x43E8, 0x43E9, 0x43EA, 0x43EB):
            with self.subTest(device_id=hex(dev)):
                ident = (dev << 16) | 0x8086
                self.assertEqual(ident & MASK, BASE)

    def test_adjacent_device_ids_do_not_match(self):
        for dev in (0x43E7, 0x43EC, 0x43F0):
            with self.subTest(device_id=hex(dev)):
                ident = (dev << 16) | 0x8086
                self.assertNotEqual(ident & MASK, BASE)


if __name__ == "__main__":
    unittest.main(verbosity=2)
