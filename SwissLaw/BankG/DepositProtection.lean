import SwissLaw.Money
import SwissLaw.Gen.BankG
import SwissLaw.Gen.BankV
import SwissLaw.Gen.Upcoming2027.BankV

/-!
# Einlagenschutz — Art. 37a–37jbis BankG, Art. 42a–44 BankV

Sources: Bundesgesetz über die Banken und Sparkassen (Bankengesetz, BankG) vom
8. November 1934, SR 952.0, version of 1 October 2026; Verordnung über die
Banken und Sparkassen (Bankenverordnung, BankV) vom 30. April 2014, SR 952.02,
version of 1 January 2025.

Three layers of protection for depositors of a failing bank:
* the privilege in bankruptcy, up to 100 000 francs per creditor (Art. 37a);
* the immediate payout from the bank's own liquid assets (Art. 37b);
* the deposit insurance financed by the banks (Art. 37h–37jbis), whose total
  commitment is 1,6 percent of the secured deposits, at least 6 billion francs.

The balances, the liquid assets available, the maximum FINMA sets under
Art. 37b Abs. 2, and the total of secured deposits in the system are inputs.

From 1 January 2027 the BankV of that date determines the balances differently
(Art. 42b): the last section formalizes that version next to the one in force.
-/

namespace SwissLaw.BankG

/-! ## Privileged deposits (Art. 37a BankG, Art. 42a–42d BankV) -/

/-- **Art. 37a Abs. 1 BankG.** «Einlagen, die auf den Namen des Einlegers
lauten, einschliesslich Kassenobligationen, die im Namen des Einlegers bei der
Bank hinterlegt sind, werden bis zum Höchstbetrag von 100 000 Franken je
Gläubiger der zweiten Klasse nach Artikel 219 Absatz 4 SchKG zugewiesen.»

Abs. 7 allows the Federal Council to adjust the amount to inflation; the
ordinance has not done so. -/
def privilegeCap : CHF := 100000

/-- The status of the institution holding the deposit. -/
inductive Holder where
  /-- A bank licensed under Art. 1a BankG. -/
  | licensedBank
  /-- A person under Art. 1b BankG. Art. 1b Abs. 4 Bst. d: «Auf
  Publikumseinlagen … finden die Bestimmungen über privilegierte Einlagen
  (Art. 37a) und über die sofortige Auszahlung (Art. 37b) keine Anwendung». -/
  | fintech
  /-- **Art. 37a Abs. 3 BankG.** «Einlagen bei Unternehmen, welche ohne
  Bewilligung der FINMA als Banken tätig sind, sind nicht privilegiert.» -/
  | unlicensed
  deriving DecidableEq, Repr

/-- Who the depositor is, as far as **Art. 42c Abs. 2 BankV** distinguishes. -/
inductive DepositorKind where
  /-- Any depositor not listed below: a natural person, a company, … -/
  | ordinary
  /-- Art. 42c Abs. 3 BankV: «Steht eine Forderung einer Personenmehrheit zu,
  so gilt diese als eine eigene, von den einzelnen Personen der Personenmehrheit
  unabhängige Einlegerin.» -/
  | jointHolders
  /-- Bst. a: «Finanzintermediäre nach dem BankG, dem Finanzinstitutsgesetz
  vom 15. Juni 2018 (FINIG) und dem Kollektivanlagengesetz vom 23. Juni 2006». -/
  | financialIntermediary
  /-- Bst. b: «Versicherungsunternehmen nach dem Versicherungsaufsichtsgesetz
  vom 17. Dezember 2004». -/
  | insurer
  /-- Bst. c: foreign clients under comparable prudential supervision. -/
  | foreignSupervised
  /-- Bst. d: «Zentralbanken». -/
  | centralBank
  /-- Bst. e: pillar 3a and vested-benefits foundations. Their claims count as
  deposits of each beneficiary (Art. 37a Abs. 5 BankG), modelled in
  `Creditor.pensionPots` of the beneficiaries. -/
  | pensionFoundation
  /-- Bst. f: «Kundinnen und Kunden von Wertpapierhäusern, die selbst keine
  Konten nach Artikel 44 Absatz 1 Buchstabe a FINIG führen». -/
  | securitiesFirmClient
  deriving DecidableEq, Repr

