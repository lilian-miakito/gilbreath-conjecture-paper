# Finite verification of the Proth–Gilbreath conjecture up to 10¹⁶

[Paper](paper/finite-verification.pdf) · [LaTeX source](paper/finite-verification.tex) · [Lean](proofs/Diagonal.lean) · [Results](results/) · [Campaign driver](campaign/run.py)

The calculation covered 279,238,341,033,925 primes in $[2,10^{16})$. The deepest recorded interior entry above 2 is a 4 at order 968, ending at 1,693,182,318,771,707. The terminal check gives $G=969$ in the convention of the paper.

## Checking the results

Run the following commands in this directory.

~~~sh
make evidence
make proofs
make test JOBS=4
make smoke JOBS=4
~~~

- `make evidence` uses Python 3 to check the prefix, coverage, counts and worker reports, recompute the witness for each window and verify the right boundary. It also reproduces the figure and table in the paper and the perturbations of the first 61 witnesses. The reports supply the counts and outcomes of the interior scans.
- `make proofs` checks the diagonal skip, exact recovery, preservation of the edge and the example at orders 265 and 266 in Lean 4.36.0. It imports the [shared triangle definitions and parity lemmas](../optimized-verification/proofs/). The proofs concern the mathematical rules. The numerical inputs to the figure are checked by [check_paper.py](paper/check_paper.py).
- `make test` builds the original CPU verifier, checks its prime streams against upstream primesieve and tests recovery and joins.
- `make smoke` builds the instrumented verifier, checks two windows of unequal length after $10^9$, and loads both checkpoints again. The test stops at 1,003,000,000.
- `make paper` builds the article in `build/paper/` using pdfLaTeX and BibTeX.

## Reproducing the calculation

The native implementation, build scripts, profiles, upstream archive and tests come from `gilbreath-cpu` revision `46cda2011d99c83a3f7a463cbb2f003326ce3966`. The [instrumentation](campaign/instrumentation/) comes from the paper's source bundle. It operates on a build copy. The local driver keeps the original window and witness checks and writes checkpoints to a directory. Resuming requires the same instrumented binaries and settings.

The following commands request **the entire calculation** on the 192-worker profile. They require substantial CPU time.

~~~sh
make campaign PROFILE=c9g JOBS=8
python3 campaign/run.py --full runs/full
~~~

The driver checks the prefix below $10^9$ and then processes 814 consecutive windows. Each full window covers 12,288,000,000,000 integers. A shorter final window ends at $10^{16}$. The driver checks the final count and the right boundary and submits the native reports to `join`. A failed or partial run has no final verdict.

## Native verifier

The prime difference triangle is defined by

$$
a_{n,0} = p_n, \qquad a_{n,r} = \lvert a_{n,r-1} - a_{n-1,r-1} \rvert \quad (1\le r<n),
$$

where $p_n$ is the $n$th prime, with $p_1=2$. Gilbreath’s conjecture states that $a_{n,n-1}=1$ for every $n\ge 2$.

The verifier checks the initial left edge directly and seeks a row whose first entry is 1 and whose remaining entries are 0 or 2. Every subsequent row has the same property.

The prefix and every window start at depth 65,536 in the triangle of halved odd-prime gaps. Blocks stop early when binarity is established. If a nonbinary entry survives at 65,536, exact replay checks its possible descendants at increasing depths and can reach the left edge.

## Compilation

The build uses a GNU11 C compiler, a C++17 compiler, `ar`, `tar`, `find`, `xargs` and either `sha256sum` or `shasum`. ARM64 uses native NEON instructions. On x86-64 the build requires SIMDe headers (`libsimde-dev` on Debian). Tests require Python 3.

```sh
./cpu.sh test config/m5-pro.hpp
```

`build` produces `build/gilbreath-cpu`. `test` also runs the test suite. Profiles are provided for the [Apple M5 Pro](config/m5-pro.hpp) and [AWS C9g.48xlarge](config/c9g-48xlarge.hpp). Make defaults to the Apple profile and `./cpu.sh build` to the C9g profile. Other CPUs require [local tuning](TUNING.md) for best performance.

## Usage

- `prefix STOP [WORKERS]` checks the primes in `[2, STOP)` for `3 ≤ STOP ≤ 10⁹`, with 1–256 workers.
- `verify START [WIDTH [WORKERS [WINDOWS]]]` checks consecutive windows from `START ≥ 10⁹`. Each window spans at least 1,024 integers per worker and at most $64\times10^{12}$ integers. The exclusive end must be below $2^{62}$. The default is one window. The profile supplies the default width and worker count. Up to 384 workers are supported, subject to CPU affinity on Linux.
- `join [WORKERS]` reads successful verifier outputs on standard input in any order. It uses their reported counts and depths, requires contiguous, disjoint intervals and recomputes boundaries that need a deeper row. Its output gives the exact interval covered and can be used in a subsequent join.

The example checks the prefix and two adjoining windows, covering $[2, 1\,002\,000\,000)$.

```sh
./cpu.sh prefix 1000000000 2 > build/prefix.log &&
./cpu.sh verify 1000000000 1000000 2 2 > build/windows.log &&
cat build/prefix.log build/windows.log | ./cpu.sh join 2
```

Only a union starting at 2 certifies the left edge throughout the prefix. Independent jobs can run in any order.

Exit status 0 denotes a completed check. Status 2 reports a computed counterexample with its row, terminating prime and leftmost value. Invalid inputs and execution errors return status 1.
