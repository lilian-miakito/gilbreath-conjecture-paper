/* Include the implementation to observe the exact-replay and sparse branches. */
#include "replay.c"

static void set_test_depth(int target)
{
    depth = target;
    seed_depth = target < SEED_DEPTH ? (unsigned)target : SEED_DEPTH;
}

static unsigned trials, with_failures, with_replay, with_front;

static uint8_t *composite;
static u64 cursor, lower, upper;

static void skip_composites(void)
{
    while (cursor < upper && composite[cursor - lower]) ++cursor;
}

static void compare_wheel_prime(u64 prime)
{
    if (prime != cursor || prime >= upper) abort();
    ++cursor;
    skip_composites();
}

static void check_prefix_wheel(u64 lo, u64 hi)
{
    composite = calloc(hi - lo, 1);
    if (!composite) abort();
    for (u64 n = lo; n < 2 && n < hi; ++n) composite[n - lo] = 1;
    for (u64 p = 2; p * p < hi; ++p) {
        u64 first = (lo + p - 1) / p * p;
        if (first < p * p) first = p * p;
        for (u64 n = first; n < hi; n += p) composite[n - lo] = 1;
    }
    lower = cursor = lo;
    upper = hi;
    skip_composites();
    sieve_range(lo, hi, compare_wheel_prime);
    if (cursor != hi) abort();
    free(composite);
}

static void check_case(unsigned target, unsigned pattern, size_t stride, int short_history,
                       int offsets, size_t measured)
{
    size_t history = short_history ? target : target + 49;
    size_t count = history + measured;
    uint64_t *points = calloc(count, sizeof(*points));
    uint32_t *row = calloc(target + 1, sizeof(*row));
    if (!points || !row) abort();
    uint32_t random_state = 715;
    uint64_t failures = 0, first = 0, last = 0;
    points[0] = 10001;
    for (size_t i = 1; i < count; ++i) {
        random_state = 1664525u * random_state + 1013904223u;
        unsigned gap = (random_state >> 23) % 38 + 1;
        if (pattern == 1 && i % 331 == 10) gap = 300 + (random_state & 31);
        if (pattern == 2 && i == history + 419) gap = 70001;
        if (pattern == 3 && i % 17) gap = 1;
        if (pattern == 4) gap = i % 653 == 300 ? 350 : 2 + (i % 2);
        points[i] = points[i-1] + 2 * gap;
        /* Ordinary column recurrence; no parity, early exit or sparse front. */
        for (unsigned r = 0; r <= target && r < i; ++r) {
            unsigned old = row[r];
            row[r] = gap;
            gap = gap >= old ? gap - old : old - gap;
        }
        if (!short_history && i >= history && row[target] > 1) {
            ++failures;
            if (!first) first = points[i];
            last = points[i];
        }
    }
    set_test_depth(target);
    hybrid_begin(points[history]);
    int saw_replay = 0, saw_front = 0;
    for (size_t i = 0; i < count;) {
        size_t n = stride ? stride : 1 + points[i] % 387;
        if (n > count - i) n = count - i;
        if (offsets) {
            uint16_t packed[1023];
            uint64_t base = points[i] - 1;
            size_t j = 0;
            for (; j < n && points[i+j] - base <= UINT16_MAX; ++j)
                packed[j] = (uint16_t)(points[i+j] - base);
            n = j;
            hybrid_feed_offsets(base, packed, n);
        } else {
            hybrid_feed(points + i, n);
        }
        i += n;
        saw_replay |= replay;
        saw_front |= length != 0;
    }
    HybridVerdict result = hybrid_end();
    if (result.failures != failures || result.first != first || result.last != last || result.warm != history ||
        result.status != short_history ||
        result.primes != (short_history ? 0 : count - history)) {
        fprintf(stderr, "Mismatch at depth=%u pattern=%u stride=%zu offsets=%d\n",
                target, pattern, stride, offsets);
        exit(1);
    }
    ++trials;
    with_failures += failures > 0;
    with_replay += saw_replay;
    with_front += saw_front;
    free(points);
    free(row);
}

/* With a constant unit half-gap the exact warm column is [1,0,...,0].
   The first large gap then produces 999999 even at depth 65536. */
static void production_fallback(int offsets)
{
    enum { D = 65536, warm = D + 257, tail = 517 };
    uint64_t *points = calloc(warm + tail, sizeof(*points));
    uint32_t *col = calloc(D + 1, sizeof(*col));
    if (!points || !col) abort();
    for (unsigned i = 0; i < warm; ++i) points[i] = 3 + 2u*i;
    col[0] = 1;
    uint64_t failures = 0, last = 0;
    for (unsigned i = warm; i < warm + tail; ++i) {
        uint32_t gap = i == warm ? 1000000 : 1 + i % 17;
        points[i] = points[i-1] + 2*gap;
        for (unsigned r = 0; r <= D; ++r) {
            uint32_t left = col[r];
            col[r] = gap;
            gap = gap > left ? gap-left : left-gap;
        }
        if (i == warm && col[D] != 999999) abort();
        if (col[D] > 1) { ++failures; last = points[i]; }
    }
    set_test_depth(D);
    hybrid_begin(points[warm]);
    hybrid_feed(points, warm);
    if (offsets) {
        uint16_t off[tail];
        for (unsigned j = 0; j < tail; ++j) off[j] = (uint16_t)(points[warm+j] - points[warm]);
        hybrid_feed_offsets(points[warm], off, tail);
    } else hybrid_feed(points + warm, tail);
    int exact = replay;
    HybridVerdict v = hybrid_end();
    if (!exact || v.status || v.warm != warm || v.primes != tail ||
        v.first != points[warm] || v.last != last || v.failures != failures) abort();
    ++trials;
    ++with_replay;
    ++with_failures;
    free(col);
    free(points);
}

int main(void)
{
    make_base_primes(floor_sqrt(GILBREATH_PREFIX_LIMIT - 1));
    check_prefix_wheel(0, 257);
    check_prefix_wheel(61 * 61, 61 * 61 + 1);
    check_prefix_wheel(237, 237 + 60 * WHEEL_BLOCKS + 47);
    check_prefix_wheel(GILBREATH_PREFIX_LIMIT - 100003, GILBREATH_PREFIX_LIMIT);
    free(base_primes);
    unsigned depths[] = {7,32,64,255,256,257,511,2048,2049,4096};
    size_t chunks[] = {1,0,256,1023};
    for (size_t d = 0; d < sizeof(depths)/sizeof(*depths); ++d)
        for (unsigned pattern = 0; pattern < 5; ++pattern)
            for (unsigned j = 0; j < 4; ++j)
                for (int offsets = 0; offsets <= 1; ++offsets)
                    check_case(depths[d], pattern, chunks[j], 0, offsets, 4500);
    for (int offsets = 0; offsets <= 1; ++offsets) {
        check_case(257, 2, 257, 1, offsets, 4500);
        check_case(32, 1, 0, 0, offsets, RB + 1023);
        production_fallback(offsets);
    }
    printf("classical_cases=%u with_failures=%u exact_replay=%u nonempty_frontier=%u\n",
           trials, with_failures, with_replay, with_front);
    return !(with_failures && with_replay && with_front);
}
