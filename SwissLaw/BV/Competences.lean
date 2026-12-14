import SwissLaw.Gen.BV
import SwissLaw.Gen.Upcoming2029.BV

/-!
# Zuständigkeiten — Art. 54–135 BV

The competences of the Confederation (ROADMAP 3): for every article of the
chapter «Zuständigkeiten», the kind of competence it confers and the words that
decide it, quoted from the text and checked against it.

The Constitution does not name kinds of competence; they are read from the
wording. Art. 42–53 (the general relations between the Confederation and the
cantons) are not in the table: they allocate nothing by subject. Art. 3 and 42
Abs. 1 set the rule the table rests on: the cantons hold every competence the
Constitution does not give to the Confederation.
-/

namespace SwissLaw.BV.Competences

/-- The kind of competence an article confers, read from its wording. -/
inductive Kind
  /-- «… ist Sache des Bundes» for a whole field, not only its legislation. -/
  | exclusive
  /-- «Die Gesetzgebung über … ist Sache des Bundes». -/
  | legislation
  /-- «Der Bund erlässt Vorschriften über …», «kann Vorschriften erlassen». -/
  | rules
  /-- The Confederation legislates only if the cantons fail to agree:
  «so erlässt der Bund die notwendigen Vorschriften» (Art. 62, 67a). -/
  | subsidiaryRules
  /-- «Der Bund legt Grundsätze … fest»: a framework. -/
  | principles
  /-- «fördert», «unterstützt», «kann … unterstützen». -/
  | support
  /-- A task with the means left open: «trifft Massnahmen», «sorgt für». -/
  | measures
  /-- A power to levy a tax or a charge: «kann … erheben». -/
  | tax
  /-- The article leaves the field to the cantons. -/
  | cantonal
  /-- «Bund und Kantone …»: a task of both, each within its competences. -/
  | joint
  /-- The article lays down a rule itself and allocates no competence. -/
  | direct
  deriving DecidableEq, Repr

/-- One article of the chapter: its number, the paragraph holding the deciding
words (`""` for an article without paragraphs), its kind and those words. -/
structure Entry where
  art : String
  path : String
  kind : Kind
  words : String
  deriving DecidableEq, Repr

