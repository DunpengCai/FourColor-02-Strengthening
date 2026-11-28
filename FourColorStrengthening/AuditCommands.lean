import Lean
import Lean.Util.FoldConsts

open Lean Elab Command

/-- Check transitive axioms and record constants used directly by the proposition and proof. -/
elab "#audit_strengthening " decl:ident : command => do
  let name ← liftCoreM <| realizeGlobalConstNoOverloadWithInfo decl
  let ci ← getConstInfo name
  let .thmInfo _ := ci
    | throwErrorAt decl "expected a theorem declaration, got '{name}'"
  let allowed := #[`propext, `Classical.choice, `Quot.sound]
  let axioms := (← collectAxioms name).qsort Name.lt
  let forbidden := axioms.filter (fun ax => !allowed.contains ax)
  unless forbidden.isEmpty do
    throwErrorAt decl "'{name}' depends on forbidden axioms: {forbidden.toList}"
  let env ← getEnv
  let some idx := env.getModuleIdxFor? name
    | throwErrorAt decl "no module found for '{name}'"
  let constants := ci.getUsedConstantsAsSet.toArray.qsort Name.lt
  let event := Json.mkObj [
    ("name", toJson name.toString),
    ("module", toJson (env.header.moduleNames[idx.toNat]!).toString),
    ("axioms", toJson (axioms.map Name.toString)),
    ("directDependencies", toJson (constants.map Name.toString))]
  logInfo m!"STRENGTHENING_AUDIT {event.compress}"