/-- Whether the depositor can be a privileged depositor (Art. 42c BankV). -/
def DepositorKind.eligible : DepositorKind → Bool
  | .ordinary | .jointHolders => true
  | _ => false

/-- One creditor of the bank, with the privileged deposits of Art. 42a BankV
already selected: registered balances in a currency (Abs. 1 Bst. a), deposited
medium-term notes (Bst. b), not bearer claims or damages (Abs. 3).

**Art. 42b Abs. 1 BankV.** «Zur Feststellung der Höhe des nach Artikel 37a
Absatz 1 BankG privilegierten Betrags der privilegierten Einlagen werden die
einzelnen Saldi einschliesslich der aufgelaufenen Zinsen zugunsten der
Einlegerin oder des Einlegers addiert.» -/
structure Creditor where
  kind : DepositorKind
  /-- Balances at Swiss offices, including accrued interest. -/
  swissBalances : List CHF
  /-- Totals at each foreign office. Art. 42c Abs. 4 BankV: for these deposits
  the depositor «gilt … als eigene, unabhängige Einlegerin beziehungsweise als
  eigener, unabhängiger Einleger». Reading adopted [BankV Art. 42c Abs. 4]: one separate depositor per
  foreign office. -/
  foreignPots : List CHF := []
  /-- Claims through pillar 3a or vested-benefits foundations, one entry per
  foundation. Art. 37a Abs. 5 BankG: they «sind unabhängig von den übrigen
  Einlagen des einzelnen Vorsorgenehmers und Versicherten bis zum Höchstbetrag
  nach Absatz 1 privilegiert»; Art. 42d Abs. 2 BankV: claims against different
  foundations «werden nicht zusammengezählt». -/
  pensionPots : List CHF := []
  /-- Loans, mortgages and overdrafts owed to the bank. **Art. 42b Abs. 2
  BankV**: «Hypotheken, Darlehen oder in anderen Konti vorliegende Überzüge …
  dürfen nicht berücksichtigt werden». Carried here only to prove that it
  changes nothing. -/
  debtsToBank : CHF := 0
  deriving Repr

/-- The sum of a list of amounts. -/
def sumCHF (xs : List CHF) : CHF := xs.foldr (· + ·) 0

/-- One pot capped at the privilege. -/
def capped (x : CHF) : CHF := min x privilegeCap

namespace Creditor

/-- Whether the creditor's deposits are privileged at all: held by a licensed
bank, and not an excluded depositor. -/
def privilegedHere (h : Holder) (c : Creditor) : Bool := h == .licensedBank && c.kind.eligible

/-- The privileged amount at Swiss offices. -/
def privilegedSwiss (h : Holder) (c : Creditor) : CHF :=
  if c.privilegedHere h then capped (sumCHF c.swissBalances) else 0

/-- The privileged amount at foreign offices, each capped on its own. -/
def privilegedForeign (h : Holder) (c : Creditor) : CHF :=
  if c.privilegedHere h then sumCHF (c.foreignPots.map capped) else 0

/-- The privileged amount through pension foundations. The beneficiary must
itself be an eligible depositor kind; reading adopted: a natural person is
`ordinary`. -/
def privilegedPension (h : Holder) (c : Creditor) : CHF :=
  if c.privilegedHere h then sumCHF (c.pensionPots.map capped) else 0

/-- Everything privileged for this creditor. -/
def privileged (h : Holder) (c : Creditor) : CHF :=
  c.privilegedSwiss h + c.privilegedForeign h + c.privilegedPension h

/-- **Art. 37h Abs. 1 BankG**: the banks provide for the protection «der privilegierten
Einlagen nach Artikel 37a Absatz 1 bei schweizerischen Geschäftsstellen».
**Art. 42i Abs. 2 BankV**: deposits at foreign offices and under Art. 37a Abs. 5
BankG are privileged but «nicht zu den gesicherten Einlagen gehören». -/
def secured (h : Holder) (c : Creditor) : CHF := c.privilegedSwiss h

end Creditor

/-! ## Immediate payout (Art. 37b BankG, Art. 44 BankV) -/

