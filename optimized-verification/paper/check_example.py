"""Check the diagrams and certificates directly from the absolute-difference recurrence."""
import itertools
import re
from math import isqrt
from pathlib import Path

if not __debug__:
    raise SystemExit("Enable Python assertions.")

primes = [n for n in range(2, 48) if all(n % d for d in range(2, isqrt(n) + 1))]
gaps = [(q-p)//2 for p,q in zip(primes[1:],primes[2:])]
a = primes.index(31) - 2

def column(word):
    row=list(word)
    edge=[]
    while row:
        edge.append(row[-1])
        row=[abs(x-y) for x,y in zip(row,row[1:])]
    return edge

old = column(gaps[:a+1])
assert old == [1,2,1,1,1,1,1,1,0]
assert gaps[a+1:] == [3,2,1,2]
assert (gaps[a] ^ gaps[a-4]) % 2 == old[4] % 2 == 1
rows=[column(gaps[:a+j+1]) for j in range(5)]
literal=','.join(str(v) for col in rows for v in col)
tex=(Path(__file__).parent/'efficient-verification.tex').read_text()
assert literal in tex
print('Figure 6: exact half-gap columns under 31 through 47 checked.')

# Compare the masks printed in Figure 5 with the adjacent columns from rank 1.
primes2=[n for n in range(2,158) if all(n%d for d in range(2,isqrt(n)+1))]
left=primes2.index(97)-2
right=primes2.index(157)-2
row=[(q-p)//2 for p,q in zip(primes2[1:],primes2[2:])]
visits=[]
for order in range(2,11):
    row=[None]+[abs(x-y) if x is not None else None for x,y in zip(row,row[1:])]
    mask=[int(order<=3 or row[j]>1 or row[j-1]>1) for j in range(left,right+1)]
    literal=f'{order}/'+'{'+','.join(map(str,mask))+'}'
    assert literal in tex
    visits.append(sum(mask))
assert (9*(right-left+1),sum(visits[:2]),sum(visits[2:]))==(117,26,25)
full=primes[:]
rect=0
for d in range(1,len(primes)):
    full=[abs(x-y) for x,y in zip(full,full[1:])]
    rect+=len(full)
    if max(full)<=2:break
assert (d,rect)==(3,39)
print('Figure 5: 117 dense locations, 26 shallow visits and 25 deep visits checked.')


# Each printed row of the introductory triangle comes from the preceding one.
row=primes[:7]
for r in range(7):
    assert f'{r}/'+'{'+','.join(map(str,row))+'}' in tex
    if r: assert row[0]==1
    row=[abs(x-y) for x,y in zip(row,row[1:])]
assert old[5]%2 == (gaps[a]^gaps[a-1]^gaps[a-4]^gaps[a-5])%2 == 1
for j in range(2):
    for v in range(2):
        t=4*j+v
        offsets=[4*u+w for u in range(j+1) if u&j==u for w in range(v+1) if w&v==w]
        assert old[t]%2==sum(gaps[a-i] for i in offsets)%2
grid=[a-8,a-4,a]
assert set(grid+[a+4])-set(grid)=={a+4}
ps=[p for p in primes2 if 101<=p<=113]
assert ps==[101,103,107,109,113]
assert max(q-p for p,q in zip(ps,ps[1:]))==4
assert max(107-101,113-107)==6
print('Original triangle, dyadic identities, grid reuse and the prime chain checked.')

# Decode the numerical TikZ rows of each newly illustrated method separately.

def diagram(label):
    end = tex.index(r'\label{fig:' + label + '}')
    start = tex.rindex(r'\begin{tikzpicture}', 0, end)
    return tex[start:end]

def printed_rows(label):
    return [(int(order), int(offset or 0), list(map(int, cells.split(','))))
            for order, offset, cells in re.findall(r'(\d+)/(?:(\d+)/)?\{([\d,]+)\}', diagram(label))]

def difference(values):
    return [abs(b-a) for a,b in zip(values, values[1:])]

# Figure 2 comes from removing the left edge of each original difference row.
raw = difference(primes[:7])
half = gaps[:5]
for expected_order, (order, _, cells) in enumerate(printed_rows('halves'), 1):
    assert order == expected_order
    assert cells == half and [2*x for x in cells] == raw[1:]
    assert raw[0] == 1 and abs(raw[0] - 2*half[0]) == 1
    raw, half = difference(raw), difference(half)
assert len(printed_rows('halves')) == 5
assert column(gaps[:2])[-1] == 0 and column(gaps[:5])[-1] == 1

# Figure 3 includes every difference up to the first stabilizing row.
row = primes[:]
assert len(printed_rows('rows')) == 4
for order, _, cells in printed_rows('rows'):
    assert cells == row
    if order:
        assert (row[0] == 1 and max(row[1:]) <= 2) == (order == 3)
    row = difference(row)

# Figures 4 and 5 are windows into the triangle from 2, including its left history.
base = [(q-p)//2 for p,q in zip(primes2[1:],primes2[2:])]
def exact_window(order, first_prime, width):
    assert order >= 1
    row = base
    for _ in range(order - 1):
        row = difference(row)
    i = primes2.index(first_prime)-2-(order-1)
    return row[i:i+width]

rows = printed_rows('local')
assert [r for r,_,_ in rows] == [5,6,7]
for r, offset, cells in rows:
    start = primes2[primes2.index(101)+offset]
    assert exact_window(r, start, len(cells)) == cells

# Only descendants of exceptions can exceed one. Reconstruct the exact
# dependencies of all possible order-seven exceptions in the displayed window.
local = printed_rows('local')
assert [k for _,k,_ in local] == [0,1,2]
assert [len(v) for _,_,v in local] == [9,8,7]
assert '{101,103,107,109,113,127,131,137,139}' in diagram('local')
row5 = local[0][2]
assert difference(row5) == local[1][2]
assert difference(local[1][2]) == local[2][2]
possible = {j for j in range(2,9) if max(row5[j-2:j+1])>1}
parents = possible | {j-1 for j in possible}
assert possible == {5,6,7} and parents == {4,5,6,7}
assert sum(len(row) for _,_,row in local[1:]) == 15
assert len(possible)+len(parents) == 7
assert r'(\j<\r-2 || \j>7)' in diagram('local')
for r,offset,row in local[1:]:
    for j,value in enumerate(row, offset):
        retained = j in (parents if r==6 else possible)
        assert retained == (r-2 <= j <= 7)
        assert retained or value <= 1
# All 256 binary neighbourhoods around the central 4 have the same safe omissions.
for around in itertools.product((0,1),repeat=8):
    candidate = list(around[:5]) + [4] + list(around[5:])
    full6 = difference(candidate)
    full7 = difference(full6)
    small6 = {j:abs(candidate[j]-candidate[j-1]) for j in parents}
    assert all(abs(small6[j]-small6[j-1])==full7[j-2] for j in possible)
    assert all(v<=1 for j,v in enumerate(full6,1) if j not in parents)
    assert all(v<=1 for j,v in enumerate(full7,2) if j not in possible)
print('Figure 4: 15 versus 7 differences and all 256 binary neighbourhoods checked.')
# Build both triangles independently by rows and address every cell by
# (ending prime rank, order). The first input of each row moves to the right.
ordinary = {}
row = primes2
for order in range(len(primes2)):
    ordinary.update({(n, order): value for n, value in enumerate(row, order + 1)})
    row = difference(row)

halved = {}
row = base
for order in range(1, len(primes2) - 1):
    halved.update({(n, order): value for n, value in enumerate(row, order + 2)})
    row = difference(row)

for (n, r), value in halved.items():
    assert 2 * value == ordinary[n, r]
    if r > 1:
        assert value == abs(halved[n, r-1] - halved[n-1, r-1])
    offsets = [e for e in range(r) if e & (r-1) == e]
    assert value % 2 == sum(halved[n-e, 1] for e in offsets) % 2
    if r & (r-1) == 0:
        assert value % 2 == ((primes2[n-1] - primes2[n-r-1]) // 2) % 2
    if r == n-2:
        previous_edge = ordinary[n-1, n-2]
        assert ordinary[n, n-1] == abs(previous_edge - 2*value)

# Cancellation at steps two and four, including the input bits that
# do not contribute to the final answer in the symbolic panels.
assert r'a\oplus c' in diagram('cancel') and r'a\oplus e' in diagram('cancel')
for step in (2,4):
    for word in itertools.product((0,1), repeat=step+1):
        first = difference(word)
        second = difference(first)
        assert second == [word[j]^word[j+2] for j in range(step-1)]
        assert column(word)[-1] == word[0]^word[-1]
assert halved[20,9] <= 2
assert (halved[16,5] ^ halved[20,5]) % 2 == halved[20,9] == 1
assert halved[20,13] == 1
# Verify the dyadic relation throughout the available triangle.
for (n, order), value in halved.items():
    step = 1
    while n + step <= len(primes2):
        assert halved[n+step, order+step] % 2 == (value ^ halved[n+step, order]) % 2
        step *= 2

def certificate(rank, step, cuts, witnesses):
    """Use one-based orders. Each pair is listed at levels 2 and 1."""
    assert ordinary[rank, rank-1] == 1
    assert max(halved[rank, r] for r in range(1, rank-1)) <= 3
    previous = 1
    for level, cut, witness in zip((2, 1), cuts, witnesses):
        assert all(halved[rank, r] <= level for r in range(cut, rank-1))
        assert max(cut, previous) <= witness <= rank-2
        assert halved[rank, witness] > 0
        previous = witness + step

    # Check every intermediate suffix, independently halving the raw rows.
    prefix = primes2[:rank]
    for tail in itertools.product((1, 2, 3), repeat=step):
        word = prefix[:]
        for j, half_gap in enumerate(tail, 1):
            word.append(word[-1] + 2 * half_gap)
            full = column(word)
            assert full[-1] == 1
            for level, witness in zip((2, 1), witnesses):
                suffix = full[witness+j:-1]
                assert suffix and all(x % 2 == 0 and x <= 2*level for x in suffix)
    print(f'{prefix[-1]} to {primes2[rank+step-1]}: all {3**step} continuations checked.')
    return tuple(t + step for t in witnesses)

assert certificate(11, 4, (1, 3), (1, 5)) == (5, 9)
assert not any(halved[15, r] for r in range(9, 14))
assert certificate(11, 7, (1, 3), (1, 8)) == (8, 15)
assert [halved[n, 1] for n in range(12, 19)] == [3, 2, 1, 2, 3, 3, 1]

# Actual interior paths and guaranteed orders in Figure 6.
for limit, start in ((3, 1), (2, 5)):
    r = start
    path = []
    for j in range(5):
        if not 0 < halved[11+j, r] < limit:
            r += 1
        value = halved[11+j, r]
        assert 0 < value < limit and r <= start+j
        assert all(halved[11+j, u] < limit for u in range(r, 10+j))
        path.append(f'{j}/{r}/{value}' if limit == 3 else f'{j}/{r}')
    assert ','.join(path) in diagram('block')

# The two searches use one dyadic grid and the actual incoming column each time.
def sampled_witnesses(n, cuts):
    previous = 1
    found = []
    for cut in cuts:
        r = next(r for r in range(max(previous, cut), n-1)
                 if (r-1) % 4 < 2 and halved[n, r] % 2)
        found.append(r)
        previous = r + 4
    return tuple(found)

assert max(halved[n, 1] for n in range(3, 25)) == 3
cuts = (2, 2)
for n, expected in ((16, (2, 6)), (20, (9, 13))):
    witnesses = sampled_witnesses(n, cuts)
    assert witnesses == expected
    cuts = certificate(n, 4, cuts, witnesses)
assert cuts == (13, 17)
assert '0/53/16/14/2/2,5/71/20/18/6/10,10/89/24/22/13/17' in diagram('composition')
assert '0/2/2/ochre,0/6/1/ocean,5/9/2/ochre,5/13/1/ocean' in diagram('composition')

# Read Figure 9 by its printed column labels, then rederive every parity.
pic = diagram('four')
ranks = [8,12,16,20]
inputs = [(x,n,primes2[n-1],halved[n,1]) for x,n in enumerate(ranks)]
assert ','.join('/'.join(map(str,item)) for item in inputs) in pic
assert [halved[n,1] for n in ranks] == [1,3,3,2]
assert r'{1/1,2/5,3/9,4/13}' in pic
pale = []
for y in range(1,5):
    r = 1+4*(y-1)
    for x in range(y-1,4):
        bit = halved[ranks[x],r] % 2
        if x == 3 and y >= 3:
            assert bit == 1 and f'at (3,{y}){{1}};' in pic
        else:
            pale.append(f'{x}/{y}/{bit}')
assert ','.join(pale) in pic
assert [n for n in ranks if (20-n)&8 == 20-n] == [12,20]
assert [n for n in ranks if (20-n)&12 == 20-n] == ranks
print('Figures 8 and 9: cancellation on 40 inputs and all ten parity cells checked.')

# Lemma 5, including widths smaller than the stride and non-dyadic widths.
for n,r in halved:
    for step in (1,2,4,8,16,32):
        j,v = divmod(r-1,step)
        for width in range(v+1,step+1):
            if j*step+width > n-2:
                break
            anchors = [n-u*step for u in range(j+1) if u&j == u]
            assert len(anchors) == 2**bin(j).count('1')
            sources = [a-d for a in anchors for d in range(width) if d&v == d]
            assert sources == [n-e for e in range(r) if e&(r-1) == e]
            assert sum(halved[i,1] for i in sources)%2 == halved[n,r]%2
for rank,expected in [(16,[(1,1),(0,1),(0,0),(0,0)]),(20,[(0,1),(1,0),(1,1),(1,1)])]:
    pairs = [tuple(halved[rank,1+4*j+v]%2 for v in (0,1)) for j in range(4)]
    assert pairs == expected, (rank,pairs)

# Figure 10. The heading 3 marks the left prime of the first half-gap.
pic=diagram('ends')
assert ','.join(f'{i}/{p}' for i,p in enumerate(primes2[1:6])) in pic
boundary,inside=[],[]
row=gaps[:4]
for r in range(1,5):
    for x,value in enumerate(row,r):
        if x in (r,4):
            assert value <= 1
            boundary.append(f'{x}/{r}/{value}')
        elif value==2:
            assert (x,r)==(3,1) and 'at (3,1){2};' in pic
        else:
            inside.append(f'{x}/{r}/{value}')
    row=difference(row)
assert ','.join(boundary) in pic and ','.join(inside) in pic
assert gaps[:4]==[1,1,2,1]
for size in range(1,10):
    for middle in itertools.product((1,2),repeat=size):
        word=[1,*middle,1]
        assert max(difference(word))<=1
        assert max(column(word))<=1 and max(column(word[::-1]))<=1
print('Figure 10 and all binary-boundary examples of lengths 3 to 11 checked.')

# Under 7 the ceiling cut has order 1 and the level-one outgoing cut order 2.
assert column(gaps[:2]) == [1, 0] and gaps[2] == 2
assert all(value <= 1 for r, value in enumerate(column(gaps[:3]), 1) if r >= 2)
assert ordinary[5, 4] == 1
for last_prime, expected_order in ((7, 1), (17, 2), (47, 3)):
    rank = primes2.index(last_prime) + 1
    first_binary = next(r for r in range(1, rank-1)
                        if all(halved[n, r] <= 1 for n in range(r+2, rank+1)))
    assert first_binary == expected_order

# The two conversions in the scaling supplement are inverse on grid samples.
for step in (1, 2, 4, 8, 16):
    for width in (w for w in (1, 2, 4, 8, 16) if w <= step):
        def sampled_order(u):
            return 1 + step * (u // width) + u % width
        for t in range(1, 50):
            u = ((t-1) // step) * width + min((t-1) % step, width)
            assert sampled_order(u) >= t and (u == 0 or sampled_order(u-1) < t)
            assert sampled_order(u + width) == sampled_order(u) + step
print('All shared-order coordinates, edge recurrences and parities through 157 checked.')
print('Stabilization orders 1, 2, 3; certificate cuts, and grid indices checked.')