/-- **Art. 54–135 BV**, article by article. -/
def table : List Entry := [
  ⟨"54", "1", .exclusive, "«Die auswärtigen Angelegenheiten sind Sache des Bundes»"⟩,
  ⟨"55", "1", .direct, "«Die Kantone wirken an der Vorbereitung aussenpolitischer Entscheide mit»"⟩,
  ⟨"56", "1", .cantonal, "«Die Kantone können in ihren Zuständigkeitsbereichen mit dem Ausland Verträge schliessen»"⟩,
  ⟨"57", "1", .joint, "«Bund und Kantone sorgen im Rahmen ihrer Zuständigkeiten für die Sicherheit»"⟩,
  ⟨"58", "3", .exclusive, "«Der Einsatz der Armee ist Sache des Bundes»"⟩,
  ⟨"59", "4", .rules, "«Der Bund erlässt Vorschriften über den angemessenen Ersatz des»"⟩,
  ⟨"60", "1", .exclusive, "«Ausbildung und Ausrüstung der Armee sind Sache des Bundes»"⟩,
  ⟨"61", "1", .legislation, "«Die Gesetzgebung über den zivilen Schutz von Personen und Gütern vor den Auswirkungen bewaffneter Konflikte ist Sache des Bundes»"⟩,
  ⟨"61a", "1", .joint, "«Bund und Kantone sorgen gemeinsam im Rahmen ihrer Zuständigkeiten für eine»"⟩,
  ⟨"62", "4", .subsidiaryRules, "«so erlässt der Bund die notwendigen Vorschriften»"⟩,
  ⟨"63", "1", .rules, "«Der Bund erlässt Vorschriften über die Berufsbildung»"⟩,
  ⟨"63a", "3", .joint, "«Bund und Kantone sorgen gemeinsam für die Koordination»"⟩,
  ⟨"64", "1", .support, "«Der Bund fördert die wissenschaftliche»"⟩,
  ⟨"64a", "1", .principles, "«Der Bund legt Grundsätze über die Weiterbildung fest»"⟩,
  ⟨"65", "1", .measures, "«Der Bund erhebt die notwendigen statistischen Daten»"⟩,
  ⟨"66", "1", .support, "«Er kann die interkantonale Harmonisierung der Ausbildungsbeiträge fördern»"⟩,
  ⟨"67", "2", .support, "«Der Bund kann in Ergänzung zu kantonalen Massnahmen die ausserschulische Arbeit mit Kindern und Jugendlichen unterstützen»"⟩,
  ⟨"67a", "2", .subsidiaryRules, "«so erlässt der Bund die notwendigen Vorschriften»"⟩,
  ⟨"68", "1", .support, "«Der Bund fördert den Sport»"⟩,
  ⟨"69", "2", .support, "«Der Bund kann kulturelle Bestrebungen von gesamtschweizerischem Interesse unterstützen sowie Kunst und Musik»"⟩,
  ⟨"70", "4", .support, "«Der Bund unterstützt die mehrsprachigen Kantone»"⟩,
  ⟨"71", "1", .support, "«Der Bund kann die Schweizer Filmproduktion und die Filmkultur fördern»"⟩,
  ⟨"72", "1", .cantonal, "«sind die Kantone zuständig»"⟩,
  ⟨"73", "", .joint, "«Bund und Kantone streben ein auf Dauer ausgewogenes Verhältnis zwischen der»"⟩,
  ⟨"74", "1", .rules, "«Der Bund erlässt Vorschriften über den Schutz des Menschen und seiner»"⟩,
  ⟨"75", "1", .principles, "«Der Bund legt Grundsätze der Raumplanung fest»"⟩,
  ⟨"75a", "1", .exclusive, "«Die Landesvermessung ist Sache des Bundes»"⟩,
  ⟨"75b", "1", .direct, "«Der Anteil von Zweitwohnungen am Gesamtbestand der Wohneinheiten»"⟩,
  ⟨"76", "1", .measures, "«Der Bund sorgt im Rahmen seiner Zuständigkeiten für die haushälterische»"⟩,
  ⟨"77", "2", .principles, "«Er legt Grundsätze über den Schutz des Waldes fest»"⟩,
  ⟨"78", "1", .cantonal, "«sind die Kantone zuständig»"⟩,
  ⟨"79", "", .principles, "«Der Bund legt Grundsätze fest»"⟩,
  ⟨"80", "1", .rules, "«Der Bund erlässt Vorschriften über den Schutz der Tiere»"⟩,
  ⟨"81", "", .support, "«öffentliche Werke errichten und betreiben oder ihre Errichtung unterstützen»"⟩,
  ⟨"81a", "1", .joint, "«Bund und Kantone sorgen für ein ausreichendes Angebot an öffentlichem Verkehr»"⟩,
  ⟨"82", "1", .rules, "«Der Bund erlässt Vorschriften über den Strassenverkehr»"⟩,
  ⟨"83", "1", .joint, "«Bund und Kantone sorgen für eine ausreichende Strasseninfrastruktur in allen»"⟩,
  ⟨"84", "1", .direct, "«Der Bund schützt das Alpengebiet vor den negativen Auswirkungen des Transitverkehrs»"⟩,
  ⟨"85", "1", .tax, "«Der Bund kann auf dem Schwerverkehr eine leistungs- oder verbrauchsabhängige Abgabe erheben»"⟩,
  ⟨"85a", "", .tax, "«Der Bund erhebt eine Abgabe für die Benützung der Nationalstrassen»"⟩,
  ⟨"86", "1", .direct, "«Die Nationalstrassen sowie die Beiträge an Massnahmen zur Verbesserung der Verkehrsinfrastruktur»"⟩,
  ⟨"87", "", .legislation, "«Die Gesetzgebung über den Eisenbahnverkehr, die Seilbahnen, die Schifffahrt sowie über die Luft- und Raumfahrt ist Sache des Bundes»"⟩,
  ⟨"87a", "1", .direct, "«Der Bund trägt die Hauptlast der Finanzierung der Eisenbahninfrastruktur»"⟩,
  ⟨"87b", "", .direct, "«im Zusammenhang mit dem Luftverkehr»"⟩,
  ⟨"88", "1", .principles, "«Der Bund legt Grundsätze über Fuss-, Wander- und Velowegnetze fest»"⟩,
  ⟨"89", "2", .principles, "«Der Bund legt Grundsätze fest»"⟩,
  ⟨"90", "", .legislation, "«Die Gesetzgebung auf dem Gebiet der Kernenergie ist Sache des Bundes»"⟩,
  ⟨"91", "1", .rules, "«Der Bund erlässt Vorschriften über den Transport und die Lieferung»"⟩,
  ⟨"92", "1", .exclusive, "«Das Post- und Fernmeldewesen ist Sache des Bundes»"⟩,
  ⟨"93", "1", .legislation, "«Die Gesetzgebung über Radio und Fernsehen sowie über andere Formen der öffentlichen fernmeldetechnischen Verbreitung von Darbietungen und Informationen ist Sache des Bundes»"⟩,
  ⟨"94", "1", .joint, "«Bund und Kantone halten sich an den Grundsatz der Wirtschaftsfreiheit»"⟩,
  ⟨"95", "1", .rules, "«Der Bund kann Vorschriften erlassen über die Ausübung der»"⟩,
  ⟨"96", "1", .rules, "«Der Bund erlässt Vorschriften gegen volkswirtschaftlich oder sozial»"⟩,
  ⟨"97", "1", .measures, "«Der Bund trifft Massnahmen zum Schutz der Konsumentinnen»"⟩,
  ⟨"98", "1", .rules, "«Der Bund erlässt Vorschriften über das Banken- und Börsenwesen»"⟩,
  ⟨"99", "1", .exclusive, "«Das Geld- und Währungswesen ist Sache des Bundes»"⟩,
  ⟨"100", "1", .measures, "«Der Bund trifft Massnahmen für eine ausgeglichene»"⟩,
  ⟨"101", "1", .measures, "«Der Bund wahrt die Interessen der schweizerischen Wirtschaft im Ausland»"⟩,
  ⟨"102", "1", .measures, "«Er trifft vorsorgliche Massnahmen»"⟩,
  ⟨"103", "", .support, "«Der Bund kann wirtschaftlich bedrohte Landesgegenden unterstützen sowie Wirtschaftszweige und»"⟩,
  ⟨"104", "1", .measures, "«Der Bund sorgt dafür»"⟩,
  ⟨"104a", "", .measures, "«schafft der Bund Voraussetzungen für»"⟩,
  ⟨"105", "", .legislation, "«Die Gesetzgebung über Herstellung, Einfuhr, Reinigung und Verkauf gebrannter Wasser ist Sache des Bundes»"⟩,
  ⟨"106", "1", .rules, "«Der Bund erlässt Vorschriften über die Geldspiele»"⟩,
  ⟨"107", "1", .rules, "«Der Bund erlässt Vorschriften gegen den Missbrauch von Waffen»"⟩,
  ⟨"108", "1", .support, "«Der Bund fördert den Wohnungsbau»"⟩,
  ⟨"109", "1", .rules, "«Der Bund erlässt Vorschriften gegen Missbräuche im Mietwesen»"⟩,
  ⟨"110", "1", .rules, "«Der Bund kann Vorschriften erlassen über»"⟩,
  ⟨"111", "1", .measures, "«Der Bund trifft Massnahmen für eine ausreichende Alters‑»"⟩,
  ⟨"112", "1", .rules, "«Der Bund erlässt Vorschriften über die Alters‑»"⟩,
  ⟨"112a", "1", .joint, "«Bund und Kantone richten Ergänzungsleistungen aus an Personen»"⟩,
  ⟨"112b", "1", .support, "«Der Bund fördert die Eingliederung Invalider»"⟩,
  ⟨"112c", "2", .support, "«Der Bund unterstützt gesamtschweizerische»"⟩,
  ⟨"113", "1", .rules, "«Der Bund erlässt Vorschriften über die berufliche Vorsorge»"⟩,
  ⟨"114", "1", .rules, "«Der Bund erlässt Vorschriften über die Arbeitslosenversicherung»"⟩,
  ⟨"115", "", .cantonal, "«von ihrem Wohnkanton unterstützt»"⟩,
  ⟨"116", "1", .support, "«Er kann Massnahmen zum Schutz der Familie unterstützen»"⟩,
  ⟨"117", "1", .rules, "«Der Bund erlässt Vorschriften über die Kranken- und die Unfallversicherung»"⟩,
  ⟨"117a", "2", .rules, "«Der Bund erlässt Vorschriften über»"⟩,
  ⟨"117b", "1", .joint, "«Bund und Kantone anerkennen und fördern die Pflege als wichtigen Bestandteil»"⟩,
  ⟨"118", "1", .measures, "«Der Bund trifft im Rahmen seiner Zuständigkeiten Massnahmen zum Schutz der Gesundheit»"⟩,
  ⟨"118a", "", .joint, "«Bund und Kantone sorgen im Rahmen ihrer Zuständigkeiten für die»"⟩,
  ⟨"118b", "1", .rules, "«Der Bund erlässt Vorschriften über die Forschung am Menschen»"⟩,
  ⟨"119", "2", .rules, "«Der Bund erlässt Vorschriften über den Umgang mit menschlichem Keim- und»"⟩,
  ⟨"119a", "1", .rules, "«Der Bund erlässt Vorschriften auf dem Gebiet der Transplantation von Organen»"⟩,
  ⟨"120", "2", .rules, "«Der Bund erlässt Vorschriften über den Umgang mit Keim- und Erbgut von»"⟩,
  ⟨"121", "1", .legislation, "«Die Gesetzgebung über die Ein- und Ausreise, den Aufenthalt und die Niederlassung von Ausländerinnen und Ausländern sowie über die Gewährung von Asyl ist Sache des Bundes»"⟩,
  ⟨"121a", "1", .direct, "«Die Schweiz steuert die Zuwanderung von Ausländerinnen und Ausländern eigenständig»"⟩,
  ⟨"122", "1", .legislation, "«Die Gesetzgebung auf dem Gebiet des Zivilrechts und des Zivilprozessrechts ist Sache des Bundes»"⟩,
  ⟨"123", "1", .legislation, "«Die Gesetzgebung auf dem Gebiet des Strafrechts und des Strafprozessrechts ist Sache des Bundes»"⟩,
  ⟨"123a", "1", .direct, "«Sexual- oder Gewaltstraftäter»"⟩,
  ⟨"123b", "", .direct, "«Die Verfolgung sexueller oder pornografischer Straftaten an Kindern vor der Pubertät»"⟩,
  ⟨"123c", "", .direct, "«Personen, die verurteilt werden, weil sie die sexuelle Unversehrtheit eines Kindes»"⟩,
  ⟨"124", "", .joint, "«Bund und Kantone sorgen dafür»"⟩,
  ⟨"125", "", .legislation, "«Die Gesetzgebung über das Messwesen ist Sache des Bundes»"⟩,
  ⟨"126", "1", .direct, "«Der Bund hält seine Ausgaben und Einnahmen auf Dauer im Gleichgewicht»"⟩,
  ⟨"127", "3", .measures, "«Der Bund trifft die erforderlichen Massnahmen»"⟩,
  ⟨"128", "1", .tax, "«Der Bund kann eine direkte Steuer erheben»"⟩,
  ⟨"129", "1", .principles, "«Der Bund legt Grundsätze fest»"⟩,
  ⟨"129a", "1", .rules, "«Der Bund kann für grosse Unternehmensgruppen Vorschriften»"⟩,
  ⟨"130", "1", .tax, "«Der Bund kann auf Lieferungen von Gegenständen und auf Dienstleistungen einschliesslich Eigenverbrauch sowie auf Einfuhren eine Mehrwertsteuer»"⟩,
  ⟨"131", "1", .tax, "«Der Bund kann besondere Verbrauchssteuern erheben»"⟩,
  ⟨"132", "1", .tax, "«Der Bund kann auf Wertpapieren, auf Quittungen von Versicherungsprämien und auf anderen Urkunden des Handelsverkehrs eine Stempelsteuer erheben»"⟩,
  ⟨"133", "", .legislation, "«Die Gesetzgebung über Zölle und andere Abgaben auf dem grenzüberschreitenden Warenverkehr ist Sache des Bundes»"⟩,
  ⟨"134", "", .direct, "«dürfen die Kantone und Gemeinden nicht mit gleichartigen Steuern belasten»"⟩,
  ⟨"135", "1", .rules, "«Der Bund erlässt Vorschriften über einen angemessenen Finanz- und»"⟩
]

