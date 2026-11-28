import FourColorStrengthening.Checker

namespace FourColorStrengthening

/-- Ordered zero-based palette. -/
def palette : List Nat := [0, 1, 2, 3]

theorem mem_palette {k : Nat} : k ∈ palette ↔ k < 4 := by
  simp [palette]
  omega

/-- Enumerate all raw certificates of the specified length from the palette. -/
def candidates : Nat → List (List Nat)
  | 0 => [[]]
  | n + 1 => palette.flatMap fun k => (candidates n).map (k :: ·)

/-- The baseline search is deterministic and uses a finite explicit list. -/
def solve4 {n : Nat} (G : GraphEncoding n) : Option (List Nat) :=
  (candidates n).find? (check4 G)

theorem mem_candidates {n : Nat} {c : List Nat} :
    c ∈ candidates n ↔ c.length = n ∧ ∀ k ∈ c, k < 4 := by
  induction n generalizing c with
  | zero =>
    cases c <;> simp [candidates]
  | succ n ih =>
    cases c with
    | nil => simp [candidates]
    | cons k tail =>
      simp [candidates, List.mem_flatMap, List.mem_map, mem_palette, ih, and_assoc, and_left_comm]

/-- The enumeration generates exactly four choices for each of the n positions.
This is an enumeration cardinality, with no machine-time model asserted. -/
theorem candidates_length (n : Nat) : (candidates n).length = 4 ^ n := by
  induction n with
  | zero => simp [candidates]
  | succ n ih =>
    simp [candidates, palette, ih, pow_succ]
    omega

end FourColorStrengthening

