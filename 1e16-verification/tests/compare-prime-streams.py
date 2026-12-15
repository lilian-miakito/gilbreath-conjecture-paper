"""Compare the ordered prime values from stock primesieve and the verifier."""
import json
import subprocess
import sys

stock, candidate = sys.argv[1:]
square = 99_999_989**2
intervals = [
    (10**9, 65_539),
    (10**16 - 137, 1_027),
    (square - 10_000, 20_003),
    (10_100_000_000_000_037, 64_123_457),  # Ordinary buckets beyond the cofactor table.
    (10**16 - 1_000_000_001, 2_000_000_013),
    (10**16 + 37, 2_000_000_059),
    (square - 1_500_000_001, 4_100_000_059),  # Crosses a prime square and two marking groups.
]
for start, width in intervals:
    bounds = [str(start), str(width)]
    with subprocess.Popen([stock, *bounds], stdout=subprocess.PIPE) as ref, \
         subprocess.Popen([candidate, *bounds], stdout=subprocess.PIPE) as actual:
        total = 0
        while True:
            expected = ref.stdout.read(1 << 20)
            if actual.stdout.read(1 << 20) != expected:
                raise ValueError(f"Prime stream mismatch for start={start} at byte block {total}")
            if not expected:
                break
            total += len(expected)
        statuses = ref.wait(), actual.wait()
        if any(statuses) or not total or total % 8:
            raise RuntimeError(f"Incomplete stream at {start}, bytes={total}, codes={statuses}")
    print(json.dumps(dict(stage="prime-stream", start=start, width=width, primes=total // 8)), flush=True)
