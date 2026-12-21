import unittest
from tools.vectors import RegisterBank, generate, OKAY, SLVERR


class ModelTests(unittest.TestCase):
    def test_reset_and_isolation(self):
        m = RegisterBank()
        m.write(0, 0x12345678, 15)
        self.assertEqual(m.read(0), (OKAY, 0x12345678))
        self.assertEqual(m.read(4), (OKAY, 0))
        m.reset()
        self.assertEqual(m.read(0), (OKAY, 0))

    def test_all_masks(self):
        for strobe in range(16):
            with self.subTest(strobe=strobe):
                m = RegisterBank()
                m.write(0, 0x11223344, 15)
                m.write(0, 0xAABBCCDD, strobe)
                expected = bytes(new if strobe & (1 << i) else old
                                 for i, (old,new) in enumerate(zip(
                                     bytes.fromhex("44332211"), bytes.fromhex("ddccbbaa"))))
                self.assertEqual(m.read(0), (OKAY, int.from_bytes(expected, "little")))

    def test_bad_addresses_do_not_alias(self):
        m = RegisterBank()
        m.write(0, 0xDEADBEEF, 15)
        for a in (-4, 1, 63, 64, 0xFFFFFFFF):
            self.assertEqual(m.write(a, 0, 15), SLVERR)
            self.assertEqual(m.read(a), (SLVERR, 0))
        self.assertEqual(m.read(0), (OKAY, 0xDEADBEEF))

    def test_example_partial_write(self):
        m = RegisterBank()
        m.write(0, 0x11223344, 15)
        m.write(0, 0xAABBCCDD, 5)
        self.assertEqual(m.read(0), (OKAY, 0x11BB33DD))

    def test_reproducibility(self):
        self.assertEqual(generate(476), generate(476))
        self.assertNotEqual(generate(476), generate(477))

    def test_vector_coverage(self):
        rows = generate()
        writes = [r for r in rows if r[0] == 0]
        self.assertEqual({r[3] for r in writes}, set(range(16)))
        self.assertTrue(any(r[4] > r[5] for r in writes))
        self.assertTrue(any(r[4] < r[5] for r in writes))
        self.assertTrue(any(r[4] == r[5] for r in writes))
        self.assertTrue(any(r[6] for r in rows))
        self.assertTrue(any(r[7] == SLVERR for r in rows))
        self.assertEqual(sum(r[0] == 2 for r in rows), 1)


if __name__ == "__main__":
    unittest.main()
