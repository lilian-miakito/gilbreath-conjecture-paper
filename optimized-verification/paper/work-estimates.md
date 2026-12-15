# Supplement to *Verifying the Proth–Gilbreath conjecture using prime-gap bounds*

Lilian Delaveau and Russell Moore

The first part gives the counting conventions for Sections 3–6. The second derives the conditional bounds of Section 7. The final part describes the accompanying checks and records.

For an integer target $X$, the last rank to check is $N=\pi(X-1)$. A jump of length $s$ from rank $n$ ends at $p_{n+s}$ in a forward sweep and $p_{n-s}$ in a reverse sweep. Counts of triangle differences below take the primes as given. Prime generation and exact rank selection are charged separately when estimating the whole calculation.

## Triangle coordinates and stabilization

In both triangles $n$ is the rank of the ending prime and $r$ is the order. The ordinary triangle starts with $a_{n,0}=p_n$. Its entry $a_{n,r}$ uses the primes $p_{n-r},\ldots,p_n$. In the even interior the two triangles have the same coordinates.

$$
2h_{n,r}=a_{n,r},\qquad n\ge3,\quad 1\le r\le n-2.
$$

At order one, $h_{n,1}=(p_n-p_{n-1})/2$. The factor of two is preserved by each subsequent absolute difference. At order $n-2$ the ordinary entries $B_{n-1}=a_{n-1,n-2}$ and $2h_{n,n-2}=a_{n,n-2}$ are adjacent. Their absolute difference is $B_n=a_{n,n-1}$.

The stabilization order is the first order with an entirely binary half-gap row. We use $D$ for a common upper bound on the stabilization orders of directly computed blocks. A prefix stabilizing at $D$ takes $D$ difference rows from the primes. In Figure 3, $D=3$ and orders 1, 2 and 3 use $14+13+12=39$ differences. When the half-gaps are already binary, $D=1$.

## Full rows and sparse updates

The complete triangle forms $N(N-1)/2$ differences and can reuse one row of $N$ cells. For $n$ primes, computing through order $r$ takes $nr-r(r+1)/2$ differences for $0\le r<n$. The count includes work duplicated at an overlap. If block widths sum to $O(N)$ and each stabilizes by order $D$, the sweeps take $O(ND)$ differences. Odlyzko's local updates also pay for the margins of active groups.

Figure 4 starts with nine entries of order five. The eight differences of order six and the seven of order seven use no inputs outside that window. At order seven only the three descendants of the 4 under 127 need to be evaluated. Their four immediate parents account for the other four differences in the local update. The counts 15 and 7 refer to these two updates, with the initial row supplied.

In the diagonal verifier, a tile of width $b_i$ forms $q_i$ shallow rows in vectors of $v$ lanes, at a total cost of order $\sum_i q_i\lceil b_i/v\rceil$ vector operations. If $F_n$ contains the orders of the deeper nonbinary entries in column $n$, the deep pass visits the orders in $F_{n-1}\cup F_n$. Each exception belongs to at most two adjacent unions. Recovering a missing parity word at aligned order $r$ takes $2^{\mathrm{pop}(r-1)}$ history-word reads, where $\mathrm{pop}$ counts set bits. Figure 5 shows the visits in its displayed range of orders.

## Spacing and composition

Let $m$ be the incoming column length. For the whole prefix ending at $p_n$, $m=n-2$. In a local block it is the number of half-gaps in the block so far. A cut $A_k$ bounds the suffix from order $A_k$ through $m$ by $k$. The incoming column and each new half-gap are bounded by $M$. Theorem 3 uses positive witnesses at orders $t_k\ge A_k$ with $t_{k-1}\ge t_k+s$. It yields a new cut $A'_k=t_k+s$ in the column of length $m+s$. For a fixed set of eligible orders, taking the earliest available witness at every level minimizes every $A'_k$ by the argument at the end of Section 5.3.