/-- **Art. 37b Abs. 1 BankG.** Privileged deposits «werden aus den verfügbaren
liquiden Aktiven ausserhalb der Kollokation und unter Ausschluss jeglicher
Verrechnung ausbezahlt: a. sofort: wenn sie bei schweizerischen
Geschäftsstellen gebucht sind; b. sobald dies tatsächlich und rechtlich möglich
ist: wenn sie bei ausländischen Geschäftsstellen gebucht sind.» -/
inductive Timing where
  | immediately
  | whenPossible
  deriving DecidableEq, Repr

def Timing.ofSwissOffice (swiss : Bool) : Timing := if swiss then .immediately else .whenPossible

/-- The amount owed to one creditor in the immediate payout.

**Art. 37b Abs. 2 BankG.** «Die FINMA legt im Einzelfall den Höchstbetrag der
nach Absatz 1 auszahlbaren Einlagen fest.» Reading adopted [BankG Art. 37b Abs. 2]: `finmaMax` is a
maximum per creditor, supplied by the caller. -/
def payoutClaim (finmaMax : CHF) (privileged : CHF) : CHF := min privileged finmaMax

/-- **Art. 44 Abs. 2 BankV.** «Genügen die verfügbaren Mittel nicht zur
Befriedigung sämtlicher in den Auszahlungsplan aufgenommener Forderungen, so
werden die privilegierten Einlagen anteilsmässig ausgezahlt.» Likewise
Art. 37j Abs. 4 BankG for the deposit insurance.

`claim` is this creditor's claim, `total` the sum of all claims in the plan,
`available` the means available. Pro rata shares are rounded down to the
franc. -/
def proRata (available total claim : CHF) : CHF :=
  if total ≤ available then claim else claim * available / total

/-- The payout to every creditor in the plan. -/
def payouts (available : CHF) (claims : List CHF) : List CHF :=
  claims.map (proRata available (sumCHF claims))

/-! ## Deposit insurance (Art. 37h–37jbis BankG) -/

/-- **Art. 37h Abs. 3 Bst. b BankG.** The self-regulation must provide «dass die
Banken zu Beiträgen in der Höhe von insgesamt 1,6 Prozent der Gesamtsumme der
gesicherten Einlagen, mindestens aber 6 Milliarden Franken verpflichtet sind».

Reading adopted [BankG Art. 37h Abs. 3 Bst. b]: 1,6 percent is rounded up to the whole franc. Abs. 5 lets the
Federal Council adapt these figures «sofern besondere Umstände dies
erfordern»; the text in force states them as above. -/
def systemContribution (totalSecured : CHF) : CHF :=
  max (rateOfCeil 160 totalSecured) 6000000000

/-- **Art. 37h Abs. 3 Bst. c BankG**: each bank must secure «im Umfang der
Hälfte ihrer Beitragsverpflichtungen auf Dauer» by deposited securities or cash
(Ziff. 1) or a cash loan to the insurer (Ziff. 2; under Art. 42f BankV only for
banks of categories 4 and 5). Rounded up to the franc. -/
def collateralRequired (obligation : CHF) : CHF := (obligation + 1) / 2

/-- **Art. 37a Abs. 6 BankG.** «Die Banken müssen im Umfang von 125 Prozent
ihrer privilegierten Einlagen ständig inländisch gedeckte Forderungen oder
übrige in der Schweiz belegene Aktiven halten.» A floor: FINMA may raise it. -/
def domesticCoverRequired (privileged : CHF) : CHF := rateOfCeil 12500 privileged

/-- Payout deadlines in working days: Art. 37h Abs. 3 Bst. a and Art. 37i
Abs. 2 BankG («innert sieben Arbeitstagen») for the insurer's payment to the
FINMA appointee; Art. 37j Abs. 3 («spätestens aber am siebten Arbeitstag nach
Erhalt der Instruktion») for the payment to the depositor. -/
def insurerDays : Nat := 7
def depositorDays : Nat := 7

/-- «innert sieben Arbeitstagen» and «am siebten Arbeitstag», pinned (no rule uses them yet). -/
example : insurerDays = 7 ∧ depositorDays = 7 := ⟨rfl, rfl⟩

/-- **Art. 42h Abs. 2 BankV.** «Banken mit weniger als 2500 Einlegerinnen und
Einlegern müssen nur eine Einlegerliste und eine summarische Aufstellung
führen.» -/
def smallBankPreparations (depositors : Nat) : Bool := decide (depositors < 2500)