/-- The articles from `first` up to `last` of the BV, in order. -/
def span (first last : String) : List String :=
  let ids := SwissLaw.Gen.BV.act.articles.map (·.id)
  (ids.dropWhile (· != first)).takeWhile (· != last)

/-- The table is the chapter: every article from Art. 54 up to Art. 136, in the
order of the BV, once. A new article breaks this until it is classified. -/
theorem table_is_the_chapter : table.map (·.art) = span "54" "136" := by
  decide +kernel

/-- The kind of the competence of article `a`. -/
def kindOf (a : String) : Option Kind := (table.find? (·.art == a)).map (·.kind)

/-- **Art. 98 BV.** «Der Bund erlässt Vorschriften über das Banken- und
Börsenwesen». -/
example : kindOf "98" = some .rules := by decide
/-- **Art. 99 BV.** «Das Geld- und Währungswesen ist Sache des Bundes». -/
example : kindOf "99" = some .exclusive := by decide

/-- Whether the cantons may still legislate in the field of an article, once
federal law has been enacted there (`federalLaw`) or before. `none` where the
wording does not settle it.

Reading adopted [BV Art. 3] (the usual doctrine on the effect of federal competences): an
exclusive competence excludes the cantons from the start; a competence to
legislate, comprehensive or subsidiary, excludes them only as far as federal
law has been enacted; a framework leaves them the rest once the principles are
set; a power to support leaves their own competence untouched; an article
leaving the field to the cantons leaves it to them. -/
def cantonsMayLegislate (k : Kind) (federalLaw : Bool) : Option Bool :=
  match k with
  | .exclusive => some false
  | .legislation | .rules | .subsidiaryRules => some !federalLaw
  | .principles | .support | .cantonal => some true
  | .measures | .tax | .joint | .direct => none

