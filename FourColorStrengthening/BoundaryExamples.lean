import FourColorStrengthening.Precoloring

namespace FourColorStrengthening

namespace BoundaryExamples

/-- Vertex 4 is the center. The four other vertices are pairwise nonadjacent. -/
def star : SimpleGraph (Fin 5) where
  Adj u v := (u = 4 ∧ v ≠ 4) ∨ (v = 4 ∧ u ≠ 4)
  symm := ⟨fun _ _ h => h.symm⟩
  loopless := ⟨fun _ h => h.elim (fun h => h.2 h.1) (fun h => h.2 h.1)⟩

instance : DecidableRel star.Adj := fun u v =>
  inferInstanceAs (Decidable ((u = 4 ∧ v ≠ 4) ∨ (v = 4 ∧ u ≠ 4)))

def leaves : Finset (Fin 5) := {0, 1, 2, 3}

def allFour (u : Fin 5) : Fin 4 := ⟨u.val % 4, Nat.mod_lt _ (by decide)⟩

def onlyThree (u : Fin 5) : Fin 4 := ⟨u.val % 3, by omega⟩

theorem star_precolor_is_proper : ProperOn star leaves allFour := by
  intro u v hu hv h
  have hu' : u ≠ 4 := fun he => (show (4 : Fin 5) ∉ leaves by decide) (he ▸ hu)
  have hv' : v ≠ 4 := fun he => (show (4 : Fin 5) ∉ leaves by decide) (he ▸ hv)
  exact (h.elim (fun h => hu' h.1) (fun h => hv' h.1)).elim

theorem star_all_four_obstruction :
    ¬ ∃ extended : Fin 5 → Fin 4,
      (∀ u ∈ leaves, extended u = allFour u) ∧ ProperOn star (insert 4 leaves) extended := by
  rw [extend_one_iff star star_precolor_is_proper (by decide)]
  decide

theorem star_executable_boundary :
    (extendOne star leaves allFour 4).isNone = true ∧
    ((extendOne star leaves onlyThree 4).map (· 4)) = some 3 := by
  decide

end BoundaryExamples

end FourColorStrengthening