Writing $S$ for the set of sampled odd orders gives the search used in the replay. At the top level the threshold is $A_{M-1}$. At a lower level $k$ it is $\max(A_k,A'_{k+1})$. The delay counts positions of the sampling grid skipped from the first sampled order at or above this threshold. Thus a threshold in a gap between groups makes the start of the next group the first eligible sample. The loss of distance to the bottom, $t_k-A_k$, counts **orders**, while the delay counts **sampled positions**. They need not be equal.

## Parity blocks on a fixed grid

Write $\varepsilon_{n,r}=h_{n,r}\bmod 2$. For dyadic $s$, Lemma 4 gives $\varepsilon_{n+s,r+s}=\varepsilon_{n+s,r}\oplus\varepsilon_{n,r}$. Applied to $W$ consecutive orders starting at $1+js$, this computes group $j+1$ at the new anchor from group $j$ at both anchors. The first group comes from the $W$ half-gaps ending there. For example, with $s=4$ and $W=2$, the first four groups under 53 are $(1,1),(0,1),(0,0),(0,0)$. Under 71 they are $(0,1),(1,0),(1,1),(1,1)$. The first bits of the last two groups give the witnesses of Figure 9. The second bits in this example are additional samples.

### Direct reconstruction

At order $r$ under $p_n$, the contributing half-gaps end at ranks $n-e$ for $e\preceq(r-1)$, meaning that every set bit of $e$ is set in $r-1$. Their XOR gives $h_{n,r}\bmod 2$ when each half-gap is read modulo two. At a sampled order $r=1+js+v$, the step $s$ is a power of two and $0\le v<W\le s$. Each offset is uniquely $e=us+d$ with $u\preceq j$ and $d\preceq v$. Thus the contributing bits lie in $2^{\mathrm{pop}(j)}$ anchor blocks.

At a dyadic order $r=s$, every offset from 0 to $s-1$ is a submask of $s-1$. The sum of the half-gaps telescopes, so $h_{n,s}\equiv(p_n-p_{n-s})/2\pmod 2$ for $n-s\ge2$. The check of the examples compares this endpoint formula with direct differences through 157.

### Range and cost of a grid

The smallest prime rank contributing a half-gap to order $r$ under $p_n$ is $n-r+1$. The number of earlier half-gaps is $n-r-2$, the distance from that order to the bottom. The distance is unchanged on passing from a witness at $t_k$ to the outgoing cut at $t_k+s$. In Figure 9 the earliest contributors to orders 9 and 13 under 71 end at $p_{12}=37$ and $p_8=19$, respectively.

For a sweep with $G$ anchors, at most $G$ complete groups of $W$ bits occur in any column. Given the first group at the next anchor, the remaining groups are obtained in order, one XOR of two groups at a time. This costs $O(G^2W)$ bit operations over a whole sweep. The first group itself may be formed by a small triangle in $O(W^2)$ operations per anchor, or by applying one subset transform for each bit of the offset in $O(W\log(2W))$. The latter follows from the submask formula by separating subsets according to whether they contain the current bit. Each disjoint pair updates its upper member by XOR with its lower member. For this transform the most recent half-gap in the sweep comes first.

A packed group occupies $\lceil W/w\rceil$ words of $w$ bits. Keeping the last column and computing its successor in increasing order uses $O(G\lceil W/w\rceil)$ words for these groups. With two arrays the old column can be discarded after each update. This space estimate concerns parity storage. Prime counting, block verification, the profile, and any retained journal have separate costs.

## Boundaries of a block

For a block $x$ of $m$ half-gaps write $H_r(x)$ for the row obtained by $r-1$ successive absolute differences. Thus $H_1(x)=x$. Index a row from 1. Its length is $m-r+1$ and its first entry depends on exactly the first $r$ positions of $x$ in the triangular construction. Reversal commutes with the difference operation. In particular

$$
 H_r(x)_{m-r+1}=H_r(\operatorname{rev}x)_1 .
$$

A block that will start a longer sweep carries the two assertions

$$
 H_r(x)_1\le 1,\qquad H_r(x)_{m-r+1}\le 1
 \qquad(D\le r\le m).
$$

The first covers the column bottoms already reached. The second permits the common input cuts $A_k=D$ for $1\le k<M$. The bound $M$ on the whole incoming column follows separately from the half-gap bound. This distinction matters at orders below $D$.

Suppose a sweep starts with a block of $b$ half-gaps satisfying both assertions. After $m\ge b$ half-gaps, a jump of length $s$ gives the moving bound of (3) at level 1 from order $t_1+j$ in the $j$th new column. Since $t_1\le m$, this covers its bottom at order $m+j$, even when the final cut $t_1+s$ exceeds $m$. Applying this argument in each direction proves Theorem 7. Only the two endpoints of each row are asserted to be binary. To start at the shortest blocks we verify a binary row directly, including any joins. At the outermost scale $B_2,\ldots,B_{D+1}$ are checked at the origin and the first entries from order $D$ onwards suffice by (1).

In a block from $p_\ell$ to $p_{\ell+T}$, the anchor after $j$ half-gaps is $p_{\ell+j}$ in the forward direction and $p_{\ell+T-j}$ in the reverse direction. Both orientations use positive half-gaps. The reverse anchor takes the next $W$ gaps in increasing prime order and reads them in reverse. For each new scale we acquire all the parity groups needed on that grid, including those lying inside a previously certified block. The work bounds charge these acquisitions even when some anchors are shared.

### The column under 89

The two forward jumps in Example 2 first produce $(A_2,A_1)=(6,10)$ under 71, then $(13,17)$ under 89. Figure 11 isolates the five half-gaps from 67 to 89, namely $(2,1,3,2,3)$. The last column reads $(3,1,0,1,1)$ from top to bottom. In the reverse direction these are the successive column bottoms under 83, 79, 73, 71 and 67. At order two the two inputs exchange places, giving $|2-3|=|3-2|=1$.

Example 4 uses the full block of 22 half-gaps. A row check on the last 18 and one reverse jump certify orders 5 through 22 of its last column. The reverse witnesses at 5 and 11 give cuts at 9 and 15 at the other end of the block. The refreshed cuts at 89 come from the successive **bottoms** of the reverse sweep. The comparison at 107 uses the same $M=4$, $W=s=4$ and the same column at 89 for both input profiles. In both cases the level-3 cut is 1 since all entries under 89 are at most 3. The last of the three witnesses moves from 20 to 12, giving cuts at 24 and 16 in a column of length 26. The exact column at 89 starts with 3 and all remaining entries are binary. Its earliest profile $(1,2,2)$ gives the same odd witnesses $(1,5,12)$ as $(1,5,5)$.

## Work estimates for Section 7 and proof of Theorem 8

We charge operations on $\Theta(\log X)$-bit words at fixed processor count. Powers of $\log N$ are suppressed in $\widetilde O$. The analysis fixes the number of scales before $N$ grows. Grid dimensions, cut indices and the range of the gap data can grow with $N$. Put $L=\lceil\log_2(4N)\rceil$.

The following hypotheses are uniform over the chosen family of blocks and grids, with constants allowed to depend on the fixed number of scales.

1. With supplied data we have a valid half-gap bound $2\le M=O(L^2)$ through $p_N$, accessible in polylogarithmic time. A global bound suffices. Constructing or independently validating a table is outside this input model. The construction with prime chains below uses the same growth hypothesis on actual gaps and verifies its own bounds.
2. All directly computed blocks reach binary rows by a common order $D=O(L^2)$, including any joins. These rows are checked. The comparison with earlier methods assumes the corresponding stopping orders for the blocks they process.
3. In every incoming column, the concatenation of the complete sampled groups, in increasing order, has $O(L)$ consecutive zeros at most. This includes both end runs and all orientations used. The condition is imposed on the specified grids. It is an additional hypothesis beyond the bounds on gaps and stabilization.

The construction fixes the search allowance $z=L^2$ before forming a grid. Thus hypothesis 3 on that grid bounds all delays by $z$ for sufficiently large $N$. One may similarly allow $L^3$ rows in direct checks. Neither device requires the implicit constants to be estimated from the trials.

### Space for all witness searches

A sweep covers $T$ half-gaps starting from a subblock of length $b$. We use dyadic $b$, and dyadic $T$ except for the outermost sweep. The choices below have both $T/b$ and $b^2/T$ growing as positive powers of $N$. Enlarge the supplied ceiling if necessary so that $M\ge L^2$. Choose

$$
 s=\text{largest power of two at most } b/(8(M+1)),\qquad
 W=\text{least power of two at least }8Tz/b .
$$

Then $s$ divides $b$ and eventually $W\le s$ since $W/s=O(TL^4/b^2)$. Put $J=\lceil(T-b)/s\rceil$ and let $m_j=b+(j-1)s$ be the length entering jump $j$. For zero-based bit indices $u$, extend the sampling grid formally by

$$
 f(u)=1+s\lfloor u/W\rfloor+(u\bmod W),\qquad
 I(t)=\min\{u:f(u)\ge t\}.
$$

In particular $I(t)=W\lfloor(t-1)/s\rfloor+\min((t-1)\bmod s,W)$. We have $f(u+W)=f(u)+s$, $f(u)\le1+su/W$ and $(s/W)I(D)\le D-1+s$.

Initially $U_{0,k}=I(D)$ for $1\le k<M$. At jump $j$, let $U_{j,M}=0$. For decreasing $k$ put $v=\max(U_{j-1,k},U_{j,k+1})$. A witness at index $v+\delta$ gives the outgoing cut index $U_{j,k}=v+\delta+W$. To show that the search fits, we first allow the full delay $z$ in every search, using the extended grid. The dependencies go back one jump or up one level. Induction on these two indices gives

$$
 v+z+W\le I(D)+(j+M-k-1)(W+z).
$$

Indeed both predecessors have one fewer possible increment, with the initial column and the top level providing the base cases. There are at most $j+M-2$ increments at level 1. Hence

$$
\begin{aligned}
 f(v+z+W)&\le (j-1)s+D+Ms+(J+M)sz/W\\
 &\le (j-1)s+D+b/8+b/4 < m_j .
\end{aligned}
$$

Here $J+M\le2T/s$ and $D=o(b)$. Thus $f(v+z)\le m_j-s$. Even the complete group containing the last candidate fits since $W\le s$. The zero-run hypothesis now supplies a witness among those $z+1$ positions. Induction justifies the searches on the actual finite grid. This argument even satisfies the optional restriction $A'_1\le m_j$.

For a final jump of length $0<u<s$, replacing $t_k+s$ by $t_k+u$ only weakens the lower bound on $t_{k-1}$. The incoming witnesses therefore suffice. The gap bound is needed only to the actual endpoint. No parity group beyond the target is required.

### Cost of one sweep

Write $P$ for an upper bound on the absolute prime ranks in the block and $R=T/b$. The number of anchors, including the initial grid inside the first $b$ positions, is $G=O(1+T/s)=\widetilde O(R)$. Also $W=\widetilde O(R)$.

- To select $p_i$ for $i\le P$, doubling from 2 and then bisecting uses $O(\log(2P))$ prime counts of arguments $O(P\log(2P))$. The Deléglise–Rivat bound cited in the paper gives $\widetilde O(P^{2/3})$ operations per rank. Starting the search locally in this way preserves the smaller bound for inner blocks. The initial evaluation of $N=\pi(X-1)$ costs $\widetilde O(N^{2/3})$.
- Under the gap hypothesis, acquiring $W$ consecutive half-gaps at an anchor takes $\widetilde O(W)$ operations by deterministic primality testing polynomial in the bit length. Counting a separate search at every rank gives $\widetilde O(RP^{2/3})$ for selection and $\widetilde O(R^2)$ for the short runs.
- Forming every sampled group costs $O(GW^2+G^2W)=\widetilde O(R^3)$, even with the elementary transform. The thresholds are nondecreasing during a search through the levels, so one ordered pass suffices per column. The corresponding $O(GM)$ profile work is also covered.

The resulting bound per sweep, excluding its two starting boundaries, is $\widetilde O(RP^{2/3}+R^3)$. A directly computed block of length $F$ costs $\widetilde O(F+P^{2/3})$ including endpoint selection, acquisition of the half-gaps and verification through the stopping order.

### The family with supplied gap bounds

For fixed $d\ge1$ put $q=1/(5d+1)$ and $\beta=2/3+q$. A sweep on $T=N-2$ starts with a block of length within a factor two of $N^{1-q}$. At each of the $d-1$ further scales, an end subblock has length within a factor two of $T/N^{5q/3}$ for its own parent length $T$. Rounding down to powers of two preserves the exponents because $d$ is fixed. The shortest length is of order $N^{1-q-(d-1)5q/3}=N^\beta$. In particular $b^2/T$ grows polynomially at every scale since $b$ grows at least as $N^\beta$ and $T\le N$.

Only the forward sweep is needed at the outermost scale. Every other sweep, even a reversed one at the far end of an inner block, lies in the first $O(N^{1-q})$ absolute ranks. The resulting exponents are

| Work | Outer sweep | Each inner sweep |
|---|---:|---:|
| Rank selection | $2/3+q$ | $2(1-q)/3+5q/3$ |
| Full parity grid | $3q$ | $5q$ |

Both rank exponents equal $\beta$. The parity terms are smaller because $q\le1/6$ and inner sweeps occur only for $d\ge2$, when $q\le1/11$. The $2^{d-1}$ directly checked blocks and $2^d-1$ sweeps therefore cost

$$
 \widetilde O_d\!\left(N^{2/3+1/(5d+1)}\right).
$$

For every $\varepsilon>0$ we can first fix $d$ such that $1/(5d+1)<\varepsilon$ and then absorb the logarithmic factors in the remaining difference. This gives $O_\varepsilon(N^{2/3+\varepsilon})$ under the hypotheses for that family. The constant and the grids depend on $d$. A run with a fixed set of bounded machine parameters tests a finite instance.

### Verified prime chains

Here we give the one-scale bound of Section 7.4. Put $T=N-2$ and choose a dyadic $b\asymp N^{5/6}$. The algorithm may use $H=L^3$ as a trial bound on half-gaps in sizing the grid. Under hypothesis 1 this exceeds every actual half-gap for sufficiently large $N$. The direct computation of the first $b$ half-gaps checks their bound. With $H$ in place of $M$ in the choice of $s$ above, and the same rule for $W$, we have $s=\Theta(b/L^3)$ and $W\le s$ eventually. The zero-run hypothesis applies to this grid.

For jump $i$ starting at local length $m_i=b+(i-1)s$ the working ceiling is

$$
 M_i=1+\left\lfloor\frac{m_i-1}{2s}\right\rfloor .
$$

This ceiling is nondecreasing and exceeds $2H$ for large $N$. The verifier selects the exact endpoint and places mesh points $M_i$ integers apart inside the interval. From each point it tests integers to the right, stopping at a prime or at the endpoint. Under the gap hypothesis each search travels at most $2H$ integers. The sorted distinct primes found, together with the endpoints, give links of length at most $M_i+2H\le 2M_i$. Every consecutive prime gap in the interval lies in one of these links. The actual tests of primality and spacing certify the ceiling. If any test or certificate fails, the verifier must refine the interval or compute the missing part directly.

At the first jump we use $D$ at levels below $H$ and order 1 at levels at or above $H$. When the ceiling increases, the entire incoming column satisfies its preceding ceiling, so the additional levels also start at order 1. The proof of the search budget has two types of dependencies.

- A path from one of the initial levels below $H$ has at most $j+H-2$ increments through jump $j$. Its bound is the previous one with $H$ in place of $M$.
- A path from a new top level at jump $i$ has at most $j-i+M_i-1$ increments through jump $j$. It starts at sample index zero. Even with the full search allowance, the outgoing order is bounded by

$$
 1+(j-i)s+(M_i-1)s+(J+M_i)sz/W .
$$

Here $(M_i-1)s\le(m_i-1)/2$ and $J+M_i\le 2T/s$ for sufficiently large $N$. The last term is at most $b/4$. Thus the displayed order is at most $m_j$ and the whole candidate group fits as before. The same calculation covers an initial cut at order 1 by using $i=1$.

For jump starts with $x\le m_i<2x$ and $x\ge b$, the covered intervals have disjoint interiors and total integer length $O(x\log N)$ by the prime number theorem. The mesh spacing is $\Theta(x/s)$, so there are $O(s\log N)$ internal mesh points in that group. Summation over the dyadic groups and endpoints gives $O(J+s\log^2 N)$ points. Each search costs polylogarithmically many word operations under the gap hypothesis. The profile processing costs $O(J\max_i M_i)=\widetilde O((T/b)^2)$ in addition to the grid updates.

The directly computed block, rank selection, parity grids and prime chains thus cost, respectively,

$$
 \widetilde O(N^{5/6}),\quad
 \widetilde O(N^{1/6+2/3}),\quad
 \widetilde O(N^{1/2}),\quad
 \widetilde O(N^{5/6}).
$$

The chain estimate at an outer step of order $N^{1-q}$ up to logarithms is $\widetilde O(N^{1-q})$. For $d>1$, $1-q>2/3+q$. This explains the different bounds of Section 7.4. It is an upper estimate for this construction, with no assertion of optimality.

### Earlier methods and worst-case work

For the row methods, $O(ND)$ visits suffice when the sum of widths including overlaps is $O(N)$. The diagonal estimate charges at most $2^{\mathrm{pop}(r-1)}\le r\le D$ reads for each parity recovery through order $D$. At $D=O(\log^2 N)$ these bounds give $O(N\log^2 N)$ and $O(N\log^4 N)$, respectively. A segmented sieve adds $O(X\log\log X)$ work with $X=O(N\log N)$, covered by both bounds. Counting all visits is deliberately conservative for local or packed updates.

Independently of the growth assumptions, an operation budget of $O(N^2)$ followed if needed by exact prime generation and the complete triangle gives a quadratic worst-case bound. Failure to find a witness is inconclusive. The direct calculation resolves the unverified range. An acceptance using a supplied table is conditional on the validity of that input. The inequalities in the certificate and the direct checks of low orders require no statistical assumptions.

## Checks accompanying the paper

### Formal statements

Orders in the paper start at 1 for half-gaps. The Lean files index the first raw half-gap by zero, and use depth $r-1$ for order $r$. In the whole sequence `cell b (r-1) (n-3)` represents $h_{n,r}$, with the half-gap ending at 5 first. For primes indexed from zero, `row p r (n-r-1)` represents $a_{n,r}$. For a local block of length $m$ the final index is $m-1$. Values outside the triangular domain are padded with zero.

- In `../proofs/Certificat.lean`, `columnBound` uses only the incoming column and the additional half-gaps. The equivalence of Lemma 1 is `binary_iff` with $m=N-2$ and with the ordinary row number $i+1$ ranging from 1 to $N-1$. `propagate` proves the moving bound. `compose` and `plan_sound` give the outgoing profile and binary bottoms of Theorem 3. In the zero-based plan, the witness at paper order $t_k$ has depth $t_k-1$. The next threshold is $t_k-1+s$. A schedule additionally uses the incoming cuts, as in Section 4.3. `certified_jump` adds the implication for the ordinary edge, and `lift_profile` allows the ceiling to increase.
- In `../proofs/Parites.lean`, `anchor_xor` proves the dyadic rule in column coordinates. `bit_witness` gives the submask reconstruction and `checked_jump` uses it for the positive witnesses.
- In `../proofs/Miroir.lean`, `rev_row` and `rev_apex` prove the reversal identities. `sweep_sound` proves the boundary assertion along a sweep. `mirror_refresh` converts the reversed first entries into cuts at the common order. `two_boundaries` gives both endpoints row by row, and `restart_pair` supplies the starting conditions for the next sweep. `shorten` handles the final shortened jump. `after_refresh` gives the ordinary edge conclusion after a restart.

These are mathematical implications for valid input data and schedules. The work estimates, the primality of the recorded anchors, the leaf computations and the execution of the verifier fall outside the formal proofs.

### Small examples

`check_example.py` computes the triangle through 157, verifies the examples of Sections 1–5 and checks the boundary example in Figure 10. It checks all 81 four-step and 2,187 seven-step continuations from 31, as well as both four-step examples from 53 and 71 with their respective input columns. `check_reversal.py` checks every cell of Figure 11 and the cuts and witnesses of Example 4, including the comparison to the exact column under 89. Figure 12 is schematic. The prime chain in Section 7.1 has two links of length 6.

### A comparison on a recorded column

The journal `../results/journal.log.gz` records a calculation below $10^{14}$ with four directly checked blocks and seven sweeps. The step sizes, from the innermost to the outermost, are $2^{23},2^{26},2^{30}$. The group width is 1,024 bits. The stored depths are zero-based, so $D=65{,}537$ corresponds to depth 65,536. All cuts below are in paper orders.

At the start of the outer sweep there are $m=373{,}662{,}154{,}752$ half-gaps and $M=337$. With the cuts inherited from the forward sweep alone,

$$
 A_{269}=350{,}375{,}379{,}038,\qquad A_1=368{,}561{,}881{,}696.
$$

By (2) and $t_k\ge A_k$, $A_k+(k-1)s\le t_1\le m$. At level 269 this gives $s\le86{,}890{,}954<2^{27}$. The additional restriction $A'_1\le m$ used in the journal gives $s\le86{,}567{,}939$. The reverse sweep supplies $A_k=65{,}537$ at all lower levels. Level 336 then gives $s\le1{,}115{,}409{,}221<2^{31}$ even under the more permissive condition of Theorem 3.

For each step the two searches use the same incoming column, ceiling and parity samples. The entries are the outgoing binary cuts. A dash indicates a step excluded already by the inherited cuts.

| Step | Forward sweep alone | Both boundaries |
|---|---:|---:|
| $2^{26}$ | 368,628,990,561 | 22,615,687,509 |
| $2^{27}$ | — | 45,231,374,650 |
| $2^{28}$ | — | 90,462,748,991 |
| $2^{29}$ | — | 180,925,497,696 |
| $2^{30}$ | — | 361,850,995,037 |

The successful searches and the upper bounds identify the largest dyadic steps for these two profiles as $2^{26}$ and $2^{30}$. The factor 16 compares the lengths of two admissible steps at this column. Total work also includes the reverse sweeps, rank selection and the preparation of their grids.

`check_journal.py` checks that each new sweep starts from two available boundaries. It reconstructs the sampled groups from the recorded parity words, finds 7,548,692 witnesses and matches all 23,105 recorded binary cuts, including 10,234 in reverse. The journal stores the final binary cut for each jump. The intermediate witnesses are recomputed. The program takes the recorded ranks, gap bounds, parity words and direct block results as inputs. Its checks concern the joins and propagation of cuts.

### Runs and search delays on the recorded grids

The replay concatenates the complete groups of 1,024 bits within each incoming column in order, resetting the run count at each new column. Across 23,105 transfers it inspects 52,235,171,840 bits. The largest numbers of consecutive zeros are

| Step | Forward | Reverse |
|---|---:|---:|
| $2^{23}$ | 30 | 32 |
| $2^{26}$ | 34 | 34 |
| $2^{30}$ | 30 | no reverse sweep |

A run of at least 24 bits contains two consecutive whole zero bytes even at the least favourable alignment. The replay finds such bytes and extends each maximal string into both neighbouring bytes where present. The search includes runs at the ends of the column and across group boundaries. Every maximum reported here exceeds 24. The replay also checks each new record by expanding the whole column as a binary string with its original width.

The largest search delay was 28 samples. In 7,289,495 of the 7,548,692 searches (96.57 percent), at most four samples were skipped. These are counts on the grids in the journal. In particular the 1,024-bit width used in this finite calculation is independent of the growing widths used to prove Theorem 8.