/-- Banking: before a federal law, the cantons could; after, they cannot. -/
example : (kindOf "98").bind (cantonsMayLegislate · true) = some false := by decide
example : (kindOf "98").bind (cantonsMayLegislate · false) = some true := by decide

/-- How many articles of each kind. -/
def count (k : Kind) : Nat := (table.filter (·.kind == k)).length

theorem counts :
    [count .exclusive, count .legislation, count .rules, count .subsidiaryRules,
     count .principles, count .support, count .measures, count .tax, count .cantonal,
     count .joint, count .direct] = [6, 10, 24, 2, 7, 13, 11, 6, 4, 11, 12] := by
  decide

/-- Every provision cited in this module is in force. -/
theorem competences_provisions_in_force :
    SwissLaw.Gen.BV.act.allInForce
      [("54", "1"), ("55", "1"), ("56", "1"), ("57", "1"), ("58", "3"), ("59", "4"), ("60", "1"), ("61", "1"), ("61a", "1"), ("62", "4"), ("63", "1"), ("63a", "3"), ("64", "1"), ("64a", "1"), ("65", "1"), ("66", "1"), ("67", "2"), ("67a", "2"), ("68", "1"), ("69", "2"), ("70", "4"), ("71", "1"), ("72", "1"), ("73", ""), ("74", "1"), ("75", "1"), ("75a", "1"), ("75b", "1"), ("76", "1"), ("77", "2"), ("78", "1"), ("79", ""), ("80", "1"), ("81", ""), ("81a", "1"), ("82", "1"), ("83", "1"), ("84", "1"), ("85", "1"), ("85a", ""), ("86", "1"), ("87", ""), ("87a", "1"), ("87b", ""), ("88", "1"), ("89", "2"), ("90", ""), ("91", "1"), ("92", "1"), ("93", "1"), ("94", "1"), ("95", "1"), ("96", "1"), ("97", "1"), ("98", "1"), ("99", "1"), ("100", "1"), ("101", "1"), ("102", "1"), ("103", ""), ("104", "1"), ("104a", ""), ("105", ""), ("106", "1"), ("107", "1"), ("108", "1"), ("109", "1"), ("110", "1"), ("111", "1"), ("112", "1"), ("112a", "1"), ("112b", "1"), ("112c", "2"), ("113", "1"), ("114", "1"), ("115", ""), ("116", "1"), ("117", "1"), ("117a", "2"), ("117b", "1"), ("118", "1"), ("118a", ""), ("118b", "1"), ("119", "2"), ("119a", "1"), ("120", "2"), ("121", "1"), ("121a", "1"), ("122", "1"), ("123", "1"), ("123a", "1"), ("123b", ""), ("123c", ""), ("124", ""), ("125", ""), ("126", "1"), ("127", "3"), ("128", "1"), ("129", "1"), ("129a", "1"), ("130", "1"), ("131", "1"), ("132", "1"), ("133", ""), ("134", ""), ("135", "1")] = true := by
  decide +kernel

