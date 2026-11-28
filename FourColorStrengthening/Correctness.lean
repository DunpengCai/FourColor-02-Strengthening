import FourColorStrengthening.Solver

namespace FourColorStrengthening

theorem solve4_sound {n : Nat} {G : GraphEncoding n} {colors : List Nat}
    (h : solve4 G = some colors) : check4 G colors = true :=
  List.find?_some h

theorem solve4_complete {n : Nat} (G : GraphEncoding n)
    (h : ∃ colors, Valid4 G colors) : ∃ colors, solve4 G = some colors := by
  obtain ⟨colors, valid⟩ := h
  have hm : colors ∈ candidates n := mem_candidates.mpr ⟨valid.1, valid.2.1⟩
  cases result : solve4 G with
  | none =>
    have hn : (candidates n).find? (check4 G) = none := result
    exact (List.find?_eq_none.mp hn colors hm ((check4_spec G colors).mpr valid)).elim
  | some answer => exact ⟨answer, rfl⟩

theorem solve4_none_iff {n : Nat} (G : GraphEncoding n) :
    solve4 G = none ↔ ¬ ∃ colors, Valid4 G colors := by
  constructor
  · intro hn he
    obtain ⟨c, hc⟩ := solve4_complete G he
    rw [hn] at hc
    cases hc
  · intro he
    cases h : solve4 G with
    | none => rfl
    | some c => exact (he ⟨c, (check4_spec G c).mp (solve4_sound h)⟩).elim

/-- Encode a palette-valued function as a list in vertex order. -/
def encodeColors {n : Nat} (color : Fin n → Fin 4) : List Nat :=
  List.ofFn fun i => (color i).val

theorem encodeColors_valid {n : Nat} {G : GraphEncoding n} {color : Fin n → Fin 4}
    (h : ∀ ⦃u v⦄, G.toSimpleGraph.Adj u v → color u ≠ color v) :
    Valid4 G (encodeColors color) := by
  refine ⟨by simp [encodeColors], ?_, ?_⟩
  · intro k hk
    obtain ⟨i, hi⟩ := List.mem_ofFn.mp hk
    exact hi ▸ (color i).isLt
  · intro e he heq
    have h1 : (encodeColors color)[e.1.val]? = some (color e.1).val := by
      simp [encodeColors, e.1.isLt]
    have h2 : (encodeColors color)[e.2.val]? = some (color e.2).val := by
      simp [encodeColors, e.2.isLt]
    rw [h1, h2] at heq
    exact h (G.adj_of_mem e he) (Fin.ext (Option.some.inj heq))

/-- Recover a proper Mathlib vertex coloring from a valid raw certificate. -/
def Valid4.toColoring {n : Nat} {G : GraphEncoding n} {colors : List Nat}
    (h : Valid4 G colors) : G.toSimpleGraph.Coloring (Fin 4) :=
  let bound (i : Fin n) : i.val < colors.length := h.1.symm ▸ i.isLt
  let f (i : Fin n) : Fin 4 :=
    ⟨colors[i.val]'(bound i), h.2.1 _ (List.getElem_mem _)⟩
  SimpleGraph.Coloring.mk f (by
    intro u v hadj heq
    have heq' : colors[u.val]? = colors[v.val]? := by
      simp only [List.getElem?_eq_getElem (bound u), List.getElem?_eq_getElem (bound v)]
      exact congrArg (fun a : Fin 4 => some a.val) heq
    rcases hadj with huv | hvu
    · exact h.2.2 (u, v) huv heq'
    · exact h.2.2 (v, u) hvu heq'.symm)

theorem valid4_exists_iff_colorable {n : Nat} (G : GraphEncoding n) :
    (∃ colors, Valid4 G colors) ↔ G.toSimpleGraph.Colorable 4 := by
  constructor
  · rintro ⟨_, h⟩
    exact ⟨h.toColoring⟩
  · rintro ⟨color⟩
    exact ⟨_, encodeColors_valid (G := G) (color := color) (fun {_ _} h => color.valid h)⟩

theorem solve4_none_iff_not_colorable {n : Nat} (G : GraphEncoding n) :
    solve4 G = none ↔ ¬ G.toSimpleGraph.Colorable 4 := by
  rw [solve4_none_iff, valid4_exists_iff_colorable]

end FourColorStrengthening

