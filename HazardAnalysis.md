# Hazard analysis: what this project misses, and how checks of the law go wrong

In December 2026 an independent project,
[swiss-law-audit](https://github.com/mancap314/swiss-law-audit), published 666
defects in Swiss federal and cantonal law. Eleven of them lie in the 37 acts
this project covers. Comparing the two showed defects we miss, and a failure
mode of theirs that our own tools share in part. This document records both,
names the underlying hazards, and lists the controls that exist and those
still missing.

The hazards are general: they apply to any tool that extracts facts from
statute texts and then checks them, ours included. The comparison only made
them visible.

## 1. The comparison

Each of the eleven findings was checked against the Fedlex XML in our cache
(German, French, Italian).

| Their finding | Verdict | Our result |
|---|---|---|
| FINIV Art. 90 cites BankG Art. 24, which is repealed | correct | found (cross-act fault `FINIV:90`) |
| BankV Art. 64: German and French cite Art. 124a, Italian «articolo 124» | correct | **missed** |
| KreV-FINMA Art. 50: German cites Art. 57, French «art. 56» | correct | **missed** |
| FINMA-PersV Art. 32: German cites Art. 30, French «art. 31» | correct | **missed** |
| FINMAG Art. 20 (German): «die Gemeinden Gemeinden» | correct | **missed** |
| BankV Art. 45 (Italian): «banca banca» | correct | **missed** |
| BankV Art. 48 (French): «la la» | correct | **missed** |
| KKV Art. 104 (Italian): «può può» | correct | **missed** |
| GwV-FINMA Art. 40 cites «Art. 29 KAG», which does not exist | **wrong**: Abs. 3 cites GwV-FINMA's own Art. 28 («Voraussetzungen») and Art. 29 («Modalitäten des Beizugs») | correctly not reported |
| SR 725.116.2 Art. 41 cites BV Art. 36bis and 36ter, which do not exist | probably **misclassified**: the act is of 1985 and almost certainly cites the Constitution of 1874, in which both articles existed. It is an outdated reference, not a reference to a non-existent article | outside our scope (the citing act is not one of ours) |

So we found 1 of the 8 correct findings in our acts. The 7 we missed fall into
two kinds: a cited article number that differs between language versions (3),
and a doubled word (4, one of them in the German text, in our own
`sources/`). The one wrong finding of theirs is a citation attributed to the
wrong act.

## 2. Why we missed them

### H1. The language versions were compared only by their structure

`tools/compare.py` compares the article and subdivision **designations** of the
French and Italian XML with the German ones. If the same articles and
paragraphs exist in all three, the versions count as agreeing. The citation
parser (`tools/generate.py`) reads only German. A French paragraph that cites
«art. 56» where the German cites «Artikel 57» has the same structure in both
versions, so nothing differs that we compare.

The assumption behind it, that same structure means same content, was never
written down, and so never tested. The three versions are equally binding
(Art. 14 Publikationsgesetz), which is why the project compared them at all.
But the comparison stopped at the cheapest proxy.

*The general hazard:* a proxy check (structure) standing in for the property
that matters (content), without the gap being stated.

### H2. Our mechanical checks look only for what we listed

`tools/findings.py` (`mechanical`) searches for a list of outdated terms, for
transitional deadlines that have passed, and for gaps in the numbering. Every
one of these began as a defect someone had already seen. No check looks at the
text without knowing what to look for, and a doubled word belongs to no list.

Their pipeline began from the opposite end: generic defect classes run over
everything (doubled words, impossible dates, numbers that differ between
languages). That catches errors nobody anticipated, at the cost of more false
positives.

*The general hazard:* enumerated checks find only enumerated defects. Recall is
bounded by the imagination of whoever wrote the list.

### H3. The source text is treated as the ground truth, never as a subject

The quote checker (`tools/check_quotes.py`) asks whether our quotations occur in
the source. A doubled word in the source passes, because we copy it faithfully.
The pipeline verifies at length that *we* are faithful to the text. Except for
citations and numbering, it never asks whether the text is well formed.

FINMAG Art. 20 is a clear case. The doubled word is in
`sources/SR-956.1-FINMAG-de-20250401.txt`, a file the project fetched,
normalized, hashed and listed in its manifest. No step of the pipeline read the
words themselves.

*The general hazard:* the strongest controls point inward, at our faithfulness
to the source, and leave the source itself unchecked.

### H4. Close reading follows formalization

The modules are where the text is read closely: their quotations are chosen
word by word, and «reading adopted» notes record the ambiguities. FINMAG Art. 20
(tax exemption), BankV Art. 45 and 48, KKV Art. 104 and FINMA-PersV Art. 32 are
not formalized, so they were read only by the mechanical checks.

The new findings of December 2026 (ROADMAP items 121–124) show the same pattern
from the other side. All four are in provisions that were just being
formalized.

*The general hazard:* scrutiny goes where the modelling goes. Provisions
outside the models receive only the weakest checks, and the coverage figures
do not show this.

### H5. Only the German text is in the repository

`sources/` holds German texts only, within a 10 MB budget. The French and
Italian XML is in the untracked cache, and is read only by `compare.py`. A
check that needs French or Italian words has nothing in `sources/` to run on.

*The general hazard:* storage decisions shape which checks feel natural to
write.

### H6. Our verification measures precision and regressions, not recall

The project has many controls:
* the audit of axioms;
* golden numbers;
* mutation tests;
* the independent recount;
* the date check against Python;
* test vectors;
* second readings, which withdrew or corrected findings.

Every one of them asks whether what we *report* is right, or whether it has
changed. None asks what we *fail to report*. Until this comparison we had no
measure of recall at all. An independent corpus of defects is the only way to
get one, and this was the first.

*The general hazard:* a verification culture that is strict about false
positives and blind to false negatives produces confident, incomplete results.

## 3. Why they made the mistakes they made

### M1. Attribution by proximity

GwV-FINMA Art. 40 Abs. 3 reads: «… so müssen sie die Voraussetzungen nach
Artikel 28 Absatz 3 und die Modalitäten nach Artikel 29 Absatz 2 nicht
einhalten.» The article's heading and Abs. 1 mention
«KAG-Investmentgesellschaften». A parser that gives a citation without its own
act the nearest act name it can find will take «KAG» out of that compound
word.

The drafting convention is the reverse. A citation without an act name refers
to the citing act itself. Our generator applies it: the citation resolves to
GwV-FINMA Art. 28 and 29, both of which exist.

*The general hazard:* heuristics that resolve an ambiguity by proximity, where
the text has a rule.

### M2. Every later check inherited the error (common-mode failure)

The wrong attribution was made once, at extraction. Everything after it
confirmed it:
* the live URL check (the KAG page exists);
* the status check (KAG Art. 29 is repealed or absent);
* the Lean theorem (`by decide` on a record that already says
  «nonexistent»);
* the precision audit.

Four layers of verification are no more reliable than the step they all
depend on. Their README says that Lean does not verify the parsing, which is
true. But a reader who sees «666 / 666 theorems» will still take the
theorems as evidence about the findings.

*The general hazard:* checks that share an input share its errors. Adding more
of them raises confidence without raising reliability.

### M3. The reviewer saw the same evidence the parser produced

Their precision audit was done by a language model on the stored finding. For
GwV-FINMA Art. 40 the stored quotation is the truncated
«…Subdelegatare nur dann beiziehen, wenn sie die Voraussetzungen nach Artikel
28 Absatz 1 oder 2 …». It shows the citation without the words that settle
which act it belongs to. A reviewer given only the extractor's evidence can
check that evidence for consistency, but cannot check it against the text.

*The general hazard:* a review that is not independent of the extraction, and
evidence that is cut where the decision lies.

### M4. Dated references read as current ones

A law of 1985 that cites «Artikel 36ter der Bundesverfassung» cites the
Constitution of 1874. Read against the Constitution of 1999, the article does
not exist. The finding is real in a sense: an in-force text points at a
repealed constitution. But its class is wrong, and its explanation («never
existed») is false.

Our generator has the distinction: `en.HISTORICAL` («in der Fassung vom …»),
and `earlierAct` for names of earlier acts. The document checker reports
«names an earlier act» separately.

*The general hazard:* a reference is resolved against the wrong version of its
target, because the date it speaks from is ignored.

### M5. A class whose precision is low because its definition is wide

Their largest class, references to a repealed act (315 findings), was audited
at 64 %. We do not know which of their findings failed. The likely causes are
the ones our parser had to handle:
* historical and amending references;
* references in transitional provisions;
* references to an act that was replaced under the same name.

A class that mixes these with genuine defects inherits the precision of the
mixture.

## 4. Our own hazards of the same shapes

The analysis applies to this project as well.

| Hazard | Where it lives here | Existing control | Gap |
|---|---|---|---|
| M1 attribution by proximity | `tools/check_document.py` (`ABBREV_AFTER`, `PREFIX_ACT`, `NEXT_PREFIX`) | It abstains: a citation without an adjacent act is reported «without an act». A probe of the GwV-FINMA wording and of «GwG-konforme Abklärungen» gave 4 of 4 abstentions, none misattributed. We hit the hazard before («Art. 15 BEHG» once went to a GwG named later in the sentence) and fixed it | No test with compound words in the self-test example |
| M2 common mode | The citation theorems check citations against structures generated from the same XML by the same parser | `tools/recount.py` recounts articles independently; second readings | Citations are not resolved by a second, independent parser. The built consolidations of 2029 are checked by the tools that built them |
| M3 non-independent review | Modules, readings adopted, findings: written and reviewed in the same sessions | Quotations checked mechanically; theorems checked by the kernel | The *readings* are not reviewed independently (ROADMAP 179, 180, 190) |
| M4 wrong version | Citations resolved against today's version | `earlierAct`, historical detection, versions of 2027 and 2029 | Documents are checked against today's law, not the law of their own date (ROADMAP 155) |
| H1 proxy checks | Language comparison | — | No comparison of cited numbers, amounts or modal verbs between languages |
| H2 enumerated checks | `findings.py` | — | No generic text checks |
| H3 source unchecked | `sources/` | — | — |
| H4 scrutiny follows modelling | Findings concentrate in formalized provisions | — | Coverage figures do not say which provisions were read closely |
| H6 no recall measure | All verification | — | No benchmark of known defects |

## 5. Controls to add

1. **Citations compared across languages.** Parse the cited article numbers in
   French («art. 56 al. 2») and Italian («articolo 124 capoverso 1») and compare
   them with the German, paragraph by paragraph. This would have found the three
   missed divergences.
2. **Amounts, percentages and dates compared across languages** (ROADMAP 127).
3. **Modal verbs compared across languages** (können / pouvoir / potere against
   müssen / devoir / dovere): flags for a second reading, not findings.
4. **Generic text checks over all three languages:**
   - doubled words (with an exception list for legitimate repetitions such as
     «die die» used as article and relative pronoun);
   - impossible dates;
   - unbalanced brackets and quotation marks.
   These run on everything, not only on what is formalized.
5. **A recall benchmark** (`data/benchmark/`). Every confirmed defect from any
   outside source becomes a test case that the pipeline must report. The seven
   missed here are the first cases. The GwV-FINMA case goes in as a negative
   case: one that must *not* be reported.
6. **A second, independent citation resolver** for the internal and
   cross-act citations, written from the text and not from the generator's
   tokens, compared with the generator like `recount.py`.
7. **Compound words in the document checker's self-test**
   («KAG-Investmentgesellschaften», «GwG-konform»), so that abstention is a
   tested property.
8. **Evidence that includes the deciding words.** A finding's excerpt must
   contain the citation together with the words that fix its act, not a cut
   window.
9. **A statement of scrutiny per provision:**
   - formalized and quoted;
   - read for a finding;
   - only mechanically checked.
   It goes into the coverage figures, so that «covered» is not read as «read».
10. **Independent review of the readings adopted** (ROADMAP 179, 180, 190),
    with the reviewer given the source text, not the module's summary of it.

## 6. Lessons

- Each project found what its method could see. Depth found ambiguities in the
  provisions it formalized. Breadth found defects in texts nobody had read.
  Neither method measures what it misses.
- A layered verification adds reliability only where the layers are
  independent. Counting theorems or checks says nothing about independence.
- A tool that abstains when unsure makes fewer errors than one that guesses
  from nearby words, but reports less. The choice should be explicit and
  tested.
- Outside results are the cheapest test of recall. Each one should become a
  permanent test case, not a one-time comparison.