/-! ## Consequences: bounds -/

theorem capped_le (x : CHF) : capped x ≤ privilegeCap := Nat.min_le_right _ _

/-- **The privilege per creditor never exceeds 100 000 francs** at Swiss
offices, nor therefore the secured amount. -/
theorem privilegedSwiss_le_cap (h : Holder) (c : Creditor) : c.privilegedSwiss h ≤ privilegeCap := by
  unfold Creditor.privilegedSwiss
  split
  · exact capped_le _
  · exact Nat.zero_le _

theorem secured_le_cap (h : Holder) (c : Creditor) : c.secured h ≤ privilegeCap :=
  privilegedSwiss_le_cap h c

private theorem sum_map_capped_le (xs : List CHF) :
    sumCHF (xs.map capped) ≤ xs.length * privilegeCap := by
  induction xs with
  | nil => simp [sumCHF]
  | cons x xs ih =>
    simp only [sumCHF, List.map_cons, List.foldr_cons, List.length_cons] at *
    have := capped_le x
    rw [Nat.succ_mul]; omega

/-- Over all pots, a creditor's privilege is at most the cap times the number
of pots: one for the Swiss offices, one per foreign office, one per pension
foundation. -/
theorem privileged_le (h : Holder) (c : Creditor) :
    c.privileged h ≤ (1 + c.foreignPots.length + c.pensionPots.length) * privilegeCap := by
  have h1 := privilegedSwiss_le_cap h c
  have h2 := sum_map_capped_le c.foreignPots
  have h3 := sum_map_capped_le c.pensionPots
  unfold Creditor.privileged Creditor.privilegedForeign Creditor.privilegedPension at *
  rw [Nat.add_mul, Nat.add_mul, Nat.one_mul]
  split <;> omega

/-- Deposits with a person under Art. 1b, or with an unlicensed taker, are not
privileged at all. -/
theorem not_privileged_unless_bank (h : Holder) (c : Creditor) (hb : h ≠ .licensedBank) :
    c.privileged h = 0 := by
  have : (h == .licensedBank) = false := by cases h <;> simp_all
  simp [Creditor.privileged, Creditor.privilegedSwiss, Creditor.privilegedForeign,
    Creditor.privilegedPension, Creditor.privilegedHere, this]

/-- **No netting** (Art. 42b Abs. 2 BankV, Art. 37b Abs. 1 BankG): what the
depositor owes the bank never reduces the privilege. -/
theorem privileged_ignores_debts (h : Holder) (c : Creditor) (d : CHF) :
    ({ c with debtsToBank := d } : Creditor).privileged h = c.privileged h := rfl

private theorem sumCHF_append (a b : List CHF) : sumCHF (a ++ b) = sumCHF a + sumCHF b := by
  induction a with
  | nil => simp [sumCHF]
  | cons x xs ih => simp only [sumCHF, List.cons_append, List.foldr_cons] at *; omega

/-- **Monotonicity**: a further balance never lowers the privilege. -/
theorem privileged_mono (h : Holder) (c : Creditor) (more : List CHF) :
    c.privileged h ≤ ({ c with swissBalances := c.swissBalances ++ more } : Creditor).privileged h := by
  unfold Creditor.privileged Creditor.privilegedSwiss Creditor.privilegedForeign
    Creditor.privilegedPension Creditor.privilegedHere capped
  simp only [sumCHF_append]
  split <;> omega

/-- The cover of Art. 37a Abs. 6 always exceeds the privileged deposits. -/
theorem cover_ge_privileged (x : CHF) : x ≤ domesticCoverRequired x := by
  unfold domesticCoverRequired rateOfCeil; omega

/-! ## Consequences: payouts -/

/-- A payout never exceeds the claim. -/
theorem proRata_le_claim (a t c : CHF) : proRata a t c ≤ c := by
  unfold proRata
  split
  · exact Nat.le_refl _
  · rename_i h
    exact Nat.div_le_of_le_mul (by rw [Nat.mul_comm t c]; exact Nat.mul_le_mul_left c (by omega))

/-- If the means suffice, every claim is paid in full. -/
theorem proRata_full (a t c : CHF) (h : t ≤ a) : proRata a t c = c := by simp [proRata, h]

