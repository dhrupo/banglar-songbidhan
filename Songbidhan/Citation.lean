import Songbidhan.Basic
import Songbidhan.Amendments

namespace Songbidhan

def romanDigit? : Char → Option Nat
  | 'I' => some 1 | 'V' => some 5 | 'X' => some 10 | 'L' => some 50 | 'C' => some 100
  | _ => none

def toRoman (n : Nat) : String := Id.run do
  let table := [(100, "C"), (90, "XC"), (50, "L"), (40, "XL"), (10, "X"), (9, "IX"), (5, "V"), (4, "IV"), (1, "I")]
  let mut rest := n
  let mut out := ""
  for (value, glyph) in table do
    while rest ≥ value do
      out := out ++ glyph
      rest := rest - value
  return out

/-- Reads a canonical Roman numeral; anything that does not round-trip is rejected. -/
def romanValue? (s : String) : Option Nat := do
  let digits ← s.toList.mapM romanDigit?
  let rec go : List Nat → Nat
    | a :: b :: rest => if a < b then b - a + go rest else a + go (b :: rest)
    | [a] => a
    | [] => 0
  let n := go digits
  if n > 0 && toRoman n == s then some n else none

/-- What one footnote says about which amendment act changed the text. -/
structure Citation where
  amendmentWord : String
  titleYear : String
  titleSeparator : String
  actNumber : String
  ofWord : String
  actYear : String
  deriving Repr, DecidableEq

def Citation.amendment? (c : Citation) : Option Amendment := amendmentByWord? c.amendmentWord

def afterFirst (s pattern : String) : Option String :=
  match s.splitOn pattern with
  | _ :: rest@(_ :: _) => some (pattern.intercalate rest)
  | _ => none

def beforeFirst (s pattern : String) : String := (s.splitOn pattern).headD s

def words (s : String) : List String :=
  ((s.split (fun c => c == ' ' || c == ',' || c == ')' || c == '(')).toList.map (·.toString)).filter (!·.isEmpty)

/-- Parses "... the Constitution (Fifteenth Amendment) Act, 2011 (Act XIV of 2011), section 2." -/
def parseCitation? (text : String) : Option Citation := do
  let afterTitle ← afterFirst text "Constitution ("
  let amendmentWord ← (words afterTitle).head?
  let afterAct ← afterFirst afterTitle "Act"
  let titlePart := beforeFirst afterAct "("
  let titleSeparator := (titlePart.trimAscii.toString.take 1).toString
  let titleYear := (words titlePart).filter (·.all Char.isDigit) |>.headD ""
  let inner ← afterFirst afterAct "(Act"
  let tokens := (words (beforeFirst inner ")")).filter (fun w => w != "No." && w != "No")
  match tokens with
  | [actNumber, ofWord, actYear] =>
      some { amendmentWord, titleYear, titleSeparator, actNumber, ofWord, actYear }
  | [actNumber, actYear] =>
      some { amendmentWord, titleYear, titleSeparator, actNumber, ofWord := "", actYear }
  | _ => none

end Songbidhan
