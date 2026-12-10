import Songbidhan

open Songbidhan

def usage : String :=
  "usage: songbidhan check | timeline | history <article> | find <words> | export"

def runCheck : IO UInt32 := do
  for f in allFindings do IO.println f.render
  let errors := (allFindings.filter (·.severity == .error)).length
  IO.println s!"\n{sections.length} sections, {allCitations.length} cited footnotes, {allFindings.length} findings ({errors} errors)"
  return 0

def runFind (query : String) : IO UInt32 := do
  let hits := sections.filter fun s => hasSubstring s.text.toLower query.toLower
  if hits.isEmpty then IO.println s!"\"{query}\" is not in the current text"
  for s in hits do IO.println s!"art {s.number}: {s.title}"
  return 0

def main : List String → IO UInt32
  | ["check"] => runCheck
  | ["export"] => do IO.println exportJson.pretty; return 0
  | ["timeline"] => do renderTimeline.forM IO.println; return 0
  | ["history", n] => match sectionFor? n with
    | some s => do (renderHistory s).forM IO.println; return 0
    | none => do IO.eprintln s!"no article {n}"; return 1
  | "find" :: query@(_ :: _) => runFind (" ".intercalate query)
  | _ => do IO.eprintln usage; return 2
