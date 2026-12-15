# Verifying the Proth–Gilbreath conjecture using prime-gap bounds

Lilian Delaveau and Russell Moore

[Paper](../efficient-verification.pdf) · [LaTeX source](paper/efficient-verification.tex) · [Supplement](paper/work-estimates.md) · [Gap bounds](data/) · [Recorded calculation](results/journal.log.gz)

## Reproducing the examples and comparisons

Run `make test` in this directory with Python 3.9 or later and Lean 4.36.0. Both use only their standard libraries. Each check can also be run separately.

| Command | Scope |
|---|---|
| `make examples` | Computes the small triangles and checks the continuations, reversal and boundary examples. |
| `make journal` | Reproduces the comparisons in Sections 6.2 and 7.2 from the archived calculation below $10^{14}$. |
| `make proofs` | Checks the Lean files listed below. |
| `make paper` | Compiles the manuscript with pdfLaTeX in `build/paper/`. |

The [replay script](paper/check_journal.py) takes the recorded prime ranks, gap bounds, parity words and direct block results as inputs. It reconstructs the witnesses and checks the joins and the binary cuts. The program that generated this journal is not included.

## Formal proofs

The [supplement](paper/work-estimates.md#formal-statements) relates the indices in the paper to the Lean definitions.

- [Certificat.lean](proofs/Certificat.lean) proves the edge criterion, propagation and composition of successive bounds.
- [Parites.lean](proofs/Parites.lean) proves the parity identities and recovery of witnesses.
- [Miroir.lean](proofs/Miroir.lean) proves reversal and the transfer of bounds between sweeps.
- [Local.lean](proofs/Local.lean) derives local gap bounds from chains of anchors and applies them to a jump.
- [Rejeu.lean](proofs/Rejeu.lean) defines a check on supplied blocks. Its inputs include a verified initial block and authenticated ranks and parities.
