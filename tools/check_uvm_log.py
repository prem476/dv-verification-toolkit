"""Fail a regression on reported UVM errors/fatals or a missing scoreboard verdict."""
import argparse
import re
from pathlib import Path

def check(text: str) -> bool:
    errors = re.findall(r"^\s*UVM_ERROR\s*:\s*(\d+)\s*$", text, re.MULTILINE)
    fatals = re.findall(r"^\s*UVM_FATAL\s*:\s*(\d+)\s*$", text, re.MULTILINE)
    return bool(errors and fatals and
                all(int(n) == 0 for n in errors + fatals) and
                re.search(r"\[COUNT\]\s+Checked [1-9]\d* responses", text))

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    args = parser.parse_args()
    if not check(args.log.read_text(errors="replace")):
        raise SystemExit("FAIL: missing verdict or nonzero UVM error/fatal count")
    print("UVM LOG PASS")
