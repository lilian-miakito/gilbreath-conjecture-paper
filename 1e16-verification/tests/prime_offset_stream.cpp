// Build once with GB_REFERENCE against stock primesieve and once with
// the candidate library. Both binaries stream native uint64_t on one host.
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <stdexcept>
#include <vector>
#ifdef GB_REFERENCE
#include <primesieve.h>
#else
#include "offsets.hpp"
#endif

static void writePrimes(const uint64_t* data, size_t count)
{
    if (std::fwrite(data, sizeof(*data), count, stdout) != count)
        throw std::runtime_error("Incomplete write.");
}

#ifndef GB_REFERENCE
static void checkBitmap()
{
    std::vector<uint64_t> bitmap(65536 + 3);
    for (unsigned m = 0; m < 65536; ++m)
        bitmap[m] = uint64_t(m) << (16 * (m % 4));
    bitmap[65536] = UINT64_MAX;
    bitmap.back() = UINT64_MAX;
    std::vector<uint64_t> want;
    const uint64_t base = 9999999999990000;
    for (size_t w = 0; w < bitmap.size(); ++w)
        for (unsigned bit = 0; bit < 64; ++bit)
            if ((bitmap[w] >> bit) & 1) want.push_back(base + 240*w + 30*(bit/8) + gb::wheelOffsets[bit%8]);
    size_t i = 0;
    gb::decodeOffsets(bitmap.data(), bitmap.size(), base, [&](uint64_t b, const uint16_t* off, unsigned count) {
        for (unsigned j = 0; j < count; ++j)
            if (i == want.size() || b + off[j] != want[i++]) throw std::runtime_error("Bitmap mismatch.");
    });
    if (i != want.size()) throw std::runtime_error("Incomplete bitmap.");
}
#endif

int main(int argc, char** argv)
{
    if (argc != 3) return 2;
    uint64_t start = std::strtoull(argv[1], nullptr, 10), width = std::strtoull(argv[2], nullptr, 10);
    uint64_t stop = start + width;
    std::vector<uint64_t> buffer;
    buffer.reserve(8192);
    auto emit = [&](uint64_t p) {
        buffer.push_back(p);
        if (buffer.size() == 8192) { writePrimes(buffer.data(), buffer.size()); buffer.clear(); }
    };
#ifdef GB_REFERENCE
    primesieve_iterator it;
    primesieve_init(&it);
    primesieve_jump_to(&it, start, stop-1);
    for (;;) {
        uint64_t p = primesieve_next_prime(&it);
        if (it.is_error) return 1;
        if (p >= stop) break;
        emit(p);
    }
    primesieve_free_iterator(&it);
#else
    checkBitmap();
    gb::PrimeTable table;
    table.cover(stop-1);
    gb::segments(table, start, stop, [&](const gb::Word* bits, size_t words, uint64_t base) {
        gb::decodeOffsets(bits, words, base, [&](uint64_t b, const uint16_t* offsets, unsigned count) {
            for (unsigned j = 0; j < count; ++j) emit(b + offsets[j]);
        });
    });
#endif
    writePrimes(buffer.data(), buffer.size());
    return std::fflush(stdout) == 0 ? 0 : 1;
}
