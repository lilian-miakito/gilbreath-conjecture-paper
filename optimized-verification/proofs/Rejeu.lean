import Parites
namespace Sauts
abbrev Block := Nat × Nat × Nat × Array Nat × Array Nat
private def digits : Nat → Nat → List Bool
  | 0, _ => []
  | n+1, v => if v = 0 then [] else (v % 2 == 1) :: digits n (v/2)

-- Input ranks/tiles and the native seed have been independently authenticated.
def runBlocks (seedM : Nat) (blocks : List Block) : Bool := Id.run do
  if seedM < 2 then return false
  let mut prior : Array Nat := Array.replicate (seedM-1) 65536
  let mut expected := 0
  for (n,s,m,ts,tiles) in blocks do
    let a := n-3
    if !(expected == 0 || n == expected) || s < 1024 || (s &&& (s-1)) != 0 || m < 2 || ts.size+1 != m ||
        m < prior.size+1 then return false
    let old := prior
    let A := fun k =>
      if 0 < k && k ≤ old.size then old[old.size-k]! else 0
    let C := fun k => ts[ts.size-k]!+s
    let b := fun k =>
      let v := a-k
      if v%s < 1024 then (tiles[v/s]!.testBit (v%s)).toNat else 0
    if !ts.all (fun t => t%s < 1024 && t/s < tiles.size && t+s ≤ a &&
                depth (digits 64 t) 1 == t) then return false
    if !checkCuts b a s A C (ts.back!+s) 0 (ts.toList.map (digits 64)) then return false
    prior := ts.map (·+s)
    expected := n+s
  return !blocks.isEmpty
end Sauts
