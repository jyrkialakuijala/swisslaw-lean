"""A small, well-tested random number generator for the tools' tests: xoshiro256** (Blackman and
Vigna), seeded through splitmix64. Deterministic for a seed, so a failing case can be replayed.

  python3 -I tools/rng.py --selftest
"""
import sys

MASK = (1 << 64) - 1


def splitmix64(state):
    """(next state, output)."""
    state = (state + 0x9E3779B97F4A7C15) & MASK
    z = state
    z = ((z ^ (z >> 30)) * 0xBF58476D1CE4E5B9) & MASK
    z = ((z ^ (z >> 27)) * 0x94D049BB133111EB) & MASK
    return state, z ^ (z >> 31)


def _rotl(x, k):
    return ((x << k) | (x >> (64 - k))) & MASK


class Rng:
    def __init__(self, seed):
        st, self.s = seed & MASK, []
        for _ in range(4):
            st, z = splitmix64(st)
            self.s.append(z)

    def next64(self):
        s = self.s
        result = (_rotl((s[1] * 5) & MASK, 7) * 9) & MASK
        t = (s[1] << 17) & MASK
        s[2] ^= s[0]
        s[3] ^= s[1]
        s[1] ^= s[2]
        s[0] ^= s[3]
        s[2] ^= t
        s[3] = _rotl(s[3], 45)
        return result

    def below(self, n):
        """Uniform in [0, n), without modulo bias (rejection)."""
        if n <= 0:
            raise ValueError(n)
        limit = MASK - (MASK + 1) % n
        while True:
            x = self.next64()
            if x <= limit:
                return x % n

    def choice(self, seq):
        return seq[self.below(len(seq))]


def selftest():
    # splitmix64 from 0: the published first outputs.
    st, a = splitmix64(0)
    st, b = splitmix64(st)
    assert (a, b) == (0xE220A8397B1DCDAF, 0x6E789E6AA1B965F4), (hex(a), hex(b))
    # xoshiro256** against a direct transcription of the reference C code on a fixed state.
    r = Rng(0)
    r.s = [1, 2, 3, 4]
    assert r.next64() == 11520 and r.next64() == 0 and r.next64() == 1509978240
    r = Rng(42)
    xs = [r.below(10) for _ in range(10000)]
    assert all(0 <= x < 10 for x in xs) and all(900 < xs.count(k) < 1100 for k in range(10))
    assert Rng(7).next64() == Rng(7).next64() and Rng(7).next64() != Rng(8).next64()
    # below() rejects the top of the range that would bias it: for n = 10 the last 6 values of 2^64
    # (MASK % 10 == 5); the next value in range is taken instead.
    r = Rng(0)
    r.next64 = iter([MASK, MASK - 3, 13]).__next__
    assert r.below(10) == 3
    print("rng: xoshiro256** and splitmix64 agree with the reference values")


if __name__ == "__main__" and "--selftest" in sys.argv:
    selftest()
