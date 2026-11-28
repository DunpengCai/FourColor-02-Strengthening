import FourColorStrengthening.Correctness
import Mathlib.Data.Fintype.Card

namespace FourColorStrengthening

open Finset

variable {V : Type*} (G : SimpleGraph V) [DecidableRel G.Adj] {q : Nat}

/-- The colors of the vertices in the already assigned region are proper. -/
def ProperOn (region : Finset V) (colors : V → Fin q) : Prop :=
  ∀ ⦃u v⦄, u ∈ region → v ∈ region → G.Adj u v → colors u ≠ colors v

/-- Colors already used by neighbors of a single vertex in the assigned region. -/
def usedAt (region : Finset V) (colors : V → Fin q) (x : V) : Finset (Fin q) :=
  (region.filter (G.Adj x)).image colors

theorem mem_usedAt {region : Finset V} {colors : V → Fin q} {x : V} {k : Fin q} :
    k ∈ usedAt G region colors x ↔ ∃ u ∈ region, G.Adj x u ∧ colors u = k := by
  simp only [usedAt, mem_image, mem_filter]
  constructor
  · rintro ⟨u, ⟨hu, hxu⟩, rfl⟩
    exact ⟨u, hu, hxu, rfl⟩
  · rintro ⟨u, hu, hxu, rfl⟩
    exact ⟨u, ⟨hu, hxu⟩, rfl⟩

theorem usedAt_card_le (region : Finset V) (colors : V → Fin q) (x : V) :
    (usedAt G region colors x).card ≤ (region.filter (G.Adj x)).card :=
  card_image_le

theorem exists_unused_iff {used : Finset (Fin q)} :
    (∃ k : Fin q, k ∉ used) ↔ used.card < q := by
  constructor
  · rintro ⟨k, hk⟩
    have h : used ⊂ (univ : Finset (Fin q)) := by
      apply ssubset_iff_subset_ne.mpr
      refine ⟨subset_univ _, ?_⟩
      intro he
      exact hk (he ▸ mem_univ k)
    simpa using card_lt_card h
  · intro hc
    by_contra he
    have complete : (univ : Finset (Fin q)) ⊆ used := by
      intro k _
      by_contra hk
      exact he ⟨k, hk⟩
    have bound := card_le_card complete
    have hq : q ≤ used.card := by simpa using bound
    exact (not_lt_of_ge hq) hc

variable [DecidableEq V]

theorem update_properOn_insert {region : Finset V} {colors : V → Fin q} {x : V}
    {k : Fin q} (hp : ProperOn G region colors) (hk : k ∉ usedAt G region colors x) :
    ProperOn G (insert x region) (Function.update colors x k) := by
  intro u v hu hv hadj
  by_cases hux : u = x
  · subst u
    have hvx : v ≠ x := fun h => G.irrefl (h ▸ hadj)
    have hvr : v ∈ region := (mem_insert.mp hv).resolve_left hvx
    simp only [Function.update_self, Function.update_of_ne hvx]
    intro he
    exact hk ((mem_usedAt G).mpr ⟨v, hvr, hadj, he.symm⟩)
  · have hur : u ∈ region := (mem_insert.mp hu).resolve_left hux
    by_cases hvx : v = x
    · subst v
      simp only [Function.update_of_ne hux, Function.update_self]
      intro he
      exact hk ((mem_usedAt G).mpr ⟨u, hur, hadj.symm, he⟩)
    · simpa only [Function.update_of_ne hux, Function.update_of_ne hvx] using hp hur
        ((mem_insert.mp hv).resolve_left hvx) hadj

/-- A proper partial coloring extends across one fresh vertex if and only if
the already assigned neighbors leave at least one color unused. -/
theorem extend_one_iff {region : Finset V} {colors : V → Fin q} {x : V}
    (hp : ProperOn G region colors) (hx : x ∉ region) :
    (∃ extended : V → Fin q,
      (∀ u ∈ region, extended u = colors u) ∧ ProperOn G (insert x region) extended) ↔
    (usedAt G region colors x).card < q := by
  rw [← exists_unused_iff]
  constructor
  · rintro ⟨extended, agree, proper⟩
    refine ⟨extended x, ?_⟩
    intro hm
    obtain ⟨u, hu, hadj, he⟩ := (mem_usedAt G).mp hm
    exact proper (mem_insert_self x region) (mem_insert_of_mem hu) hadj
      ((agree u hu).trans he).symm
  · rintro ⟨k, hk⟩
    refine ⟨Function.update colors x k, ?_, update_properOn_insert G hp hk⟩
    intro u hu
    exact Function.update_of_ne (fun (h : u = x) => hx (h ▸ hu)) k colors