/-- **Payouts are monotone in the means available**: more liquid assets never
reduce anyone's payout. -/
theorem proRata_mono_available (a a' t c : CHF) (ha : a ≤ a') :
    proRata a t c ≤ proRata a' t c := by
  unfold proRata
  by_cases h1 : t ≤ a
  · have : t ≤ a' := Nat.le_trans h1 ha
    simp [h1, this]
  · by_cases h2 : t ≤ a'
    · simp only [h1, h2, ite_true, ite_false]
      exact proRata_le_claim a t c |> fun h => by simpa [proRata, h1] using h
    · simp only [h1, h2, ite_false]
      exact Nat.div_le_div_right (Nat.mul_le_mul_left c ha)

/-- **Payouts are monotone in the claim**: a larger claim never receives less. -/
theorem proRata_mono_claim (a t c c' : CHF) (hc : c ≤ c') : proRata a t c ≤ proRata a t c' := by
  unfold proRata
  split
  · exact hc
  · exact Nat.div_le_div_right (Nat.mul_le_mul_right a hc)

private theorem div_add_div_le (x y t : Nat) : x / t + y / t ≤ (x + y) / t := by
  rcases Nat.eq_zero_or_pos t with ht | ht
  · subst ht; simp
  · rw [Nat.le_div_iff_mul_le ht, Nat.add_mul]
    have := Nat.div_mul_le_self x t
    have := Nat.div_mul_le_self y t
    omega

private theorem sum_scaled_le (cs : List CHF) (a t : CHF) :
    sumCHF (cs.map fun c => c * a / t) ≤ sumCHF cs * a / t := by
  induction cs with
  | nil => simp [sumCHF]
  | cons x xs ih =>
    simp only [sumCHF, List.map_cons, List.foldr_cons] at *
    calc x * a / t + (xs.map fun c => c * a / t).foldr (· + ·) 0
        ≤ x * a / t + xs.foldr (· + ·) 0 * a / t := Nat.add_le_add_left ih _
      _ ≤ (x * a + xs.foldr (· + ·) 0 * a) / t := div_add_div_le _ _ _
      _ = (x + xs.foldr (· + ·) 0) * a / t := by rw [Nat.add_mul]

/-- **The payouts never exceed the means available**, whether paid in full or
pro rata. -/
theorem payouts_le_available (available : CHF) (claims : List CHF) :
    sumCHF (payouts available claims) ≤ available := by
  unfold payouts proRata
  by_cases h : sumCHF claims ≤ available
  · simp [h]
  · simp only [h, ite_false]
    have hpos : 0 < sumCHF claims := by omega
    calc sumCHF (claims.map fun c => c * available / sumCHF claims)
        ≤ sumCHF claims * available / sumCHF claims := sum_scaled_le _ _ _
      _ = available := by rw [Nat.mul_comm]; exact Nat.mul_div_cancel _ hpos

/-! ## Consequences: the deposit insurance -/

/-- The system commitment is never below 6 billion francs, nor below 1,6
percent of the secured deposits. -/
theorem systemContribution_bounds (s : CHF) :
    6000000000 ≤ systemContribution s ∧ atLeastRate (systemContribution s) s 160 := by
  unfold systemContribution
  refine ⟨Nat.le_max_right _ _, ?_⟩
  rw [atLeastRate_iff_rateOfCeil_le]
  exact Nat.le_max_left _ _

