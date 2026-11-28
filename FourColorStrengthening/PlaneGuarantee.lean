import FourColorStrengthening.Correctness
import FourColorStudy.GraphFinal

namespace FourColorStrengthening

/-- The inherited geometric Four-Color Theorem guarantees success on planar input.
The drawing witness is a theorem hypothesis. The solver does not inspect it. -/
theorem solve4_planar {n : Nat} (G : GraphEncoding n)
    (planar : FourColorStudy.IsPlaneEmbeddable G.toSimpleGraph) :
    ∃ colors, solve4 G = some colors ∧ check4 G colors = true := by
  obtain ⟨color, proper⟩ := FourColorStudy.fourColorGraph G.toSimpleGraph planar
  obtain ⟨answer, hs⟩ := solve4_complete G ⟨_, encodeColors_valid proper⟩
  exact ⟨answer, hs, solve4_sound hs⟩

end FourColorStrengthening
