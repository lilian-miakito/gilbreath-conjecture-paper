#!/usr/bin/env python3
"""Check archived reports, witness cones, terminal halo and the paper's CSV files."""
import csv
import gzip
import hashlib
import json
from pathlib import Path

from certificat import (COUNT_START, COUNT_STOP, DEPTH, START, STOP, WIDTH, WORKERS,
                        bounds, first_stable, origin_records, replay, require, window_records)

RESULTS = Path(__file__).resolve().parents[1] / "results"


def check(directory):
    summary = json.loads((directory / "summary.json").read_text())
    for name in ("windows.jsonl.gz", "prefix.json", "deepest-witness.csv", "witnesses.csv"):
        digest = hashlib.sha256((directory / name).read_bytes()).hexdigest()
        require(summary["sha256"][name] == digest, f"Digest mismatch for {name}")
    prefix = json.loads((directory / "prefix.json").read_text())
    winner = origin_records(prefix["native"], prefix["exact"], START, COUNT_START)
    deepest = prefix["cone"]
    replay(deepest, winner)
    count = COUNT_START
    windows = bounds(START, STOP, WIDTH)
    with (directory / "witnesses.csv").open(newline="") as src:
        sample = [[int(v) for v in row] for row in list(csv.reader(src))[1:]]
    require(len(sample) == 61, "Wrong sample size")
    with gzip.open(directory / "windows.jsonl.gz", "rt") as source:
        for i, interval in enumerate(windows):
            line = source.readline()
            require(bool(line), f"Missing window {i}")
            item = json.loads(line)
            require(item["index"] == i and item["interval"] == list(interval), "Window mismatch")
            n, winner = window_records(item["logs"], interval, WORKERS, item["mode"])
            require(n == item["count"] and winner is not None, f"Incomplete window {i}")
            cone = item["cone"]
            replay(cone, winner)
            if i < len(sample):
                require(sample[i] == [i, cone["primes"][0], cone["endpoint"],
                                      cone["order"], cone["value"]], "Paper sample mismatch")
            if cone["order"] > deepest["order"]:
                deepest = cone
            count += n
        require(not source.read(1), "Extra data after the last window")
    with (directory / "deepest-witness.csv").open(newline="") as src:
        primes = [int(row["prime"]) for row in csv.DictReader(src)]
    require(primes == deepest["primes"], "Incorrect deepest witness")
    require(count == COUNT_STOP, "Unexpected prime count")
    halo = first_stable(STOP, deepest["order"])
    require(summary == dict(status="complet", borne=STOP, premiers=count, fenetres=len(windows),
                            coupe_demi_ecarts=DEPTH, borne_inferieure_G=deepest["order"]+1,
                            temoin_maximal={k: deepest[k] for k in ("order", "value", "endpoint")},
                            bord_droit=halo, sha256=summary["sha256"]), "Final summary mismatch")
    print(f"Checked prefix, {len(windows)} windows, {WORKERS * len(windows)} worker reports,"
          f" {count} reported primes, deepest order {deepest['order']}, halo G={halo['G']}")


if __name__ == "__main__":
    check(RESULTS)