/-- More secured deposits never lower the system commitment. -/
theorem systemContribution_mono (s s' : CHF) (h : s ≤ s') :
    systemContribution s ≤ systemContribution s' := by
  unfold systemContribution rateOfCeil
  have : (160 * s + 9999) / 10000 ≤ (160 * s' + 9999) / 10000 :=
    Nat.div_le_div_right (by omega)
  omega

/-- **The floor binds up to 375 billion francs** of secured deposits: up to
there the commitment is exactly 6 billion; one franc more and the 1,6 percent
takes over. -/
theorem floor_binds_iff (s : CHF) : systemContribution s = 6000000000 ↔ s ≤ 375000000000 := by
  unfold systemContribution rateOfCeil
  constructor <;> intro h <;> omega

/-- The collateral of Art. 37h Abs. 3 Bst. c is half the obligation: never
more than the obligation, and twice it covers the obligation. -/
theorem collateral_half (x : CHF) :
    collateralRequired x ≤ x + 1 ∧ x ≤ 2 * collateralRequired x := by
  unfold collateralRequired; omega

/-! ## Worked cases (invented parties) -/

/-- Client X holds 70 000 and 50 000 francs at Swiss offices of Bank A, and
owes it a mortgage of 400 000: 100 000 privileged, the mortgage not netted. -/
def clientX : Creditor := { kind := .ordinary, swissBalances := [70000, 50000], debtsToBank := 400000 }

#guard clientX.privileged .licensedBank == 100000

-- Client X also has 30 000 at a foreign office of Bank A and 80 000 through
-- one pillar-3a foundation: 210 000 privileged, of which 100 000 secured.
#guard ({ clientX with foreignPots := [30000], pensionPots := [80000] } : Creditor).privileged
    .licensedBank == 210000
#guard ({ clientX with foreignPots := [30000], pensionPots := [80000] } : Creditor).secured
    .licensedBank == 100000

-- Clients Y and Z share a joint account of 300 000: one privilege of 100 000
-- for the pair (Art. 37a Abs. 4 BankG, Art. 42c Abs. 3 BankV) …
#guard ({ kind := .jointHolders, swissBalances := [300000] } : Creditor).privileged
    .licensedBank == 100000
-- … whereas two separate accounts of 150 000 each give 200 000.
#guard 2 * ({ kind := .ordinary, swissBalances := [150000] } : Creditor).privileged
    .licensedBank == 200000

-- Company B, a person under Art. 1b BankG: nothing is privileged.
#guard clientX.privileged .fintech == 0

-- An insurer's deposit at Bank A is not privileged (Art. 42c Abs. 2 Bst. b BankV).
#guard ({ kind := .insurer, swissBalances := [50000] } : Creditor).privileged .licensedBank == 0

-- Bank A fails with 150 000 of liquid assets and claims of 100 000, 100 000
-- and 50 000: three fifths each.
#guard payouts 150000 [100000, 100000, 50000] == [60000, 60000, 30000]

-- With 900 billion francs of secured deposits the system commits 14,4 billion.
#guard systemContribution 900000000000 == 14400000000
#guard systemContribution 100000000000 == 6000000000

/-- Every provision formalized in this module is in force in the generated
structures of the BankG and the BankV. -/
theorem depositProtection_provisions_in_force :
    Gen.BankG.act.allInForce
      [("1b", "4/d"), ("37a", "1"), ("37a", "3"), ("37a", "4"), ("37a", "5"), ("37a", "6"),
       ("37a", "7"), ("37b", "1/a"), ("37b", "1/b"), ("37b", "2"), ("37h", "1"),
       ("37h", "3/a"), ("37h", "3/b"), ("37h", "3/c/1"), ("37h", "3/c/2"), ("37h", "5"),
       ("37i", "2"), ("37j", "3"), ("37j", "4")] = true ∧
    Gen.BankV.act.allInForce
      [("42a", "1/a"), ("42a", "1/b"), ("42a", "3"), ("42b", "1"), ("42b", "2"),
       ("42c", "2/a"), ("42c", "2/b"), ("42c", "2/c"), ("42c", "2/d"), ("42c", "2/e"),
       ("42c", "2/f"), ("42c", "3"), ("42c", "4"), ("42d", "2"), ("42f", ""), ("42h", "2"),
       ("42i", "2"), ("44", "2")] = true := by
  constructor <;> decide +kernel

/-! ## From 1 January 2027: determining the balances (Art. 42b BankV)

The BankV of 1 January 2027 rewrites Art. 42b. The amount is fixed at the
time of the protective measure or the bankruptcy, interest owed by the
depositor, fees and the withholding tax now reduce each balance, and the bar on
netting covers every other claim of the bank. -/

/-- One account holding a privileged deposit, at the time of the protective
measure or the bankruptcy.

**Art. 42b Abs. 1 BankV (version of 1 January 2027).** «Die Höhe des
privilegierten Betrags wird bestimmt, indem für die privilegierten Einlagen die
einzelnen Saldi im Zeitpunkt der Anordnung einer Schutzmassnahme nach Artikel 26
Absatz 1 Buchstaben e–h BankG oder des Bankenkonkurses ermittelt und diese Saldi
addiert werden. Für die Ermittlung der Saldi werden die Soll- und Habenzinsen
und die Gebühren berücksichtigt und eine allfällige Verrechnungssteuer
abgezogen.» -/
structure Balance2027 where
  /-- The booked balance, before interest and fees. -/
  booked : CHF
  /-- Interest in favour of the depositor (*Habenzinsen*). -/
  creditInterest : CHF := 0
  /-- Interest owed by the depositor on this account (*Sollzinsen*). -/
  debitInterest : CHF := 0
  fees : CHF := 0
  /-- The withholding tax on the credit interest, if any. -/
  withholdingTax : CHF := 0
  deriving Repr

/-- The balance of one account. Reading adopted [BankV Art. 42b Abs. 2]: an account that ends overdrawn
counts as zero. Its debit may not reduce the other balances, by Abs. 2:
«Hypotheken, Darlehen, in anderen Konti vorliegende Überzüge und andere
Forderungen zugunsten der Bank dürfen nicht verrechnet werden». -/
def Balance2027.saldo (b : Balance2027) : CHF :=
  b.booked + b.creditInterest - b.debitInterest - b.fees - b.withholdingTax

/-- The privileged amount at Swiss offices from 1 January 2027. -/
def privilegedSwiss2027 (h : Holder) (kind : DepositorKind) (bs : List Balance2027) : CHF :=
  if h == .licensedBank && kind.eligible then capped (sumCHF (bs.map Balance2027.saldo)) else 0

private theorem sumCHF_map_le {α : Type} (f g : α → CHF) (hfg : ∀ x, f x ≤ g x) :
    ∀ l : List α, sumCHF (l.map f) ≤ sumCHF (l.map g)
  | [] => Nat.le_refl _
  | x :: xs => by
    have := sumCHF_map_le f g hfg xs
    have := hfg x
    simp only [sumCHF, List.map_cons, List.foldr_cons] at *
    omega

/-- **Never more than before.** For the same accounts, the amount of 2027 is at
most the amount under the version in force, which adds the accrued interest in
the depositor's favour and nothing else. -/
theorem privilegedSwiss2027_le (h : Holder) (k : DepositorKind) (bs : List Balance2027) :
    privilegedSwiss2027 h k bs ≤
      ({ kind := k, swissBalances := bs.map (fun b => b.booked + b.creditInterest) } : Creditor).privilegedSwiss h := by
  have hs := sumCHF_map_le Balance2027.saldo (fun b => b.booked + b.creditInterest)
    (fun b => by unfold Balance2027.saldo; omega) bs
  unfold privilegedSwiss2027 Creditor.privilegedSwiss Creditor.privilegedHere capped
  dsimp only
  split <;> omega

/-- **No netting, from 2027 too**: a further account, even an overdrawn one,
never lowers the privileged amount. -/
theorem privilegedSwiss2027_mono (h : Holder) (k : DepositorKind) (bs more : List Balance2027) :
    privilegedSwiss2027 h k bs ≤ privilegedSwiss2027 h k (bs ++ more) := by
  unfold privilegedSwiss2027 capped
  simp only [List.map_append, sumCHF_append]
  split <;> omega

-- 99 000 francs booked with 1 000 francs of interest: 100 000 under the version
-- in force. From 2027 the withholding tax of 35 percent on the interest, 350
-- francs, is deducted: 99 650.
#guard ({ kind := .ordinary, swissBalances := [99000 + 1000] } : Creditor).privilegedSwiss
    .licensedBank == 100000
#guard privilegedSwiss2027 .licensedBank .ordinary
    [{ booked := 99000, creditInterest := 1000, withholdingTax := 350 }] == 99650
-- An account overdrawn by fees and debit interest counts as zero; it does not
-- reduce the 60 000 on the other account.
#guard privilegedSwiss2027 .licensedBank .ordinary
    [{ booked := 60000 }, { booked := 100, debitInterest := 400, fees := 50 }] == 60000

/-- The provisions of 2027 formalized here are in force in the generated
structure of the BankV of 1 January 2027. -/
theorem depositProtection_provisions_2027 :
    Gen.Upcoming2027.BankV.act.allInForce [("42b", "1"), ("42b", "2")] = true := by
  decide +kernel

end SwissLaw.BankG
