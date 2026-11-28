# Claims and evidence

| Class | Scope | Declaration |
| --- | --- | --- |
| VERIFIED_BASELINE | Inherited finite graph theorem with a real-plane drawing | FourColorStudy.fourColorGraph |
| VERIFIED_ALGORITHM | Executable checker exactly matches the certificate predicate | FourColorStrengthening.check4_spec |
| VERIFIED_ALGORITHM | Complete and sound search, with exact Mathlib failure condition | FourColorStrengthening.solve4_sound, solve4_complete, solve4_none_iff_not_colorable |
| VERIFIED_ALGORITHM | Successful search given the inherited geometric hypothesis | FourColorStrengthening.solve4_planar |
| VERIFIED_ALGORITHM | Sharp occupied-color criterion, executable one-step extension, neighbor-bound ordered extension | FourColorStrengthening.extend_one_iff, extendOne_sound, extendOne_complete, extendAlong_of_admissible |
| VERIFIED_COMPLEXITY | Exact number of enumerated candidates | FourColorStrengthening.candidates_length |
| REFUTED | Arbitrary proper leaf precolorings always extend across the center | FourColorStrengthening.BoundaryExamples.star_all_four_obstruction |
| RESEARCH_CANDIDATE | Formal analysis of the 2026 near-linear and linear algorithms | Literature only |

The class column describes each result's scope. The release verification report binds the acceptance status to a source commit. The local contributions are the executable interface, its proofs, and the extension API. The geometric Four-Color Theorem is inherited.
