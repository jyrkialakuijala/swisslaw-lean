# Hazard analysis: what two efforts on the same law teach each other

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
   doubled words. Unbalanced brackets and quotation marks are still to do.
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
   register lists 58 readings adopted in 27 modules. Each has a review field,
   and all 58 say «not reviewed». Filling that field is the work of a reader
   who did not write the module.

## 7. In short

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
