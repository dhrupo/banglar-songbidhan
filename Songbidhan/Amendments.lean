namespace Songbidhan

inductive CourtStatus where
  | inForce
  | struckDown (note : String)
  | restored (note : String)
  deriving Repr, DecidableEq

structure Amendment where
  ordinal : Nat
  word : String
  year : Nat
  subject : String
  court : CourtStatus := .inForce
  deriving Repr

def amendments : List Amendment := [
  { ordinal := 1, word := "First", year := 1973, subject := "Trial of war crimes; Article 47A" },
  { ordinal := 2, word := "Second", year := 1973, subject := "Emergency provisions (Part IXA), preventive detention" },
  { ordinal := 3, word := "Third", year := 1974, subject := "Land boundary agreement with India" },
  { ordinal := 4, word := "Fourth", year := 1975, subject := "Presidential system, one-party state" },
  { ordinal := 5, word := "Fifth", year := 1979, subject := "Ratified martial-law era changes",
    court := .struckDown "Appellate Division, 2010" },
  { ordinal := 6, word := "Sixth", year := 1981, subject := "Vice-President may stand for President" },
  { ordinal := 7, word := "Seventh", year := 1986, subject := "Ratified 1982-86 martial law",
    court := .struckDown "Appellate Division, 2011" },
  { ordinal := 8, word := "Eighth", year := 1988, subject := "State religion; Dacca to Dhaka" },
  { ordinal := 9, word := "Ninth", year := 1989, subject := "Direct election of the Vice-President" },
  { ordinal := 10, word := "Tenth", year := 1990, subject := "Reserved seats for women" },
  { ordinal := 11, word := "Eleventh", year := 1991, subject := "Acting President's return to the bench" },
  { ordinal := 12, word := "Twelfth", year := 1991, subject := "Return to parliamentary government" },
  { ordinal := 13, word := "Thirteenth", year := 1996, subject := "Non-party caretaker government",
    court := .restored "Struck down 10 May 2011; Appellate Division restored it on 20 Nov 2025, from the 14th general election" },
  { ordinal := 14, word := "Fourteenth", year := 2004, subject := "Retirement age, women's seats, portraits" },
  { ordinal := 15, word := "Fifteenth", year := 2011, subject := "Abolished caretaker government; restored 1972 principles" },
  { ordinal := 16, word := "Sixteenth", year := 2014, subject := "Parliament may remove Supreme Court judges",
    court := .struckDown "High Court Division 2016, Appellate Division 2017; review disposed 20 Oct 2024" },
  { ordinal := 17, word := "Seventeenth", year := 2018, subject := "Women's reserved seats extended 25 years" }
]

def amendmentByWord? (word : String) : Option Amendment :=
  amendments.find? (·.word.toLower == word.toLower)

def amendmentByOrdinal? (n : Nat) : Option Amendment :=
  amendments.find? (·.ordinal == n)

theorem seventeen_amendments : amendments.length = 17 := by decide

theorem ordinals_are_one_to_seventeen :
    amendments.map (·.ordinal) = List.range' 1 17 := by decide

theorem amendments_are_chronological :
    (amendments.map (·.year)).Pairwise (· ≤ ·) := by decide

end Songbidhan
