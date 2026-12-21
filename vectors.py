"""Original register-bank reference model and deterministic stimulus generator."""
from dataclasses import dataclass, field
from pathlib import Path
import argparse
import random

OKAY, SLVERR = 0, 2

@dataclass
class RegisterBank:
    words: list[int] = field(default_factory=lambda: [0] * 16)

    @staticmethod
    def legal(addr: int) -> bool:
        return 0 <= addr < 64 and addr % 4 == 0

    def reset(self):
        self.words[:] = [0] * 16

    def write(self, addr: int, data: int, strobe: int) -> int:
        if not self.legal(addr):
            return SLVERR
        mask = sum(0xFF << (8 * lane) for lane in range(4) if strobe & (1 << lane))
        self.words[addr // 4] = (self.words[addr // 4] & ~mask) | (data & mask)
        return OKAY

    def read(self, addr: int) -> tuple[int, int]:
        return (OKAY, self.words[addr // 4]) if self.legal(addr) else (SLVERR, 0)


def generate(seed=476, count=128):
    rng = random.Random(seed)
    model = RegisterBank()
    rows = []

    def wr(addr, data, strobe, aw=0, w=0, stall=0):
        resp = model.write(addr, data, strobe)
        rows.append((0, addr, data, strobe, aw, w, stall, resp, 0))

    def rd(addr, stall=0):
        resp, data = model.read(addr)
        rows.append((1, addr, 0, 0, 0, 0, stall, resp, data))

    def reset():
        model.reset()
        rows.append((2, 0, 0, 0, 0, 0, 0, 0, 0))

    for a in range(0, 64, 4):
        rd(a)
    wr(0, 0x11223344, 15, 0, 3, 2)
    rd(0, 3)
    wr(0, 0xAABBCCDD, 5, 3, 0, 2)
    rd(0)
    for s in range(16):
        wr(60, 0xDEADBEEF ^ (s * 0x01010101), s, s % 3, (s+1) % 3, s % 4)
        rd(60, s % 3)
    for a in (1, 62, 64, 0xFFFFFFFF):
        wr(a, 0xFFFFFFFF, 15)
        rd(a)
    rd(0)
    rd(60)
    for _ in range(count):
        a = rng.choice(list(range(0, 64, 4)) + [3, 64, 0x1000])
        wr(a, rng.getrandbits(32), rng.randrange(16), rng.randrange(4),
           rng.randrange(4), rng.randrange(4))
        rd(a, rng.randrange(4))
    reset()
    for a in range(0, 64, 4):
        rd(a)
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seed", type=int, default=476)
    parser.add_argument("--count", type=int, default=128)
    parser.add_argument("--out", type=Path, default=Path("build/vectors.txt"))
    args = parser.parse_args()
    if args.count < 0:
        parser.error("--count must be nonnegative")
    rows = generate(args.seed, args.count)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text("".join(
        f"{op} {a:08x} {d:08x} {s:x} {aw} {w} {stall} {resp:x} {exp:08x}\n"
        for op,a,d,s,aw,w,stall,resp,exp in rows
    ))
    print(f"Generated {len(rows)} vectors (seed={args.seed}) -> {args.out}")


if __name__ == "__main__":
    main()
