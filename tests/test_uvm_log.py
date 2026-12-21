import unittest
from tools.check_uvm_log import check

class LogTests(unittest.TestCase):
    def test_pass(self):
        self.assertTrue(check("UVM_INFO [COUNT] Checked 8 responses\nUVM_ERROR : 0\nUVM_FATAL : 0\n"))
    def test_failures(self):
        for log in ("", "UVM_ERROR : 0\nUVM_FATAL : 0",
                    "[COUNT] Checked 8 responses\nUVM_ERROR : 1\nUVM_FATAL : 0",
                    "[COUNT] Checked 8 responses\nUVM_ERROR : 0\nUVM_FATAL : 1"):
            with self.subTest(log=log):
                self.assertFalse(check(log))
