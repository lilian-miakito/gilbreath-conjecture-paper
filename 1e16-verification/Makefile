PROFILE ?= mac
ifeq ($(PROFILE),mac)
CONFIG = config/m5-pro.hpp
else ifeq ($(PROFILE),c9g)
CONFIG = config/c9g-48xlarge.hpp
else
$(error Choose PROFILE=mac or PROFILE=c9g)
endif

export PYTHONOPTIMIZE := 0
export PYTHONDONTWRITEBYTECODE := 1
.PHONY: build test campaign smoke evidence proofs paper check
build test:
	sh cpu.sh $@ $(CONFIG)

campaign:
	sh campaign/build.sh $(CONFIG)

smoke: campaign
	python3 campaign/smoke.py

evidence:
	python3 campaign/check.py
	python3 results/replay.py
	python3 paper/check_paper.py

proofs:
	mkdir -p build/lean
	cd ../optimized-verification/proofs && lean -o ../../1e16-verification/build/lean/Certificat.olean Certificat.lean
	cd ../optimized-verification/proofs && LEAN_PATH=../../1e16-verification/build/lean lean -o ../../1e16-verification/build/lean/Parites.olean Parites.lean
	cd proofs && LEAN_PATH=../build/lean lean Diagonal.lean

paper:
	mkdir -p build/paper
	cp paper/*.tex paper/*.tikz paper/*.bib build/paper/
	cd build/paper && pdflatex -interaction=nonstopmode -halt-on-error finite-verification.tex
	cd build/paper && bibtex finite-verification
	cd build/paper && pdflatex -interaction=nonstopmode -halt-on-error finite-verification.tex
	cd build/paper && pdflatex -interaction=nonstopmode -halt-on-error finite-verification.tex

check: test smoke evidence proofs paper
