export PYTHONOPTIMIZE := 0
export PYTHONDONTWRITEBYTECODE := 1
.PHONY: test proofs examples journal paper check

test: proofs examples journal

proofs:
	sh proofs/verifier.sh

examples:
	python3 paper/check_example.py
	python3 paper/check_reversal.py

journal:
	python3 paper/check_journal.py

paper:
	mkdir -p build/paper
	cd paper && pdflatex -interaction=nonstopmode -halt-on-error -output-directory=../build/paper efficient-verification.tex
	cd paper && pdflatex -interaction=nonstopmode -halt-on-error -output-directory=../build/paper efficient-verification.tex

check: test paper
