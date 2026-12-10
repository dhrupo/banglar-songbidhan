import Lean.Data.Json
import Songbidhan.History

namespace Songbidhan

open Lean (Json)

def Severity.name : Severity → String
  | .error => "error" | .warning => "warning" | .info => "info"

def CourtStatus.toJson : CourtStatus → Json
  | .inForce => Json.mkObj [("status", "in-force")]
  | .struckDown note => Json.mkObj [("status", "struck-down"), ("note", note)]
  | .restored note => Json.mkObj [("status", "restored"), ("note", note)]

def amendmentJson (a : Amendment) : Json :=
  Json.mkObj [("ordinal", a.ordinal), ("word", a.word), ("year", a.year), ("subject", a.subject),
    ("court", a.court.toJson), ("touches", Json.arr ((touchedBy a).map Json.str).toArray)]

def findingJson (f : Finding) : Json :=
  Json.mkObj [("severity", f.severity.name), ("check", f.check), ("article", f.article), ("message", f.message)]

def historyRowJson : Option Amendment × Footnote → Json
  | (a, n) => Json.mkObj [("mark", n.mark), ("amendment", Lean.toJson (a.map (·.word))),
      ("year", Lean.toJson (a.map (·.year))), ("text", n.text)]

def articleJson (s : Section) : Json :=
  Json.mkObj [("number", s.number), ("title", s.title), ("url", s.url), ("omitted", s.isOmitted),
    ("history", Json.arr ((articleHistory s).map historyRowJson).toArray)]

/-- Everything the GitHub Pages site shows, built from the same lists `check` and `timeline` print. -/
def exportJson : Json :=
  Json.mkObj [
    ("source", "https://bdlaws.minlaw.gov.bd/act-367.html"),
    ("amendments", Json.arr (amendments.map amendmentJson).toArray),
    ("findings", Json.arr (allFindings.map findingJson).toArray),
    ("articles", Json.arr (sections.map articleJson).toArray)]

end Songbidhan
