import FourColorStrengthening.Solver
import Lean.Data.Json

open Lean FourColorStrengthening

structure GraphRequest where
  vertices : Nat
  edges : List (Nat × Nat)
  colors : Option (List Nat) := none
  deriving FromJson

private def report (status : String) (additional : List (String × Json) := []) : IO Unit :=
  IO.println (Json.mkObj (("status", toJson status) :: additional)).compress

/-- A file containing vertices, edges, and optionally a proposed coloring. -/
def main (args : List String) : IO UInt32 := do
  match args with
  | [input] =>
    let raw ← IO.FS.readFile input
    match (Json.parse raw >>= fromJson? : Except String GraphRequest) with
    | .error error =>
      report "bad-request" [("message", toJson error)]
      return 2
    | .ok request =>
      match GraphEncoding.decode request.vertices request.edges with
      | none =>
        report "invalid-graph"
        return 2
      | some graph =>
        match request.colors with
        | some proposed =>
          report "checked" [("valid", toJson (check4 graph proposed))]
          return 0
        | none =>
          match solve4 graph with
          | none => report "no-four-coloring"
          | some colors => report "colored" [("colors", toJson colors)]
          return 0
  | _ =>
    IO.eprintln "usage: lean --run app/Main.lean graph.json"
    return 2
