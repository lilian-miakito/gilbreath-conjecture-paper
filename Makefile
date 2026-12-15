.PHONY: test proofs evidence papers check

test: proofs evidence
	$(MAKE) -C 1e16-verification test smoke

proofs:
	$(MAKE) -C 1e16-verification proofs
	$(MAKE) -C optimized-verification proofs

evidence:
	$(MAKE) -C 1e16-verification evidence
	$(MAKE) -C optimized-verification examples journal

papers:
	$(MAKE) -C 1e16-verification paper
	$(MAKE) -C optimized-verification paper

check: test papers
