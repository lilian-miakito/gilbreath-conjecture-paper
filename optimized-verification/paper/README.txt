Verifying the Proth–Gilbreath conjecture using prime-gap bounds
Lilian Delaveau and Russell Moore

English manuscript
  pdflatex -interaction=nonstopmode -halt-on-error efficient-verification.tex
  pdflatex -interaction=nonstopmode -halt-on-error efficient-verification.tex

The TeX file contains all 12 vector figures and the bibliography.
The supplement work-estimates.md gives the derivations for Section 7
and describes the checks below.

Examples and journal (Python 3.9 or later, standard library, assertions enabled)
  python3 check_example.py
  python3 check_reversal.py
  python3 check_journal.py

The first two programs verify examples directly from differences. The third
uses ../results/journal.log.gz and checks the joins, witness searches and binary cuts
of a calculation below 10^14. It takes the primality and rank data, gap
bounds, input parity words and results of direct block checks as given.
It also reproduces the comparisons of Sections 6.2 and 7.2 and work-estimates.md,
including the longest zero runs and witness search delays.

Formal proofs (Lean 4.36.0, standard library)
  sh ../proofs/verifier.sh

The proof scripts use zero-based half-gap indices and depths. The paper
uses prime ranks n starting at 1 and orders r starting at 1 for half-gaps.
The mapping and the scope of each proof are given in work-estimates.md.