/-! ## From 1 January 2029: Art. 127 Abs. 2bis (AS 2026 212)

The BV of 1 January 2029 changes one article, Art. 127 (principles of taxation), by
a new paragraph. **Art. 127 Abs. 2bis BV (version of 1 January 2029).** «Die Kantone
können bei Liegenschaftssteuern auf überwiegend selbstgenutzten Zweitliegenschaften
in den Schranken der Bundesgesetzgebung von den Grundsätzen nach Absatz 2 abweichen,
sofern der Mietwert von selbstgenutzten Zweitliegenschaften vom Bund und von den
Kantonen nicht besteuert wird.»

Effect on this table: none. The deciding words of Art. 127, in Abs. 3, are
unchanged, and so is its kind (`measures`). Abs. 2bis gives the cantons a power
within a federal frame, under a condition; it allocates nothing to the
Confederation. No other formalized provision cites Art. 127. -/

/-- The facts Abs. 2bis turns on. -/
structure SecondHome where
  /-- «überwiegend selbstgenutzt». -/
  mainlyOwnUse : Bool
  /-- The tax is a «Liegenschaftssteuer». -/
  propertyTax : Bool
  /-- The rental value of such homes is taxed by the Confederation, by the canton. -/
  rentalValueTaxedFederal : Bool
  rentalValueTaxedCantonal : Bool
  deriving DecidableEq, Repr

