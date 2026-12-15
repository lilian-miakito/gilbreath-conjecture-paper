#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
out=build/campaign
mkdir -p "$out"
. ./tools/library.sh
build_verifier "$out/lib" "${1:-config/c9g-48xlarge.hpp}"
python3 campaign/instrumentation/construire.py "$out"
