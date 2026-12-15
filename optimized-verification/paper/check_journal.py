"""Reproduce the cuts of the archived 10^14 run and compare two profiles.

Usage: python3 check_journal.py
Requires Python 3.9+ with assertions enabled. Standard library only.

This calculation takes all rank, parity, ceiling and native leaf data as
inputs. It checks the block joins and sampled witness searches. It
uses a full 1,024-bit Pascal grid built by prefix XOR at each step.
"""
from collections import Counter
import hashlib
import gzip
import io
from itertools import accumulate, chain
from operator import xor
from pathlib import Path

DEPTH = 65_536
WIDTH = 1024
MASKS = [sum(1 << j for j in range(WIDTH) if j & (1 << r)) for r in range(10)]
SHA = "679718c6dde1a86df8f55416f8d26661dde898ba14467aa02d63984491c2ba42"


def transform(words):
    """All subset XORs for the low ten bits of the order offset."""
    assert len(words) == 16
    x = sum(u << (64*j) for j, u in enumerate(words))
    for r, mask in enumerate(MASKS):
        x ^= (x << (1 << r)) & mask
    return x


def advance(bits, word):
    # new[j] = old[j-1] XOR new[j-1] for j > 0.
    return list(accumulate(chain([word], bits), xor))


def long_zero_run(bits):
    """Longest zero run of length at least 24, or zero if none exists.

    The groups are contiguous in sample order. In little-endian layout every
    run of 24 or more zeros contains two consecutive whole zero bytes. Extend
    the maximal strings of zero bytes into either neighbouring nonzero byte.
    This includes runs crossing a group boundary or touching a column end.
    """
    raw = b"".join(group.to_bytes(WIDTH // 8, "little") for group in bits)
    longest = 0
    i = raw.find(b"\x00\x00")
    while i != -1:
        j = i + 2
        while j < len(raw) and raw[j] == 0:
            j += 1
        left = 8 - raw[i-1].bit_length() if i else 0
        right = (raw[j] & -raw[j]).bit_length()-1 if j < len(raw) else 0
        longest = max(longest, 8*(j-i)+left+right)
        i = raw.find(b"\x00\x00", j)
    return longest if longest >= 24 else 0


def test_runs():
    mask = (1 << WIDTH) - 1
    for start in [0, 3, 5, 7, WIDTH-17, WIDTH-4, WIDTH+3, 2*WIDTH-32]:
        for size in (23, 24, 28, 31, 32, 34, 41):
            if start+size <= 2*WIDTH:
                x = (1 << (2*WIDTH))-1 - (((1 << size)-1) << start)
                assert long_zero_run([x & mask, x >> WIDTH]) == (size if size>=24 else 0)
    assert long_zero_run([0, 0]) == 2*WIDTH


def transfer(bits, incoming, step, length, delays=None):
    """Input and output use depth zero for the raw half-gaps."""
    outgoing = [0]
    for cut in incoming[1:]:
        j, v = divmod(max(cut, outgoing[-1]), step)
        first_sample = j * WIDTH + min(v, WIDTH)
        while j < len(bits):
            candidates = bits[j] >> v if v < WIDTH else 0
            if candidates:
                break
            j += 1
            v = 0
        else:
            return None
        witness = j*step + v + (candidates & -candidates).bit_length() - 1
        if witness + step >= length:
            return None
        if delays is not None:
            delay = j * WIDTH + (witness % step) - first_sample
            assert delay >= 0
            delays[delay] += 1
        outgoing.append(witness + step)
    return outgoing


def compare(grid, length, old, fresh):
    assert len(old) == len(fresh) == 337
    print("Input length", length, "half-gaps")
    print("Inherited cuts at levels 269 and 1", old[-269]+1, old[-1]+1)
    print("Cut from reversal", fresh[-1]+1)
    assert length == 373_662_154_752
    assert (old[-269]+1, old[-1]+1) == (350_375_379_038, 368_561_881_696)
    assert fresh[1:] == [65_536]*336
    expected = [(368_628_990_561, 22_615_687_509), (None, 45_231_374_650),
                (None, 90_462_748_991), (None, 180_925_497_696),
                (None, 361_850_995_037)]
    for name, profile in (("inherited", old), ("refreshed", fresh)):
        # At level k an outgoing binary cut needs k more steps of room.
        strict = min(((length - 1 - profile[-k]) // k, k)
                     for k in range(1, len(profile)))
        # Theorem 3 only requires the last witness to fit.
        relaxed = min(((length - 1 - profile[-k]) // (k - 1), k)
                      for k in range(2, len(profile)))
        print(name, "step limit and binding level", strict, "relaxed", relaxed)
        assert relaxed == ((86_890_954, 269) if profile is old else (1_115_409_221, 336))
        if profile is old:
            assert strict == (86_567_939, 269)
    for e in range(26, 31):
        s = 1 << e
        assert length % s == 0
        bits = []
        for x in range(s, length+1, s):
            bits = advance(bits, grid[x, 0])
        row = []
        for profile in (old, fresh):
            out = transfer(bits, profile, s, length)
            row.append(out[-1]+1 if out else None)
        print("2^%d, outgoing orders (inherited, refreshed)" % e, row)
        assert tuple(row) == expected[e-26]


def check(stream):
    head = next(stream).split()
    assert head == ["G21","100000000000000","3204941750800","23,26,30","0","402"]
    target, size = map(int,head[1:3])
    grid, results, sides, points = {}, {}, {}, {}
    leaves = native = witnesses = transfers = reverse = comparisons = 0
    samples = 0
    delays = Counter()
    longest = {}
    for line in stream:
        kind, *data = line.split()
        if kind == "A":
            k, p, flag, *words = map(int, data)
            assert k not in points and 0 <= k <= size and 3 <= p < target
            assert flag in range(4) and len(words) == 16*((flag & 1)+(flag >> 1))
            assert all(0 <= w < 1<<64 for w in words)
            points[k] = p
            if flag & 1:
                grid[k, 0] = transform(words[:16])
            if flag & 2:
                grid[k, 1] = transform(words[-16:])
        elif kind == "L":
            off, length, lo, hi = map(int, data)
            assert off >= 0 and length > DEPTH and off + length <= size
            assert lo == (points[off]+1 if off else 2) and hi == points[off+length]+1
            assert (off,length) not in sides
            sides[off,length] = 3  # A directly checked row supplies both boundaries.
            leaves += 1
            native += hi-lo
        elif kind == "B":
            off, length, initial_length, step, rev, ceiling = map(int, data)
            assert 0 <= off and DEPTH < initial_length < length and off+length <= size
            assert rev in (0,1) and step >= WIDTH and step & (step-1) == 0
            assert initial_length % step == 0 and (not rev or length % step == 0)
            start = off + (length-initial_length if rev else 0)
            assert sides[start,initial_length] == 3
            bits = []
            profile = [0] + [DEPTH] * (ceiling-1)
            for k in range(step, length, step):
                pos = off + (length-k if rev else k)
                bits = advance(bits, grid[pos, rev])
                if k < initial_length:
                    continue
                tag, end, m, logged = next(stream).split()
                assert tag == "P" and int(end) == min(k+step, length)
                assert int(m) >= len(profile)
                profile = [0]*(int(m)-len(profile)) + profile
                if k == initial_length and off == 0 and step == (1 << 30):
                    assert (off, initial_length, 1) in results
                    comparisons += 1
                    compare(grid, initial_length, results[off, initial_length, 0], profile)
                assert len(bits)*step == k
                samples += len(bits)*WIDTH
                key = (step.bit_length()-1, rev)
                run = long_zero_run(bits)
                if run > longest.get(key, 0):
                    # Independent check on each new record.
                    value = int.from_bytes(b"".join(x.to_bytes(WIDTH//8, "little") for x in bits), "little")
                    column = bin(value)[2:].zfill(len(bits)*WIDTH)
                    assert max(map(len, column.split("1"))) == run
                    longest[key] = run
                profile = transfer(bits, profile, step, k, delays)
                assert profile is not None and profile[-1] == int(logged)
                witnesses += len(profile)-1
                transfers += 1
                reverse += rev
            flag = 1 << rev
            assert not (sides.get((off,length),0) & flag)
            sides[off,length] = sides.get((off,length),0) | flag
            results[off, length, rev] = profile
        elif kind == "END":
            assert (leaves,native,len(points),transfers,reverse,witnesses) == tuple(map(int,data))
            assert sides[0,size] == 1 and points[0] == 3 and comparisons == 1
            assert next(stream).strip() == f"FIN TABLE {target}" and not stream.read()
            print("Checked joins of", leaves, "direct blocks and",len(results),"sweeps.")
            print("Matched", transfers, "cuts including", reverse, "reverse transfers.")
            print("Recomputed", witnesses, "witnesses.")
            assert sum(delays.values()) == witnesses == 7_548_692
            assert samples == 52_235_171_840
            assert longest == {(23,0):30, (23,1):32, (26,0):34, (26,1):34, (30,0):30}
            assert max(delays) == 28
            fast = sum(delays[d] for d in range(5))
            assert fast == 7_289_495 and round(100*fast/witnesses, 2) == 96.57
            print("Sampled bits:", samples, "maximum runs per (step exponent, reverse):", longest)
            print("Maximum delay:",max(delays), "samples. At most four:",fast, "of",witnesses)
            return
        else:
            raise ValueError("Unknown record")
    raise ValueError("Missing END")


if __name__ == "__main__":
    if not __debug__:
        raise SystemExit("Enable Python assertions.")
    test_runs()
    log = gzip.decompress((Path(__file__).resolve().parents[1] / "results/journal.log.gz").read_bytes())
    if hashlib.sha256(log).hexdigest() != SHA:
        raise SystemExit("Expected the archived 10^14 journal.")
    with io.StringIO(log.decode("ascii")) as stream:
        check(stream)
