# The candidate was just built in $stage with the production flags.
tree=$stage/primesieve-12.18
"$CXX" -std=c++17 -O2 $CPU_FLAGS -pthread -I"$tree/include" -I"$tree/src" -Isrc \
    tests/prime_offset_stream.cpp "$stage/libprimesieve.a" -o "$stage/prime-stream"
"$CC" -std=gnu11 -O2 $CPU_FLAGS -Isrc tests/classical_replay.c -lm -o "$stage/classical-replay"
"$stage/classical-replay"

"$CXX" -std=c++17 -O2 $CPU_FLAGS -pthread -I"$tree/include" -I"$tree/src" -Isrc \
    tests/exact.cpp "$stage/replay.o" "$stage/libprimesieve.a" -lm -o "$stage/exact"
"$stage/exact"

oracle=$stage/upstream
extract_primesieve "$oracle"
compile_primesieve "$oracle"
"$CXX" -std=c++17 -O2 $CPU_FLAGS -pthread -DGB_REFERENCE -I"$oracle/primesieve-12.18/include" \
    tests/prime_offset_stream.cpp "$oracle/libprimesieve.a" -o "$oracle/prime-stream"
python3 tests/compare-prime-streams.py "$oracle/prime-stream" "$stage/prime-stream"

"$stage/gilbreath-cpu" prefix 1000000 2 > "$stage/prefix.log"
cat "$stage/prefix.log"
grep -Fxq 'prefix [2,1000000) primes=78498 failures=0 initial_failures=0 depth=65536' "$stage/prefix.log"
"$stage/gilbreath-cpu" verify 9999999999999863 5000017 2 2 > "$stage/verify.log"
cat "$stage/verify.log"
grep -Fq 'window [9999999999999863,10000000004999880) primes=136053 failures=0 ' "$stage/verify.log"
grep -Fq 'window [10000000004999880,10000000009999897) primes=135846 failures=0 ' "$stage/verify.log"
grep -Fq 'summary windows=2 integers=10000034 primes=271899 ' "$stage/verify.log"

grep -Eq '^summary windows=2 .* depth=65536 ' "$stage/verify.log"

if "$stage/gilbreath-cpu" verify 1000000000 2048 1 1 512 2> "$stage/usage.log"; then exit 1; else code=$?; fi
test "$code" -eq 1
grep -Fq 'Usage:' "$stage/usage.log"

# Exercise CLI recovery on real primes using a separately compiled, smaller fixed row.
fixture=$stage/fixture
mkdir "$fixture"
cp src/* "$fixture/"
sed 's/GILBREATH_FIRST_DEPTH = 65536/GILBREATH_FIRST_DEPTH = 32/' src/replay.h > "$fixture/replay.h"
"$CC" -std=gnu11 -O3 $CPU_FLAGS -c "$fixture/replay.c" -o "$fixture/replay.o"
"$CXX" -std=c++17 -O3 $CPU_FLAGS -pthread -I"$tree/include" -I"$tree/src" \
    "$fixture/main.cpp" "$fixture/replay.o" "$stage/libprimesieve.a" -lm -o "$fixture/verify"
"$fixture/verify" prefix 1000000 2 > "$stage/prefix-recovery.log"
grep -Fxq 'prefix [2,1000000) primes=78498 failures=0 initial_failures=0 depth=128' "$stage/prefix-recovery.log"
"$fixture/verify" verify 9999746877396000 2048 2 3 > "$stage/recovery.log"
cat "$stage/recovery.log"
"$fixture/verify" verify 9999746877396000 6144 1 1 > "$stage/whole.log"
"$fixture/verify" join 2 < "$stage/recovery.log" > "$stage/rejoined.log"
grep -Eq '^window .* primes=60 .* depth=32 ' "$stage/recovery.log"
grep -Eq '^summary windows=3 .* primes=168 .* depth=64 ' "$stage/recovery.log"
grep -Eq '^summary windows=1 .* primes=168 .* depth=64 ' "$stage/whole.log"
grep -Fxq 'window [9999746877396000,9999746877402144) primes=168 failures=0 depth=64' "$stage/rejoined.log"

python3 tests/join.py "$stage/gilbreath-cpu"
