"""Check flat and tree joins of independently scheduled, unequal windows."""
from concurrent.futures import ThreadPoolExecutor
from itertools import permutations
import os
import subprocess
import sys

binary = sys.argv[1]
bounds = [10**16 - offset for offset in (300_000_000, 273_000_000, 161_000_000, 50_000_000, 0)]


def window(i):
    return subprocess.check_output([binary, "verify", str(bounds[i]), str(bounds[i + 1] - bounds[i]),
                                    str(1 + i % 2), "1"], text=True)


def join(outputs):
    return subprocess.check_output([binary, "join", "2"], input="".join(outputs), text=True)


with ThreadPoolExecutor(4) as pool:
    logs = list(pool.map(window, range(4)))

expected = f"window [{bounds[0]},{bounds[-1]}) primes=8145218 failures=0 depth=65536\n"
for order in permutations(logs):
    assert join(order) == expected
assert join([join(logs[2:][::-1]), join(logs[:2][::-1])]) == expected
print("Independent windows: all 24 orders and a tree join passed")

prefix = "prefix [2,5) primes=2 failures=0 depth=65536"
for record in (prefix, prefix + " primes=1\n", prefix + " depth=1\n",
               prefix + " failures=0\n", prefix + " initial_failures=1\n",
               prefix + " initial_failures=0 initial_failures=0\n",
               prefix.replace("failures=0", "failures=1 failures=0") + "\n"):
    rejected = subprocess.run([binary, "join"], input=record, text=True, capture_output=True)
    assert rejected.returncode == 1 and not rejected.stdout

if os.path.exists("/dev/full"):
    with open("/dev/full", "wb", buffering=0) as full:
        for args in (["prefix", "5", "1"], ["join", "1"], ["verify", "1000000000", "1024", "1"]):
            rejected = subprocess.run([binary, *args], input=prefix + "\n", text=True,
                                      stdout=full, stderr=subprocess.PIPE)
            assert rejected.returncode == 1
