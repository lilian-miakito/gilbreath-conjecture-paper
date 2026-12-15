#!/bin/sh
set -eu
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -f "$out/Certificat.olean" "$out/Parites.olean"; rmdir "$out"' EXIT
lean -o "$out/Certificat.olean" Certificat.lean
LEAN_PATH="$out" lean -o "$out/Parites.olean" Parites.lean
LEAN_PATH="$out" lean Miroir.lean
LEAN_PATH="$out" lean Local.lean
LEAN_PATH="$out" lean Rejeu.lean
