# Hazard analysis: what several efforts on the same law teach each other

In December 2026 another project,
[swiss-law-audit](https://github.com/mancap314/swiss-law-audit), set out to find
defects in Swiss law. It began from Fedlex, as this project does, and used Lean
4, as this project does. Then it went the other way. It read all federal law
and all 26 cantons, about 846 000 articles, looking for a few kinds of defect
everywhere. This project reads 37 acts and tries to understand a few hundred
provisions thoroughly.

Eleven of its findings lie in our 37 acts. Seven of them are correct, and we
had not found them. One finding of theirs we had found as well. One we can show
to be wrong, and one is right in substance but filed under the wrong name.
This document is about what such an encounter teaches. It is not a score.

## 1. One text, two ways of reading it

There are two ways to come to know a text. You can walk its whole length and
look at every stone, or you can stay in one place and dig. The first sees much
and understands little of each thing it sees. The second understands deeply and
sees little. Neither is the wrong way to read. Each lights up what the other
leaves in shadow.

The other project walked. It noticed:

- that FINMAG Art. 20 exempts FINMA from taxes levied by «die Gemeinden
  Gemeinden»;
- that the Italian BankV Art. 64 cites «articolo 124» where the German and
  French cite Art. 124a;
- that the French KreV-FINMA Art. 50 and FINMA-PersV Art. 32 each cite an
  article one away from the German.

These are small things, but they are in binding text, and nobody had seen
them.

This project dug. Where it formalizes, it finds things a walker cannot:

- ambiguities in what a rate applies to;
- a line missing from a table of outflow classes;
- two paragraphs of one article that name the same annex in two different
  ways.

All four findings of this kind from December 2026 are in provisions that were
being formalized at the time (ROADMAP items 121–124).

Each project found exactly what its way of reading could find. That is not a
weakness of either. It is the reason to have both.

## 2. What we learned about ourselves

An outside result is a mirror, and the reflection is useful only if we are
willing to look into it. Here is what it showed.

**We had mistaken a likeness for an identity.** Our language check confirms
that the German, French and Italian versions have the same articles and
paragraphs, and we read that as agreement. But two texts can have the same
shape and say different things. The three versions are equally binding
(Art. 14 Publikationsgesetz), and that was why we compared them at all. We
stopped at the shape because the shape was easy to compare.

**We looked for what we already knew to look for.** Our text checks search
for outdated terms, passed deadlines and gaps in the numbering. Each began as
a defect someone had once seen. A list of known errors is a fine thing to
have, but it is not a way of finding unknown ones. The other project began
from general classes of error and ran them over everything, and it found what
no list of ours contained.

**We trusted the text more than we examined it.** Our strongest controls ask
whether we are faithful to the source: every quotation is checked word for
word against it. A doubled word in the source passes, because we copy it
faithfully. We had been careful about our own fidelity and had not thought to
examine the source. Respect for a text includes reading it critically.

**Our attention followed our models.** The provisions we formalize are read
slowly and with doubts written down. The rest of each act passes only through
mechanical checks, and our coverage figures do not show the difference. All
seven missed defects lie in provisions nobody here had reason to read
closely.

**We had measured how often we are right, never how much we miss.** The
project has a strict verification culture:

- axioms are audited and mutations are caught;
- dates are checked against an independent calendar;
- golden numbers guard against regressions;
- second readings withdraw findings that do not hold.

All of this asks whether what we say is true. None of it asks what we have
left unsaid, and that question cannot be answered from the inside. It takes
another reader. This comparison was our first measure of what we miss, and
it came to us as a gift.

## 3. What their one mistake teaches about any reader

GwV-FINMA Art. 40 Abs. 3 releases fund management companies, under certain
conditions, from meeting «die Voraussetzungen nach Artikel 28 Absatz 3 und die
Modalitäten nach Artikel 29 Absatz 2». The other project read this as a citation of the
KAG, because the article speaks of «KAG-Investmentgesellschaften», and it
reported that Art. 29 KAG does not exist. The citation is to GwV-FINMA's own
Art. 28 and 29. By the drafting convention, an article number without an act
name points to the act in which it stands.

The mistake is instructive because it is natural. A reader who is unsure
reaches for the nearest clue, and here the nearest clue was part of a
compound word. Our own document checker made the same kind of mistake in an
earlier version: it gave «Art. 15 BEHG» to a GwG named later in the sentence.
We learned then to abstain when the text does not settle the question, and a
test against the GwV-FINMA wording shows that the checker now abstains. The
lesson came to both projects, only at different times.

What happened next teaches more. After the wrong attribution, every further
step agreed with it:

- the official URL resolved;
- the cited article was indeed not in force in the KAG;
- the Lean theorem was proved;
- the reviewer confirmed it.

Four confirmations, all resting on one reading. Agreement means a great deal
when the witnesses are independent, and very little when they all heard the
story from the same source. The question to ask of any verification is not
how many checks there are, but how many independent ones.

The same project read a law of 1985 that cites «Artikel 36ter der
Bundesverfassung». It reported that this article does not exist, and in the
Constitution of 1999 it does not. But a law of 1985 speaks from 1985, and the
Constitution it cites is almost certainly that of 1874, in which Art. 36ter
existed. The finding is real, because an in-force text still points to a
repealed constitution. Only its name is wrong. Every reference has a date it
speaks from, and a reader must place it there before judging it.

## 4. Several efforts at the same task

There is a habit of treating two projects on one subject as rivals, where one
must be better and the other is redundant. The comparison suggests a happier
view.

**Independent efforts measure each other.** No project can count its own
blind spots. Two projects that differ in method can each count some of the
other's, and the overlap between their findings estimates what both have
missed. Here the overlap was a single finding. That tells us how much of the
law neither project has yet read with care, and the honest answer is: most of
it.

**Disagreement is the most informative result.** Where both projects agree,
we learn little we did not know. Where one reports a defect and the other does
not, someone is wrong, and finding out who teaches one of us something. The
GwV-FINMA case taught a lesson about attribution, and the doubled words taught
one about scope.

**Methods can be borrowed without being adopted.** This project does not need
to become a corpus scanner, and the other need not become a formalization.
But a generic check for doubled words costs us an afternoon. So does a
comparison of cited numbers across languages. In return, the other project
could adopt our rule that an article cited without an act belongs to the act
it stands in.

**Every confirmed result is a test case for everyone.** A defect found by
anyone, once confirmed, can be kept as a case that every later tool must
report. A false positive, once understood, can be kept as a case that no tool
may report. A shared set of such cases would let every effort on Swiss law
measure what it misses, and not only what it gets wrong.

**Plurality is not waste.** The law is read by courts, authorities, scholars,
lawyers and citizens, each with their own purpose, and its meaning is settled
among them. Machine readings of the law will be trustworthy in the same way:
not because any one of them is perfect, but because several, made
differently, can be held against each other.

## 5. What we will do

These follow from the lessons above and are concrete enough to be done.

1. **Compare what the language versions cite, not only their structure.**
   Parse the cited article numbers in French and Italian and compare them,
   paragraph by paragraph, with the German. Do the same for amounts,
   percentages and dates (ROADMAP 127), and flag modal verbs that differ
   (können and pouvoir against müssen and devoir) for a second reading.
2. **Read the source text as well as our quotations of it.** Add general
   checks over all three languages, run on every provision, not only on the
   formalized ones:
   - doubled words, with exceptions for legitimate repetitions such as
     «die die»;
   - impossible dates;
   - unbalanced brackets and quotation marks.
3. **Keep a benchmark of what must be found** (`data/benchmark/`). The seven
   defects found here are the first cases that the pipeline must report. The
   GwV-FINMA citation is the first case that it must not report. Every outside
   result that is confirmed joins it.
4. **Add an independent witness.** Write a second citation resolver that works
   from the text, not from the generator's tokens, and compare the two as
   `recount.py` does for articles.
5. **Make abstention a tested property.** Add compound words
   («KAG-Investmentgesellschaften», «GwG-konform») to the document checker's
   self-test.
6. **Show evidence whole.** A finding's excerpt should include the words that
   decide it, not a window that stops short of them.
7. **Say how closely each provision was read:**
   - formalized and quoted;
   - read for a finding;
   - checked only mechanically.
   «Covered» should not be taken to mean «read».
8. **Have the readings we adopt reviewed by someone working from the source
   text** (ROADMAP 179, 180, 190).

## 6. What we did

What the actions became, and what they found when they were tried. The
ROADMAP has the same list, item by item, under «Design changes from the hazard
analysis».

1. **Content across languages** (`tools/textchecks.py`). The cited article
   numbers, percentages and sums in francs are compared, subdivision by
   subdivision, between the German version and each of the others. Where each
   version has a number the other lacks, that is a finding. Where only one side
   has a number, that is a flag for a second look (`results/language-checks.csv`,
   129 flags), because the sentences are often just built differently. The
   check found the three known citation divergences and **four new ones**:
   - ERV Art. 73 Bst. b (French: 39 for 40);
   - KAG Art. 118 (French: 125 for 126);
   - FINIV Art. 34 Abs. 1 Bst. d (French: 20 for 24);
   - FinfraV-FINMA Art. 30 (Italian: 151 for 152).

   The comparison of modal verbs was tried and dropped. Of 60 flags, none of
   the ten we read was real: können and pouvoir do not line up word for word,
   so the sentences must be aligned before that check can mean anything.
2. **General checks of the text.** Doubled words and impossible dates now run
   over every provision in all three languages. They found the four known
   doubled words. Hyphens left from line breaks and split participles now run
   over the German articles and annexes, in force and from 2027, and each
   form is compared with the official PDF: 28 hyphens and one split word, 5
   of them in the print too, 13 written whole there (so the XML is wrong), 8
   at a line end of the print, 3 not located. Abbreviations used before
   the provision that introduces them run over the German articles and
   ingresses: three, each in a provision a later amendment wrote (LiqV
   Art. 9 Abs. 1bis «BankV», FINIG Art. 32 «SICAV», FinfraV Art. 58g «OR»). Unbalanced
   brackets and quotation marks are still to do.
3. **Benchmark** (`data/benchmark/cases.json`, `tools/check_benchmark.py`, in
   CI). It holds 12 cases to report and 4 to stay silent on, among them «dem
   dem» and «en en», which the languages allow. The record before these
   changes met 5 of the 16 cases (1 of the 12 to report); it now meets all 16.
4. **Independent witness** (`tools/recite.py`). It reads the internal citations
   from the rendered text with its own patterns and agrees with the generator
   on 732 of 854 citing articles. Building it already paid off:
   - its first versions misread «Art. 37gter» as Art. 37g and lost lists that
     go on after a paragraph;
   - the generator had assigned «die Grundsätze nach den Artikeln 7 und 8» in
     GwV-FINMA Art. 5 Abs. 1 to the GwG, because the introduction names
     «des GwG und dieser Verordnung». It now treats an introduction that also
     names the act itself as not deciding. That moved exactly that one
     citation.

   The remaining differences are listed for reading, not counted as faults.
5. **Abstention.** The document checker's invented example now contains
   «KAG-Investmentgesellschaften», «GwG-konforme» and «der Weisung zum KAG».
   The checker assigns none of the three citations to an act, and the
   self-test holds it to that.
6. **Evidence whole.** The new findings quote the deciding words in their
   summaries. Older excerpts have not yet been reviewed for this.
7. **Scrutiny per provision** (`results/counts.json`, `scrutiny`). Of the
   13 748 subdivisions in force:
   - 853 are formalized;
   - 3 were read for a finding;
   - 12 892 were only checked mechanically.

   The last number is the honest description of most of the law here.
8. **Readings** (`tools/readings.py`, `docs/data/readings.json`, in CI). The
   register lists 100 readings adopted in 58 modules. Each names in brackets
   the provision whose wording it interprets, and each is also a finding of
   ambiguity in the record. Each has a review field, and all 100 say «not
   reviewed». Filling that field is the work of a reader who did not write the
   module.

## 7. A third reader: lean-ch-law

A few days later a third project appeared,
[lean-ch-law](https://github.com/swissspidy/lean-ch-law). Like the second, it
audits rather than models. It reads the 2 129 federal acts in force in German,
French and Italian. By its own account it certifies in Lean that 52 035
citations resolve and that 507 structural faults are what it says they are. It uses the same Lean, no
Mathlib, the same licence and the same Fedlex sources. About thirty of its
findings fall in our 37 acts. Most agree with ours, including the cited
articles that the language versions swap, which we had only just learned to see.

Agreement of this kind is pleasant but tells us little. The disagreements
taught us something.

### Hazards it revealed

Each is stated with its cause, as in section 2, and with the control that
answers it.

1. **A number can match while its meaning flips.**
   - What we missed: KKV Art. 122b holds the organs to «höchstens jedoch 20
     Millionen Franken»; the Italian says «ma almeno 20 milioni di franchi».
     Our check of amounts saw 20 million on both sides and was content.
   - Cause: we compared whether a number was there, not what the text does
     with it.
   - Control: the bound of an amount is now compared across languages
     (`tools/textchecks.py`). The benchmark holds the case, together with an
     Italian «minimo fino al 50 per cento» that must stay silent, because the
     nearest word bounds from above.
2. **«The texts differ» is not «the law is wrong».**
   - Three of our findings each say something true, at a strength they do not
     have:
     - KreV-FINMA Art. 50: the German cites «Artikel 57», the French «art. 56,
       al. 2, let. a». Both lead to the SA-CCR. The citations differ; the
       meaning does not.
     - GwG Art. 12 in Italian: the text of Bst. bbis is there, under a broken
       label. That is a defect of markup, not of the law.
     - GwV Art. 1 Bst. ater Ziff. 2: it cites a paragraph that is not in the GwG
       in force. The other project calls this no error, on the ground that the
       paragraph has been adopted but is not yet in force. We cannot check that
       ground from our sources.
   - Cause: our families say what kind of thing a finding is about, but not
     what follows from it.
   - Control: grade findings by consequence (ROADMAP 315), and tell markup from
     text (311).
3. **Our prose drifted from our data.**
   - The record said `1/ater/2`; the README, written by hand, said «Art. 1a
     Abs. 2». Every check ran on the record; none ran on the prose.
   - Control: every site named in the README is checked against the record
     (ROADMAP 314).
4. **The edge of the corpus looked like safety.**
   - Citations into acts we do not hold (OR, NBG, VAG) are counted as
     external and then go unchecked. The other project found BankG Art. 12
     Abs. 3 citing OR provisions that no longer exist. «We do not hold that
     act» had quietly become «nothing is wrong there».
   - Control: check those citations against the SR index (309), and state the
     number of unchecked targets next to every count of checked ones.
5. **The one-paragraph article.**
   - We report that FINMAG Art. 59 and 61 cite «Artikel 58 Absatz 1» and
     «Absatz 2» of an article that has had a single paragraph since 2018. The
     other project does not; its resolver seems to accept a numbered paragraph
     in an article without numbered paragraphs. That is an inference, not a
     tested fact.
   - The case is a classic edge for any resolver, so it is now a benchmark
     case, and it would belong in a benchmark shared between projects.
6. **Known defects counted again.**
   - Fedlex footnotes some defects itself («Siehe heute …»). The other project
     marks such findings as known; we count them like any other.
   - Control: ROADMAP 310.
7. **Readers who were trained alike.**
   - The other project says that its reviews were made by a language model,
     not by a lawyer. Two readers agree as evidence only to the degree that they
     are independent. Readers built with the same tools and the same habits
     share blind spots, and their agreement is weaker evidence than it looks.
   - Control: send the disagreements, and the readings adopted, to a reader of
     another kind first (ROADMAP 308).

### What a third reader teaches

- **With two readers, a disagreement is a stalemate; with three, it is a
  question.** A third reader does not settle a question by majority. The text
  settles it. What the third reader does is pose the question sharply, at an
  exact article, in an exact language.
- **Agreement is cheap and disagreement is precious.** Thirty findings
  agreed; three disagreements produced every change recorded here. A
  comparison is worth what its disagreements are worth, so they should be
  sought out rather than smoothed over.
- **A finding is a claim, and a claim has a strength.** «These two texts
  differ», «this citation is wrong» and «the law means something else in
  Italian» are different claims. A record that cannot say which one it makes
  will overstate some and understate others.
- **Patterns can find meaning, and meaning needs patterns.** KKV Art. 122b is
  a defect of meaning, yet a pattern over words found it. This project models
  meaning, yet it missed it, because its models cover other provisions. Depth
  and breadth need each other, and here the breadth found something of
  meaning.
- **What is written by hand drifts.** Everything checked by machine stayed
  right; the one error was in a sentence a person (or a model) wrote. Prose
  that states facts should be generated from the record, or checked against
  it.
- **Credit is part of the method.** The benchmark cases name the project that
  found them. Done this way, the next project inherits all the earlier ones'
  experience, and nobody has to rediscover the same edges.

### Test cases it gave

All are in `data/benchmark/cases.json` and run in CI:

| Case | Expect | Why |
|---|---|---|
| KKV Art. 122b, Italian bound | report | «höchstens jedoch» against «ma almeno» (found by lean-ch-law) |
| FinfraV Art. 13 Abs. 1bis, Italian | silent | «minimo fino al 50 per cento» bounds from above |
| FINMAG Art. 59 Abs. 1 → Art. 58 Abs. 1 | report | a paragraph cited in an article that has only one |
| GwV Art. 1 Bst. ater Ziff. 2 → GwG Art. 2 Abs. 3quater | report | not in the GwG in force; the other project rates it differently |

### New approaches for building such a system

- **Treat other projects as test oracles.** Keep a benchmark shared between
  projects, keyed by SR number, article, path and language. Give it graded
  verdicts: differs, wrong citation, wrong meaning, markup, known (ROADMAP 313).
- **Calibrate the second reading.** Plant false findings that must be
  rejected, and estimate the share of defects that is missed from a blind
  random sample of articles, as the other project does (312).
- **Generate the prose, or check it.** Any sentence that states a fact about a
  provision should come from the record, or be tested against it (314).
- **Account for the boundary.** Say how many citations lead outside what is
  checked, and check them against the SR index at least (309).
- **Grade by consequence** (315), and **diversify the readers**: disagreements
  go first to a reader unlike those that produced them (308).

## 8. Lessons from other legal systems

The list [legal-formalization-resources](https://github.com/legalese/legal-formalization-resources)
collects formalizations of law in many countries and many languages: Catala,
L4, Blawx, OpenFisca, LegalRuleML, Mlang, about fifty Lean projects and more.
It opens with a warning that applies to us. A hundred files of computable
definitions beside sixty thousand that are not computable is not «formalized
law». What follows was read from those projects' own papers and pages; where
it is our inference, it says so.

### Hazards others have met

1. **Faithful code, wrong law.** Catala's authors found that a widely used
   open implementation of French family benefits had missed an exception for
   single-child families overseas. They found it only because they compared
   that implementation with their own. Two implementations that differ are
   what reveals such an omission. A formalization checked only against itself
   cannot reveal it. *Control:* differential tests against an implementation
   written by someone else (ROADMAP 167, 183).
2. **Unnoticed programming choices.** A study of French housing benefits
   classifies the choices that developers make without saying so:
   imprecision, simplification and making things invisible. Our register of
   readings adopted is the answer, but only if rounding and truncation are
   entered in it as well (181, 325). Several of our calculators round «up, the
   cautious direction»; that is a reading, and it should be listed as one.
3. **The specification gap.** In one administration, lawyers wrote a
   specification in prose and programmers coded from it, «often never
   referring back to the original statute text». Our verbatim quotations close
   this gap for the words. They do not close it for the structure: a module can
   quote every paragraph and still combine the paragraphs wrongly.
4. **A lawyer's review is a weak check by itself.** In Catala's user study, a
   ≤ was planted as a ≥. Of seven law graduates ready to certify the code, two
   saw it. Review by a lawyer needs targeted questions («is this bound
   inclusive?»), not a general request for approval.
5. **A proof is not fidelity.** One Lean project on US law found that 362 of
   1 516 faults found by reading did not hold on the text. The list's own
   guide puts it in one sentence: a proof shows that the rules as written have
   the flaw, not that they were written correctly. This is our «formalized
   versus scrutinized» distinction (section 6), seen from the other side.
6. **Interpretations with no authority become authoritative.** Studies of
   rule systems used in production note that those who encode the rules may
   lack the authority to decide what the law means, yet their encodings come to
   be treated as if they had it. A reading adopted here is not an
   interpretation with any authority, and the README must say so where
   calculators are offered.
7. **Disclosure.** Some defects in financial-market law can be exploited.
   Several projects on the list follow a disclosure practice: tell the
   drafting office first, and publish an exploitable gap only after it is
   closed. We had no such policy (ROADMAP 324).

### Approaches worth adopting

- **Exceptions as a structure, conflicts as findings.** Catala labels each rule
  and arranges its exceptions as a tree; when two exceptions apply at once, the
  program stops with a conflict, which signals «either programmer error, or a
  fatal flaw in the law». In Lean that stop becomes a proof obligation: a
  theorem that no two exceptions apply together. Where the theorem fails, the
  counterexample is a finding (ROADMAP 316).
- **One provision, one rule, side by side.** Catala sets the code directly
  under the paragraph it implements. We quote the paragraph inside the code;
  an isomorphism report would list the quoted subdivisions that have no
  definition, and the definitions that quote nothing (317).
- **Dated parameters with a reference each.** OpenFisca and GETTSIM give every
  parameter value a date and a legal reference. Our phase-ins (Art. 148e ERV,
  the output floor) are such tables. A single table of all of them would make
  them testable and reusable (63, 318).
- **The time a law is in force and the time it applies to facts.** These
  differ under transitional provisions. Each calculator should say which of
  the two it takes (319).
- **Expected values written from the text.** In L4 commons the expected test
  values are written by hand from the statute, never copied from the program's
  output. In OpenFisca every formula is tested at its boundary values
  (320).
- **Ratchets.** Some projects keep files of known gaps that fail the build
  both when a new gap appears and when a fixed one is not removed (321).
- **Explanations.** Catala's interpreter, L4 and Blawx all say which provision
  decided an answer. A trace through our calculators would do the same
  (210, 236).
- **Open texture as a type.** LegalLean gives vague and discretionary terms
  their own types, so that a human determination is never mistaken for a
  computed one. Our *assessment* inputs do this informally. Typed, they could
  be counted next to the scrutiny figures (322).
- **Several readings computed.** One project computes a single conflict under
  sixteen readings. Where we adopt a reading, the alternative could be computed
  too, to show whether the choice matters for the case at hand (180).
- **Questions from a seat.** L4 commons asks the questions from where a person
  stands: may I, must I, how much. For this project the seats are a bank, a
  client and FINMA (323).

### What this teaches

- **What can be formalized is narrower than what is written, and should be
  said.** Catala aims at texts that are «algorithms in disguise». The capital
  rules of the ERV are such texts; «Treu und Glauben» is not. Saying which is
  which is part of the result, not a confession.
- **The lawyer in the loop is the largest gap.** Catala pairs a programmer with
  a lawyer from the first day. L4 commons requires a human sign-off that no
  agent may give. Here none of the readings adopted has yet been reviewed by
  a lawyer. No amount of machine checking replaces that review. Machine
  checking can only make the review cheaper and better aimed.
- **In Switzerland, isomorphism has three sides.** The German, French and
  Italian texts are equally binding. A rule must therefore be faithful to three
  texts that do not always agree, as KKV Art. 122b shows. LegalRuleML's N:M
  links between text and rules come closest to modelling this.

## 9. In short

- Each way of reading finds what it can see. Depth and breadth are partners,
  not alternatives.
- Faithfulness to a text and scrutiny of it are different virtues, and both
  are needed.
- Checks agree reliably only when they are independent. The count of checks
  does not show that; their sources do.
- Abstaining is a form of honesty, and it should be designed and tested
  rather than left to chance.
- A second project on the same subject is the only instrument that measures
  what the first has missed. It deserves gratitude, and its confirmed findings
  deserve a permanent place in our tests.
- A third reader turns a stalemate into a question for the text. Agreement is
  cheap; disagreement is where the learning is.
- A finding should say how strong a claim it makes: that two texts differ is
  not that the law is wrong.
- What is written by hand drifts from what is checked by machine; prose that
  states facts should be generated or tested.
- A proof shows that the rules as written have a property, not that they were
  written faithfully. Fidelity needs a second implementation, a second
  language and, in the end, a lawyer.
