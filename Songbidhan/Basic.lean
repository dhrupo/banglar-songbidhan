namespace Songbidhan

structure Footnote where
  mark : String
  text : String
  deriving Repr, Inhabited

/-- One page of the bdlaws act-367 listing: usually one article, sometimes an omitted block. -/
structure Section where
  page : String
  number : String
  title : String
  text : String
  footnotes : List Footnote
  deriving Repr, Inhabited

def Section.url (s : Section) : String :=
  s!"https://bdlaws.minlaw.gov.bd/act-367/section-{s.page}.html"

def Section.isOmitted (s : Section) : Bool :=
  s.title.toUpper == "[OMITTED]"

def hasSubstring (haystack needle : String) : Bool :=
  (haystack.splitOn needle).length > 1

/-- Article numbers like "58A" split into (58, "A") so they sort the way the Constitution does. -/
def articleKey (number : String) : Nat × String :=
  let digits := number.toList.takeWhile Char.isDigit
  (String.ofList digits |>.toNat!, String.ofList (number.toList.drop digits.length))

def articleKeyLt (a b : Nat × String) : Bool :=
  a.1 < b.1 || (a.1 == b.1 && a.2 < b.2)

end Songbidhan
