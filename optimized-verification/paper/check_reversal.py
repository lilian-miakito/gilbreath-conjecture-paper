"""Reconstruct Figure 11 and both profiles in Example 4."""
from pathlib import Path
from math import isqrt
import re

if not __debug__:
    raise SystemExit("Enable Python assertions.")

p=[q for q in range(3,110) if all(q%j for j in range(2,isqrt(q)+1))]
g=[(y-x)//2 for x,y in zip(p,p[1:])][:22]
def triangle(seq):
    w=list(seq); t=[]
    while w:
        t.append(w)
        w=[abs(x-y) for x,y in zip(w,w[1:])]
    return t
def check(w):
    f,b=triangle(w),triangle(w[::-1])
    for r,row in enumerate(f,1):
        assert row[::-1]==b[r-1] and row[-1]==b[r-1][0]
        if r>1:
            assert all(x==abs(a-z) for x,a,z in zip(row,f[r-2],f[r-2][1:]))
    for j in range(1,len(w)+1):
        col=[f[i][j-1-i] for i in range(j)]
        assert col[0]==w[j-1] and len(col)==j
        assert col[-1]==f[j-1][0]
    return f,b
assert (p[14],p[18],p[22])==(53,71,89)
t,u=check(g)
# The local block starts at 67. Its first half-gap ends at 71.
points = p[17:23]
assert points == [67, 71, 73, 79, 83, 89]
a, b = check(g[-5:])
assert a[0] == [2, 1, 3, 2, 3] and b[0] == a[0][::-1]
assert a[1][-1] == abs(2-3) == abs(3-2) == b[1][0] == 1
assert [r[-1] for r in a] == [r[0] for r in b] == [r[-1] for r in t[:5]] == [3,1,0,1,1]
def jump(x,n,initial,wit,s):
    M=len(initial)+1
    assert max(x[:n+s])<=M
    tri=triangle(x[:n])
    lower=1;new=[]
    for k,i,v in zip(range(M-1,0,-1),initial,wit):
        assert all(r[-1]<=k for r in tri[i-1:])
        assert max(i,lower)<=v and v<=n
        assert tri[v-1][-1]%2==1
        lower=v+s;new.append(lower)
        for j in range(1,s+1):
            tri2=triangle(x[:n+j])
            assert all(r[-1]<=k for r in tri2[v+j-1:])
    print(n,'->',n+s,'incoming',initial,'witnesses',wit,'outgoing',new)
    return new
f=jump(g,14,[2,2],[2,6],4)
assert jump(g,18,f,[9,13],4)==[13,17]
rev=g[::-1]
assert p[22-18]==13 and max(triangle(rev[:18])[4])==1
assert jump(rev,18,[5,5],[5,11],4)==[9,15]
assert all(r[0]<=1 for r in u[4:]) and all(r[-1]<=1 for r in t[4:])
print('Column under 89, orders 5 to 22', [r[-1] for r in t[4:]])
print('Reversed block, successive bottoms', [r[0] for r in u[4:]])
assert (22-17,22-5)==(5,17)
# Verify both panel headers, the local order, every cell and its role.
drawing = Path(__file__).with_name('efficient-verification.tex').read_text()
pic = drawing.split(r'\label{fig:mirror}')[0].rsplit(r'\begin{tikzpicture}', 1)[1]
panels = re.findall(r'\\begin\{scope\}\[xshift=(\d+)mm\](.*?)\\end\{scope\}', pic, re.S)
assert len(panels) == 2 and r'\foreach \r in {1,...,5}' in pic
assert r'\foreach \j in {5,11}' in pic and r'\lvert 2-3\rvert=1' in pic and r'\lvert 3-2\rvert=1' in pic
for side, (shift, panel) in enumerate(panels):
    assert int(shift) == 81 * side
    primes = points[::-1] if side else points
    expected = {(j,0): ('prime',v) for j,v in enumerate(primes)}
    for r, row in enumerate(b if side else a, 1):
        for j, value in enumerate(row,r):
            paired = j == (r if side else 5)
            parent = r == 1 and j in ((1,2) if side else (4,5))
            if parent:
                style = 'both' if paired else 'parent'
            elif paired:
                style = 'focus' if r == 2 else 'rim'
            else:
                style = 'cell'
            expected[j,r] = (style,value)
    nodes = re.findall(r'\\node\[(\w+)\] at \((\d+),(\d+)\)\{(\d+)\};',panel)
    assert len(nodes) == len(expected) == 21
    assert {(int(j),int(r)):(style,int(val)) for style,j,r,val in nodes} == expected
print("Figure 11: 30 cells, 12 prime labels, both parent pairs and all five equalities checked.")

# Compare the two sets of cuts at the same rank on a complete grid.
allg=[(y-x)//2 for x,y in zip(p,p[1:])]
assert p[26]==107 and allg[22:26]==[4,2,1,2]
assert t[0][-1] == 3 and all(row[-1] <= 1 for row in t[1:])
for cuts, expected in (([1,2,2],[1,5,12]),([1,13,17],[1,13,20]),([1,5,5],[1,5,12])):
    hits=[]
    lower=1
    for cut in cuts:
        pos=next(i for i,row in enumerate(t,1)
                 if i>=max(lower,cut) and row[-1]%2==1)
        hits.append(pos)
        lower=pos+4
    assert hits==expected
    out=jump(allg,22,cuts,hits,4)
    assert out[-1]==(24 if cuts[1]==13 else 16)
    assert all(row[0]<=1 for row in triangle(allg[:26])[22:])
    fmt=lambda seq: ",".join(map(str,seq))
    if cuts[1] == 2:
        continue
    assert f"({fmt(cuts)})\\) & \\(({fmt(hits)})\\) & \\({out[-1]}\\)" in drawing
