# FourColorStrengthening

This Lean 4 project implements a deterministic exhaustive four-color search and checks its output against Mathlib vertex coloring. It proves that the search succeeds for a graph satisfying the geometric planarity predicate from the pinned FourColorStudy source. The precoloring module implements local extension and extension along a supplied admissible order.

[中文说明](README.zh-CN.md) · [Research targets](TARGET.md) · [Sources](SOURCE_ORIGIN.md) · [Literature comparison](RELATED_WORK.md) · [Contribution scope](CONTRIBUTIONS.md) · [Status](STATUS.md)

## Run on Windows

The project uses Elan with the checked-in Lean toolchain, Git, and PowerShell 7. To run the algorithm and precoloring modules, build these targets.

~~~powershell
lake exe cache get
lake build +FourColorStrengthening.Solver +FourColorStrengthening.Precoloring +FourColorStrengthening.BoundaryExamples
lake env lean --run app/Main.lean examples/empty.json
lake env lean --run app/Main.lean examples/k4.json
lake env lean --run app/Main.lean examples/k5.json
lake env lean --run app/Main.lean examples/k33.json
lake env lean --run app/Main.lean examples/check-color.json
~~~

Give the CLI a JSON object with a natural vertex count, a list of pairs of zero-based endpoints, and optionally a list of proposed colors. Without a proposal it returns either a certificate and status `colored`, or status `no-four-coloring`. It reports `invalid-graph` with exit 2 for a loop or invalid endpoint. With a proposal it runs the checker and reports `checked` with a Boolean `valid` field. Color palette values are 0 through 3.

The complete proof closure includes the vendored geometric planar bridge and the upstream reducibility proof. To record a full verification, run from a fresh export and provide a new external log path.

~~~powershell
pwsh -NoProfile -File scripts/verify.ps1 -Clean -LogDirectory C:/build/strengthening-evidence
pwsh -NoProfile -File scripts/build-paper.ps1 -OutputDirectory C:/build/strengthening-paper
~~~

Verification serializes heavy Lean builds across all directions with a Windows named mutex. The logs capture the proof build, theorem types, allow-listed transitive axiom sets, direct declaration dependencies, Lean kernel replay, and CLI outputs. The theorem manifest identifies the claims to inspect in this transcript. Lean checks the boundary example by kernel reduction.

The search constructs exactly 4^n candidates for n vertices. Its purpose is executable correctness and replay, with exponential resources on large inputs. The repository includes the corresponding Lean enumeration-count theorem.
