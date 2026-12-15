"""Replay the prime-gap perturbation experiment from witnesses.csv using Python 3 and the sieve of Eratosthenes.

Run: python3 replay.py
No archive, network access, or third-party modules are required.
"""

import csv
from collections import Counter
from math import isqrt
from pathlib import Path


def sieving_primes(limit):
    flags = bytearray([1]) * (limit + 1)
    flags[:2] = b"\x00\x00"
    for p in range(2, isqrt(limit) + 1):
        if flags[p]:
            start = p * p
            flags[start::p] = bytes((limit - start) // p + 1)
    return [i for i in range(3, limit + 1, 2) if flags[i]]


def interval_primes(lo, hi, factors):
    # Both endpoints in the table are odd and greater than two.
    size = (hi - lo) // 2 + 1
    flags = bytearray([1]) * size
    for p in factors:
        if p * p > hi:
            break
        first = max(p * p, ((lo + p - 1) // p) * p)
        if first % 2 == 0:
            first += p
        if first <= hi:
            i = (first - lo) // 2
            flags[i::p] = bytes((size - 1 - i) // p + 1)
    return [lo + 2 * i for i, present in enumerate(flags) if present]


def apex(gaps):
    while len(gaps) > 1:
        gaps = [abs(a - b) for a, b in zip(gaps, gaps[1:])]
    return gaps[0]


def main():
    with Path(__file__).with_name("witnesses.csv").open() as source:
        records = [{k: int(v) for k, v in row.items()} for row in csv.DictReader(source)]
    if [r["window"] for r in records] != list(range(61)):
        raise ValueError("Expected the first 61 windows in order")
    factors = sieving_primes(isqrt(max(r["last_prime"] for r in records)))
    counts = {name: Counter() for name in ("Original", "Largest to minimum",
                                           "Largest minus four", "Second largest to minimum")}
    for rec in records:
        lo, hi = rec["first_prime"], rec["last_prime"]
        primes = interval_primes(lo, hi, factors)
        if len(primes) != rec["order"] + 1 or primes[0] != lo or primes[-1] != hi:
            raise ValueError(f"Prime support disagrees in window {rec['window']}")
        gaps = [b - a for a, b in zip(primes, primes[1:])]
        value = apex(gaps)
        if value != rec["apex"]:
            raise ValueError(f"Original apex disagrees in window {rec['window']}")
        counts["Original"][value] += 1
        # Stable sorting breaks ties at the leftmost occurrence.
        i, j = sorted(range(len(gaps)), key=lambda k: -gaps[k])[:2]
        for name, index, replacement in (
            ("Largest to minimum", i, gaps[i] % 4 or 4),
            ("Largest minus four", i, gaps[i] - 4),
            ("Second largest to minimum", j, gaps[j] % 4 or 4),
        ):
            modified = gaps.copy()
            modified[index] = replacement
            counts[name][apex(modified)] += 1
    for name, outcomes in counts.items():
        print(name, dict(sorted(outcomes.items())))


if __name__ == "__main__":
    main()
