import SwissLaw.FIDLEG.Conduct

/-!
# Worked cases — FIDLEG

All parties and figures are invented.
-/

namespace SwissLaw.FIDLEG.Examples

/-- A company with a balance sheet of CHF 25 million, revenue of CHF 30 million
and equity of CHF 3 million exceeds two of the three thresholds of Art. 4
Abs. 5: it is a large company, hence a professional client. -/
def companyA : ClientKind :=
  .company false { balanceSheetTotal := 25000000, revenue := 30000000, equity := 3000000 }

#guard companyA.statutorySegment == .professional

/-- Exactly at the thresholds is not «überschreitet». -/
def companyB : ClientKind :=
  .company false { balanceSheetTotal := 20000000, revenue := 40000000, equity := 2000000 }

#guard companyB.statutorySegment == .retail

-- A natural person with CHF 800 000 and the required knowledge may opt out …
#guard segment .naturalPerson (some (.optOut true 800000)) == .professional
-- … without the knowledge, CHF 800 000 is not enough; CHF 2 million is.
#guard segment .naturalPerson (some (.optOut false 800000)) == .retail
#guard segment .naturalPerson (some (.optOut false 2000000)) == .professional

-- A pension fund with professional treasury may declare itself institutional
-- (Art. 5 Abs. 3), and a professional client may opt in to retail protection.
#guard segment (.pensionFund true) (some .toInstitutional) == .institutional
#guard segment companyA (some .optIn) == .retail
-- A central bank cannot opt in to retail protection; it can only step down to
-- professional (Art. 5 Abs. 6).
#guard segment .centralBank (some .optIn) == .institutional
#guard segment .centralBank (some .onlyProfessional) == .professional

-- Portfolio advice to a retail client: suitability test, full inquiry, key
-- information document, reasons documented.
#guard duties .retail .portfolioAdvice true ==
  { test := .suitability, inquiry := ⟨true, true, true⟩, inform := true, informNoTest := false,
    keyInformationDocument := true, document := true, documentAdviceReasons := true,
    account := true }

-- The same advice to a professional client who waived Art. 8, 9, 15 and 16:
-- only the test remains, and only the investment objectives are asked.
#guard duties .professional .portfolioAdvice true (waived := true) ==
  { test := .suitability, inquiry := ⟨false, false, true⟩, inform := false, informNoTest := false,
    keyInformationDocument := false, document := false, documentAdviceReasons := false,
    account := false }

-- Execution only: no test, but the client is told so (Art. 13 Abs. 2).
#guard (duties .retail .purchaseOrSale true).test == .none
#guard (duties .retail .purchaseOrSale true).informNoTest

end SwissLaw.FIDLEG.Examples
