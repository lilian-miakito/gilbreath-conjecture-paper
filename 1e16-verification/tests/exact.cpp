#undef NDEBUG
#include "join.hpp"
#include <cassert>
#include <iostream>
#include <random>

using namespace gb;
using Points = std::vector<uint64_t>;

static bool lastCell(const Points& points, uint64_t depth)
{
    const size_t begin = points.size() > depth + 2 ? points.size() - depth - 2 : 0;
    Points tile(points.begin() + begin, points.end());
    return exactTile(tile, tile.size() - 1, depth);
}

static void deepWitness()
{
    Points points;
    for (unsigned i=0; i<131072 + 512; ++i) points.push_back(3 + 2 * i);
    points.push_back(points.back() + 4);
    points.push_back(points.back() + 2 * 65539);
    const uint16_t offset = 0;
    hybrid_begin(points.back());
    for (auto p:points) hybrid_feed_offsets(p, &offset, 1);
    const auto witness = hybrid_end();
    assert(witness.status == HYBRID_OK && witness.primes == 1 && witness.failures == 1);
    assert(witness.first == points.back() && witness.last == witness.first);
    assert(!lastCell(points, 65536) && lastCell(points, 65537));
    assert(resolveDepth(65536, points.back() + 1, [&](uint64_t d){return lastCell(points, d);}) == 131072);

    points.resize(65538);
    points.push_back(points.back() + 2 * (uint64_t(UINT32_MAX) + 2));
    hybrid_begin(points.back());
    for (auto p:points) hybrid_feed_offsets(p, &offset, 1);
    assert(hybrid_end().status == HYBRID_NEED_EXACT);
    try {
        resolveDepth(65536, points.back() + 1, [&](uint64_t d){return lastCell(points, d);});
        assert(false);
    } catch (const Counterexample& e) {
        assert(e.prime==points.back() && e.row==points.size() && e.value==2 * (uint64_t(UINT32_MAX) + 1) - 1);
    }
}

static void compareTriangles()
{
    std::mt19937 rng(20261129);
    for (unsigned trial=0; trial<1000; ++trial) {
        Points points{3}, row{2, 3};
        for (unsigned i=0;i<48;++i) {
            points.push_back(points.back() + 2 * (1 + rng()%7));
            row.push_back(points.back());
        }
        uint64_t bad=0, value=0;
        for (size_t r=1;row.size()>1;++r) {
            for (size_t i=0;i + 1<row.size();++i) row[i]=absoluteDifference(row[i], row[i + 1]);
            row.pop_back();
            if (row.front()!=1) { bad=r; value=row.front(); break; }
        }
        try { assert(exactTile(points, 0, points.size())); assert(!bad); }
        catch(const Counterexample& e) {
            assert(e.row==bad && e.value==value && e.prime==points[bad - 1]);
        }

        constexpr unsigned d=8, extra=4, start=22, stop=48;
        Points gaps(points.size());
        for (size_t i=1;i<points.size();++i) gaps[i]=(points[i] - points[i - 1]) / 2;
        auto step=[&](unsigned depth) {
            for (size_t i=gaps.size() - 1;i>depth;--i) gaps[i]=absoluteDifference(gaps[i], gaps[i - 1]);
        };
        for(unsigned r=1;r<=d;++r) step(r);
        unsigned first=stop, last=0;
        for(unsigned i=start;i<stop;++i) if (gaps[i]>1) {first=std::min(first, i);last=i;}
        for(unsigned r=d + 1;r<=d + extra;++r) step(r);
        auto binary=[&](uint64_t a, uint64_t b) {
            return std::all_of(gaps.begin() + a, gaps.begin() + b, [](uint64_t v){return v<=1;});
        };
        auto advance=[](uint64_t a, uint64_t n, uint64_t end){return std::min(end, a + n);};
        if(first<stop) assert(checkDescendants(start, stop, first, last, extra, advance, binary)==binary(start, stop));
        Points tile(points.begin() + start - d - extra - 1, points.begin() + stop);
        assert(exactTile(tile, d + extra + 1, d + extra)==binary(start, stop));
    }
}

static void independentIntervals()
{
    // Each one-prime interval is binary at its reported depth. The right cell
    // is 2 at depth 8 because its ancestors cross the join.
    constexpr uint64_t a=1000000207, b=1000000223, c=1000000241;
    uint64_t count;
    assert(exactRange(a, b, 8, count) && count==1);
    assert(exactRange(b, c, 4, count) && count==1);
    assert(!exactRange(b, c, 8, count));
    const std::string left = "window [1000000207,1000000223) primes=1 failures=0 depth=8\n";
    const std::string right = "window [1000000223,1000000241) primes=1 failures=0 depth=4\n";
    for (const auto& text : {left + right, right + left}) {
        std::istringstream in(text);
        auto w = join(in, 1);
        assert(w.start==a && w.stop==c && w.primes==2 && w.depth==16);
        assert(exactRange(a, c, w.depth, count) && count==2);
    }
    for (const auto& text : {left + left, left + "window [1000000241,1000000242) primes=1 failures=0 depth=4\n"}) {
        std::istringstream in(text);
        bool rejected=false;
        try { join(in, 1); } catch(const std::runtime_error&) { rejected=true; }
        assert(rejected);
    }
}

int main()
{
    deepWitness();
    compareTriangles();
    independentIntervals();
    uint64_t count;
    constexpr uint64_t p=9999746877397171ULL;
    assert(!exactRange(p, p + 1, 512, count) && exactRange(p, p + 1, 1024, count) && count==1);
    constexpr uint64_t start=9999746877396000ULL;
    assert(!exactRange(start, start + 6144, 32, count));
    assert(exactRange(start, start + 6144, 64, count) && count==168);
    assert(exactRange(2, 1000000, 131072, count) && count==78498);
    assert(exactRange(100, 101, 65536, count) && count==0);
    bool rejected=false;
    try { exactTile({11, 13, 17}, 1, 8); } catch(const std::runtime_error&) { rejected=true; }
    assert(rejected);
    std::cout << "exact replay: 1000 dense triangles, deep witness, exhausted left edge, wide gap, real prime and short history passed\n";
}
