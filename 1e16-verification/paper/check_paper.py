"""Reproduce the figure and table from the archived run, after campaign/check.py."""
import csv
import gzip
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "campaign"))
from certificat import (SEED, SLICE, START, STOP, differences, first_stable,
                        numbers, require)

DATA = ROOT / "results"
# Cutoff X, stabilization order, last prime of the displayed witness.
TABLE = [
    (10**13, 635, 7_177_162_612_913),
    (10**14, 693, 19_581_334_194_673),
    (10**15, 800, 613_247_327_907_691),
    (15 * 10**14, 811, 1_212_880_743_846_461),
    (165 * 10**13, 818, 1_620_225_349_956_593),
    (17 * 10**14, 969, 1_693_182_318_771_707),
    (10**16, 969, 1_693_182_318_771_707),
]


def figure():
    with (DATA / "deepest-witness.csv").open(newline="") as f:
        primes = [int(row["prime"]) for row in csv.DictReader(f)]
    require(len(primes) == 969 and primes[0] == 1_693_182_318_736_717
            and primes[-1] == TABLE[-1][2], "Wrong prime support")
    j = primes.index(1_693_182_318_749_851)
    gaps = [v // 2 for v in differences(primes)]
    offsets = [s for s in range(265) if (s & 264) == s]
    require([gaps[j-1-s] for s in offsets] == [30, 12, 61, 6], "Parity inputs")
    pair = []
    row = gaps
    for r in range(1, len(primes)):
        if 258 <= r <= 266:
            pair.append(tuple(row[j-r-1:j-r+1]))
        if r < len(primes)-1:
            row = differences(row)
    require(pair == [(2, 2), (1, 0), (1, 1), (1, 0), (1, 1), (1, 0),
                     (0, 1), (3, 1), (2, 2)], "Figure entries")
    require(row == [2], "Order 968")
    print("Orders 258 to 266, two adjacent half-gap columns", pair)


def table():
    # Each worker reports its maximum with the first gap at depth zero.
    # Including the whole slice containing X can only raise the upper bound.
    # In each case a saved witness strictly below X attains that bound.
    prefix = json.loads((DATA / "prefix.json").read_text())["cone"]
    greatest = prefix["order"]
    saved = {prefix["endpoint"]: prefix}
    next_start, i = START, 0
    with gzip.open(DATA / "windows.jsonl.gz", "rt") as f:
        for w in map(json.loads, f):
            saved[w["cone"]["endpoint"]] = w["cone"]
            for line in w["logs"][:-1]:
                worker = numbers(line, "slice", SLICE)
                require(worker["start"] == next_start, "Discontinuous report")
                next_start = worker["stop"]
                greatest = max(greatest, SEED, worker["order"] + 1)
                while i < len(TABLE) and TABLE[i][0] <= next_start:
                    x, k, q = TABLE[i]
                    cone = saved[q]
                    require(q < x and cone["order"] == greatest == k-1,
                            "Worker bound and interior witness disagree")
                    require(cone["value"] == 4, "Witness value")
                    require(first_stable(x, greatest)["G"] == k, "Right boundary")
                    print(x, k, q, max(differences(cone["primes"])))
                    i += 1
    require(i == len(TABLE) and next_start == STOP, "Missing table entries")


if __name__ == "__main__":
    figure()
    table()
