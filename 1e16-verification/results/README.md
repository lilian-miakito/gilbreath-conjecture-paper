# Recorded calculation

The [checker](../campaign/check.py) reads the following files with Python's standard library. Run `make evidence` in the [parent directory](../).

| File | Contents |
|---|---|
| [prefix.json](prefix.json) | Native and instrumented prefix reports through the exclusive bound $10^9$, with one witness. |
| [windows.jsonl.gz](windows.jsonl.gz) | One JSON record per consecutive window, in increasing order. Each contains the integer interval, prime count, 192 worker reports, native verdict and one witness with its full prime support. |
| [summary.json](summary.json) | Totals, maximum witness, terminal prime support and row, plus SHA-256 digests of the four data inputs. |
| [deepest-witness.csv](deepest-witness.csv) | The 969 consecutive primes supporting the value 4 at order 968. |
| [witnesses.csv](witnesses.csv) | Endpoints, orders and values used by the [perturbation experiment](replay.py). |

The original prefix and window files were matched against the campaign manifest before packing. This export omits infrastructure identifiers, concatenates window records and recalculates the digests for the distributed files. The archive preserves the mathematical fields and the individual report lines.

For each witness the checker identifies the reported maximum, verifies the consecutive prime support and evaluates the triangle by ordinary absolute differences. The check of the right boundary uses primes on both sides of $10^{16}$. The stored witnesses allow independent checks of specific cells. Certifying every interior cell again requires rerunning the verifier.
