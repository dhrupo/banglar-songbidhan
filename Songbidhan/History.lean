import Songbidhan.Checks

namespace Songbidhan

def sectionFor? (number : String) : Option Section :=
  sections.find? (·.number.toUpper == number.toUpper)

/-- An article's amendment history, oldest first; footnotes without a citation keep their place at the end. -/
def articleHistory (s : Section) : List (Option Amendment × Footnote) :=
  let rows := (citationsOf s).map fun (n, c) => (c.bind (·.amendment?), n)
  let order := fun (r : Option Amendment × Footnote) => r.1.map (·.ordinal) |>.getD 99
  rows.mergeSort fun a b => order a ≤ order b

/-- Every article an amendment touched, in Constitution order: replaying the history one act at a time. -/
def touchedBy (a : Amendment) : List String :=
  (allCitations.filter fun (_, _, c) => c.amendmentWord.toLower == a.word.toLower)
    |>.map (·.1.number) |>.eraseDups

def renderHistory (s : Section) : List String :=
  let header := s!"Article {s.number}: {s.title}\n{s.url}"
  let rows := (articleHistory s).map fun (a, n) =>
    match a with
    | some a => s!"  {a.year}  {a.word} Amendment: {n.text}"
    | none => s!"  ????  {n.text}"
  header :: (if rows.isEmpty then ["  unchanged since 1972 (no footnotes)"] else rows)

def renderTimeline : List String :=
  amendments.map fun a =>
    let touched := touchedBy a
    let court := match a.court with
      | .inForce => ""
      | .struckDown note => s!"  [struck down: {note}]"
      | .restored note => s!"  [{note}]"
    s!"{a.year}  {a.word} ({a.subject}): touches {touched.length}: {touched}{court}"

end Songbidhan