/-- Edit only the fresh vertex, searching the fixed palette in index order. -/
def extendOne (region : Finset V) (colors : V → Fin q) (x : V) : Option (V → Fin q) :=
  ((List.finRange q).find? (fun k => decide (k ∉ usedAt G region colors x))).map
    (fun k => Function.update colors x k)

theorem extendOne_sound {region : Finset V} {colors extended : V → Fin q} {x : V}
    (hp : ProperOn G region colors) (hx : x ∉ region)
    (result : extendOne G region colors x = some extended) :
    (∀ u ∈ region, extended u = colors u) ∧ ProperOn G (insert x region) extended := by
  let choices := (List.finRange q).find? (fun k => decide (k ∉ usedAt G region colors x))
  change choices.map _ = some extended at result
  cases selected : choices with
  | none => simp [selected] at result
  | some k =>
    have hak : (List.finRange q).find? (fun k => decide (k ∉ usedAt G region colors x)) = some k :=
      selected
    have hk : k ∉ usedAt G region colors x := by simpa using List.find?_some hak
    simp only [selected, Option.map_some, Option.some.injEq] at result
    subst extended
    refine ⟨?_, update_properOn_insert G hp hk⟩
    intro u hu
    exact Function.update_of_ne (fun (h : u = x) => hx (h ▸ hu)) k colors

theorem extendOne_complete {region : Finset V} {colors : V → Fin q} {x : V}
    (hc : (usedAt G region colors x).card < q) :
    ∃ extended, extendOne G region colors x = some extended := by
  obtain ⟨k, hk⟩ := exists_unused_iff.mpr hc
  have hm : k ∈ List.finRange q := List.mem_finRange k
  unfold extendOne
  cases result : (List.finRange q).find? (fun k => decide (k ∉ usedAt G region colors x)) with
  | none =>
    exact ((List.find?_eq_none.mp result) k hm (by simpa using hk)).elim
  | some k => exact ⟨_, rfl⟩

/-- In particular the executable extension succeeds with at most three assigned
neighbors. The exact criterion permits more neighbors sharing colors. -/
theorem extendOne_of_at_most_three {region : Finset V} {colors : V → Fin 4} {x : V}
    (hc : (region.filter (G.Adj x)).card ≤ 3) :
    ∃ extended, extendOne G region colors x = some extended := by
  apply extendOne_complete G
  have bound := usedAt_card_le G region colors x
  omega

/-- Each new vertex in the supplied order has fewer already assigned neighbors than colors. -/
def Admissible (q : Nat) (region : Finset V) : List V → Prop
  | [] => True
  | x :: rest => x ∉ region ∧ (region.filter (G.Adj x)).card < q ∧
      Admissible q (insert x region) rest

/-- Greedily extend the partial coloring along a supplied list of fresh vertices. -/
def extendAlong (region : Finset V) (colors : V → Fin q) : List V → Option (V → Fin q)
  | [] => some colors
  | x :: rest =>
    if x ∈ region then none else do
      let colored ← extendOne G region colors x
      extendAlong (insert x region) colored rest

/-- An admissible ordering yields a proper extension that agrees on the original region. -/
theorem extendAlong_of_admissible {region : Finset V} {colors : V → Fin q} {order : List V}
    (hp : ProperOn G region colors) (horder : Admissible G q region order) :
    ∃ extended, extendAlong G region colors order = some extended ∧
      (∀ u ∈ region, extended u = colors u) ∧
      ProperOn G (order.foldl (fun acc u => insert u acc) region) extended := by
  induction order generalizing region colors with
  | nil => exact ⟨colors, rfl, fun _ _ => rfl, hp⟩
  | cons x rest ih =>
    obtain ⟨hx, hneighbors, hrest⟩ := horder
    have hcolors := lt_of_le_of_lt (usedAt_card_le G region colors x) hneighbors
    obtain ⟨colored, hstep⟩ := extendOne_complete G hcolors
    obtain ⟨agreeStep, properStep⟩ := extendOne_sound G hp hx hstep
    obtain ⟨extended, result, agreeRest, properRest⟩ := ih properStep hrest
    refine ⟨extended, ?_, ?_, properRest⟩
    · simpa [extendAlong, hx, hstep] using result
    · intro u hu
      exact (agreeRest u (mem_insert_of_mem hu)).trans (agreeStep u hu)

end FourColorStrengthening

