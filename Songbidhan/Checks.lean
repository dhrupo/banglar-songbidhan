import Songbidhan.Data
import Songbidhan.Citation

namespace Songbidhan

inductive Severity where
  | error | warning | info
  deriving Repr, DecidableEq, Inhabited

def Severity.label : Severity → String
  | .error => "ERROR" | .warning => "WARN " | .info => "INFO "

structure Finding where
  severity : Severity
  check : String
  article : String
  message : String
  deriving Repr, Inhabited

def citationsOf (s : Section) : List (Footnote × Option Citation) :=
  s.footnotes.map fun n => (n, parseCitation? n.text)

def allCitations : List (Section × Footnote × Citation) :=
  sections.flatMap fun s => (citationsOf s).filterMap fun (n, c) => c.map (s, n, ·)

def citationFindings (s : Section) (note : Footnote) (c : Citation) : List Finding :=
  let at_ := fun sev check msg => ({ severity := sev, check, article := s.number, message := msg } : Finding)
  match c.amendment? with
  | none => [at_ .error "unknown-amendment" s!"footnote {note.mark} cites an unknown amendment \"{c.amendmentWord}\""]
  | some a =>
    (if romanValue? c.actNumber |>.isNone then
      [at_ .error "act-number" s!"footnote {note.mark}: act number \"{c.actNumber}\" is not a Roman numeral ({a.word} Amendment)"] else []) ++
    (if c.ofWord != "of" then
      [at_ .warning "citation-typo" s!"footnote {note.mark}: expected \"of\" before the year, found \"{c.ofWord}\""] else []) ++
    (if c.titleSeparator != "," then
      [at_ .warning "citation-typo" s!"footnote {note.mark}: \"Act{c.titleSeparator} {c.titleYear}\" should read \"Act, {c.titleYear}\""] else []) ++
    (if c.actYear != toString a.year || c.titleYear != toString a.year then
      [at_ .error "act-year" s!"footnote {note.mark}: {a.word} Amendment is {a.year}, footnote says {c.titleYear} / {c.actYear}"] else [])

def unparsedFindings (s : Section) : List Finding :=
  (citationsOf s).filterMap fun (n, c) =>
    if c.isNone && hasSubstring n.text "Amendment" then
      some { severity := .warning, check := "unparsed-footnote", article := s.number,
             message := s!"footnote {n.mark} names an amendment but has no readable act citation" }
    else none

/-- Every act number cited for one amendment should be the same numeral. -/
def actNumberAgreement : List Finding :=
  amendments.flatMap fun a =>
    let cited := allCitations.filter (fun (_, _, c) => c.amendmentWord.toLower == a.word.toLower)
    let numbers := (cited.map (·.2.2.actNumber)).eraseDups
    if numbers.length ≤ 1 then [] else
      [{ severity := .error, check := "act-number", article := "-",
         message := s!"{a.word} Amendment is cited with {numbers.length} different act numbers: {numbers}" }]

def markerFindings (s : Section) : List Finding :=
  let marks := ((s.text.splitOn "[^").drop 1).map (beforeFirst · "]")
  marks.eraseDups.filterMap fun m =>
    if s.footnotes.any (·.mark == m) then none
    else some { severity := .error, check := "footnote-marker", article := s.number,
                message := s!"text has marker [^{m}] but the page has no footnote {m}" }

def orderFindings : List Finding :=
  (sections.zip sections.tail).filterMap fun (a, b) =>
    if articleKeyLt (articleKey a.number) (articleKey b.number) then none
    else some { severity := .warning, check := "article-order", article := b.number,
                message := s!"article {b.number} is listed after article {a.number}" }

def liveArticles : List String := (sections.filter (!·.isOmitted)).map (·.number)
def omittedArticles : List String := ["58A", "58B", "58C", "58D", "58E", "117A"]

def articleToken (raw : String) : String :=
  let chars := raw.toList
  let digits := chars.takeWhile Char.isDigit
  let suffix := (chars.drop digits.length).takeWhile Char.isUpper
  String.ofList (digits ++ suffix)

def articleReferences (text : String) : List String :=
  let ws := words text
  (ws.zip ws.tail).filterMap fun (w, next) =>
    if w.toLower == "article" || w.toLower == "articles" then
      let token := articleToken next
      if token.isEmpty then none else some token
    else none

def crossReferenceFindings (s : Section) : List Finding :=
  (articleReferences s.text).eraseDups.filterMap fun ref =>
    if liveArticles.contains ref then none
    else if omittedArticles.contains ref then
      some { severity := .error, check := "dead-reference", article := s.number,
             message := s!"refers to article {ref}, which is omitted" }
    else
      some { severity := .error, check := "dead-reference", article := s.number,
             message := s!"refers to article {ref}, which does not exist" }

/-- Names the amendments removed, paired with the amendment that removed them. -/
def staleTerms : List (String × String) := [
  ("Vice-President", "the office was abolished by the Twelfth Amendment (1991)"),
  ("Vice President", "the office was abolished by the Twelfth Amendment (1991)"),
  ("Deputy Prime Minister", "the post was dropped by the Twelfth Amendment (1991)"),
  ("Dacca", "renamed Dhaka by the Eighth Amendment (1988)"),
  ("Martial Law", "martial-law ratifications were struck down (Fifth and Seventh Amendment cases)")
]

def staleTermFindings (s : Section) : List Finding :=
  staleTerms.filterMap fun (term, why) =>
    if hasSubstring s.text term then
      some { severity := .info, check := "stale-term", article := s.number,
             message := s!"mentions \"{term}\": {why}" }
    else none

def silentAmendments : List Finding :=
  amendments.filterMap fun a =>
    if allCitations.any (fun (_, _, c) => c.amendmentWord.toLower == a.word.toLower) then none
    else some { severity := .info, check := "silent-amendment", article := "-",
                message := s!"{a.word} Amendment ({a.year}) is never cited in any footnote" }

def courtFindings : List Finding :=
  let struck := allCitations.filterMap fun (s, n, c) =>
    match c.amendment? with
    | some { word, court := .struckDown note, .. } =>
        some { severity := .error, check := "court-ruling", article := s.number,
               message := s!"footnote {n.mark} keeps text from the {word} Amendment, struck down ({note})" }
    | _ => none
  let caretakerStillOmitted :=
    match sections.find? (·.number == "58B-58E") with
    | some s =>
        if s.isOmitted then
          [{ severity := .warning, check := "court-ruling", article := "58B-58E",
             message := "caretaker chapter still shows [OMITTED]; the Thirteenth Amendment was restored on 20 Nov 2025" }]
        else []
    | none => []
  struck ++ caretakerStillOmitted

def allFindings : List Finding :=
  (allCitations.flatMap fun (s, n, c) => citationFindings s n c) ++
  sections.flatMap unparsedFindings ++
  actNumberAgreement ++
  sections.flatMap markerFindings ++
  orderFindings ++
  sections.flatMap crossReferenceFindings ++
  courtFindings ++
  sections.flatMap staleTermFindings ++
  silentAmendments

def Finding.render (f : Finding) : String :=
  s!"{f.severity.label} [{f.check}] art {f.article}: {f.message}"

end Songbidhan
