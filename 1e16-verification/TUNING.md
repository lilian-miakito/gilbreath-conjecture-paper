# CPU tuning

The benchmark below covers 50 windows of 64 billion integers each, ending at $10^{16}$, with eight workers.

```sh
cp config/m5-pro.hpp config/local.hpp
./cpu.sh test config/local.hpp
time ./cpu.sh verify 9996800000000000 64000000000 8 50
```

1. Worker counts range up to the number of available cores. Window widths are then compared at a fixed worker count, adjusting the number of windows to keep both interval endpoints fixed.
2. At fixed width and worker count, typical values for `bandKiB` are 64, 256 and 1024. A second sweep compares `groupSegments` at 32 and 64. Each profile change requires recompilation and testing.
3. The two fastest configurations run in A–B–B–A order on an idle machine for at least five minutes per configuration. Throughput is total integers processed divided by total wall time.
4. Prime counts must agree over the interval, with zero failures. The reported `overlap` counts the primes reread before worker slices.
