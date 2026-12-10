import Songbidhan

open Songbidhan

#guard romanValue? "XIV" == some 14
#guard romanValue? "LXXIV" == some 74
#guard romanValue? "XXXVIII" == some 38
#guard romanValue? "XXVIll" == none
#guard romanValue? "29" == none
#guard romanValue? "IIII" == none

#guard articleKey "58A" == (58, "A")
#guard articleKeyLt (articleKey "58") (articleKey "58A")
#guard !articleKeyLt (articleKey "58A") (articleKey "58")

#guard parseCitation? "Article 2A was substituted by the Constitution (Fifteenth Amendment) Act, 2011 (Act XIV of 2011) section 4." ==
  some { amendmentWord := "Fifteenth", titleYear := "2011", titleSeparator := ",",
         actNumber := "XIV", ofWord := "of", actYear := "2011" }

#guard parseCitation? "Clause (3) was substituted by section 2 of The Constitution (Seventeenth Amendment) Act, 2018 (Act No 29 0f 2018)." ==
  some { amendmentWord := "Seventeenth", titleYear := "2018", titleSeparator := ",",
         actNumber := "29", ofWord := "0f", actYear := "2018" }

#guard (parseCitation? "Omitted by the Constitution (Fifteenth Amendment) Act, 2011 (Act XIV 2011), section 46 (a).").map (·.ofWord) == some ""

#guard (parseCitation? "by section 14 of the Constitution (Ninth Amendment) Act. 1989 (Act No. XXXVIII of 1989)").map (·.titleSeparator) == some "."

#guard articleReferences "the rights conferred by article 31, clauses (1) and (3) of article 35 and article 44" == ["31", "35", "44"]

#guard sections.length == 170
#guard (sectionFor? "58B-58E").map (·.isOmitted) == some true
#guard (sectionFor? "96").isSome

-- The real findings this project exists to show; a data refresh that fixes one should break a pin here.
def checkFound (check article : String) : Bool :=
  allFindings.any fun f => f.check == check && f.article == article

#guard checkFound "act-number" "65"
#guard checkFound "act-number" "119"
#guard checkFound "citation-typo" "65"
#guard checkFound "citation-typo" "125"
#guard checkFound "citation-typo" "152"
#guard checkFound "article-order" "58"
#guard checkFound "court-ruling" "96"
#guard checkFound "court-ruling" "58B-58E"
#guard (silentAmendments.map (·.message.takeWhile (· != ' ')) |>.map toString) ==
  ["Fifth", "Sixth", "Seventh", "Tenth", "Eleventh", "Thirteenth"]

-- Checks that find nothing in today's text must still fire on bad input.
def fakeSection (text : String) : Section :=
  { page := "0", number := "999", title := "test", text, footnotes := [] }

#guard (staleTermFindings (fakeSection "elected by the Vice-President in Dacca")).length == 2
#guard (crossReferenceFindings (fakeSection "subject to article 58B and article 31")).map (·.message) ==
  ["refers to article 58B, which is omitted"]
#guard (crossReferenceFindings (fakeSection "see article 400")).length == 1
#guard (markerFindings (fakeSection "[^3][new words]")).length == 1

-- The Pages site reads this export; its counts must match what `check` prints.
def exportedLength (key : String) : Nat :=
  match (exportJson.getObjValD key).getArr? with
  | .ok rows => rows.size
  | .error _ => 0

#guard exportedLength "findings" == allFindings.length
#guard exportedLength "amendments" == 17
#guard exportedLength "articles" == 170
#guard ((exportJson.getObjValD "articles").getArrVal? 0 |>.toOption |>.map (·.getObjValD "number")) == some (Lean.Json.str "1")
