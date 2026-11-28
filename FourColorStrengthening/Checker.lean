import FourColorStrengthening.GraphEncoding

namespace FourColorStrengthening

/-- The raw certificate lists one bounded color per vertex, in index order.
Every listed edge has endpoints with different colors. -/
def Valid4 {n : Nat} (G : GraphEncoding n) (colors : List Nat) : Prop :=
  colors.length = n ∧
  (∀ k ∈ colors, k < 4) ∧
  (∀ e ∈ G.edges, colors[e.1.val]? ≠ colors[e.2.val]?)

/-- Executable validation of the certificate shape, palette and all edges. -/
def check4 {n : Nat} (G : GraphEncoding n) (colors : List Nat) : Bool :=
  decide (colors.length = n) &&
  colors.all (fun k => decide (k < 4)) &&
  G.edges.all (fun e => decide (colors[e.1.val]? ≠ colors[e.2.val]?))

theorem check4_spec {n : Nat} (G : GraphEncoding n) (colors : List Nat) :
    check4 G colors = true ↔ Valid4 G colors := by
  simp [check4, Valid4, and_assoc]

end FourColorStrengthening
