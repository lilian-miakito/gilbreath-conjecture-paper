# Prime-gap bounds

Each row of [gap-bounds.csv](gap-bounds.csv) gives an exclusive upper limit $B$ and a bound $M$ for the half-gap $(q-p)/2$ between consecutive odd primes with $p<B$. At a record endpoint $p=B$, the next row applies.

For the first 18 rows, let $P(g)$ be the first left endpoint of a gap of length $g$. The values are obtained from [Tomás Oliveira e Silva’s tables](https://sweet.ua.pt/tos/gaps.html) by taking

$$
M(B)=\tfrac12\max\{g : P(g)<B\}.
$$

The original [first-occurrence file](https://sweet.ua.pt/tos/gaps/t0.txt.gz) has SHA-256 digest `7227a85c31cbfc16e4bbd5588d4b3bb1a9c11e360d558745cc55e73b9f5d11b7`. The last ten rows use the [record-gap list](https://pzktupel.de/RecordGaps/GAP01.php) and its [reported coverage](https://primegap-list-project.github.io/fully-analyzed/). These bounds rely on the underlying prime-gap computations.