/-- **Art. 127 Abs. 2bis BV (2029).** May the canton depart from the principles of
Abs. 2 (universality, equality, ability to pay) for this tax? `false` under the
text in force, which has no such paragraph. -/
def mayDeviate (year2029 : Bool) (h : SecondHome) : Bool :=
  year2029 && h.mainlyOwnUse && h.propertyTax && !h.rentalValueTaxedFederal && !h.rentalValueTaxedCantonal

/-- If either the Confederation or the canton taxes the rental value, Abs. 2 applies
in full, in 2029 as today. -/
theorem no_deviation_while_rental_value_taxed (y : Bool) (h : SecondHome)
    (ht : h.rentalValueTaxedFederal = true ∨ h.rentalValueTaxedCantonal = true) :
    mayDeviate y h = false := by
  unfold mayDeviate; rcases ht with ht | ht <;> simp [ht]

theorem none_before_2029 (h : SecondHome) : mayDeviate false h = false := rfl

/-- The table of kinds holds in 2029 unchanged: Art. 127 keeps its deciding words in
Abs. 3, and Abs. 2bis is there. -/
theorem competences_2029 :
    SwissLaw.Gen.Upcoming2029.BV.act.allInForce [("127", "2bis"), ("127", "3")] = true := by
  decide +kernel

theorem art127_kind_2029 : kindOf "127" = some .measures := by decide

end SwissLaw.BV.Competences
