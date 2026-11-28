# Sources and trust boundary

The project vendors the proof input and necessary source configuration from [FourColorStudy at aef0979891997ebd3be6a6b8de81eba5ae83a4e5](https://github.com/DunpengCai/FourColorStudy/tree/aef0979891997ebd3be6a6b8de81eba5ae83a4e5). Its Lean toolchain is v4.35.0-rc2. Mathlib is pinned at 065356127b1dc0016f66b7283ce0ce2c4055aa55. The source commit is exported to a read-only-in-practice snapshot before vendoring. The original local working tree has no initial Git commit, so the source identity is the verified public commit rather than an invented local commit.

The external proof endpoint used by this project is FourColorStudy.fourColorGraph in module FourColorStudy.GraphFinal. It reduces the geometric graph case to Barish's map proof. The source and notices for Barish commit 20fa34599f5189dd569d96dd22f306c94ab1c446 are retained under vendor/FourColorStudy/upstream/fourcolor. See the vendored LICENSE and NOTICE. The upstream records retain redistribution text for CeCILL-B origins.

The encoding, checker, solver correctness, and precolor extension avoid importing the endpoint. Only PlaneGuarantee invokes it. Clean release validation rebuilds the audited proof source closure and records use of the version-matched Mathlib cache.
