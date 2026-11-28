import Mathlib.Combinatorics.SimpleGraph.Coloring.Vertex

namespace FourColorStrengthening

/-- A finite simple graph represented by an oriented edge list. Endpoints are
bounded by their type. Repeated edges and listing both orientations are allowed. -/
structure GraphEncoding (n : Nat) where
  edges : List (Fin n × Fin n)
  loopless : ∀ e ∈ edges, e.1 ≠ e.2

/-- The graph forgets the input orientation and repetitions. -/
def GraphEncoding.toSimpleGraph {n : Nat} (G : GraphEncoding n) : SimpleGraph (Fin n) where
  Adj u v := (u, v) ∈ G.edges ∨ (v, u) ∈ G.edges
  symm := ⟨fun _ _ h => h.symm⟩
  loopless := ⟨fun u h => h.elim (fun h => G.loopless (u, u) h rfl)
    (fun h => G.loopless (u, u) h rfl)⟩

/-- An edge in the input is an adjacency in its graph. -/
theorem GraphEncoding.adj_of_mem {n : Nat} (G : GraphEncoding n)
    (e : Fin n × Fin n) (h : e ∈ G.edges) : G.toSimpleGraph.Adj e.1 e.2 := by
  cases e with
  | mk u v => exact Or.inl h

/-- Construct a bounded edge from raw zero-based endpoints. -/
def decodeEdge (n : Nat) (e : Nat × Nat) : Option (Fin n × Fin n) :=
  if hu : e.1 < n then
    if hv : e.2 < n then some (⟨e.1, hu⟩, ⟨e.2, hv⟩)
    else none
  else none

/-- Parse an untrusted edge list, rejecting out-of-range endpoints and loops. -/
def GraphEncoding.decode (n : Nat) (raw : List (Nat × Nat)) : Option (GraphEncoding n) := do
  let edges ← raw.mapM (decodeEdge n)
  if h : ∀ e ∈ edges, e.1 ≠ e.2 then
    some ⟨edges, h⟩
  else
    none

end FourColorStrengthening
