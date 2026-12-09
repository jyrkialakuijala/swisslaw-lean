# SwissLaw — Swiss federal law in Lean 4

A formalization of Swiss federal law as executable definitions and proved
theorems. It starts with the Federal Constitution (BV, SR 101).

## Building

```
lake build
```

Needs only the Lean toolchain named in `lean-toolchain` (installed through
[elan](https://github.com/leanprover/elan)); there are no dependencies, not
even Mathlib.

## Conventions

- **Source text.** The German version is cited, article by article, in the doc
  comment of the definition that formalizes it («…» marks verbatim text).
  The text used is in `sources/`, taken from Fedlex.
- **Names** are English; cantons use their official two-letter codes.
- **One provision, one definition.** A rule is a `def` returning a `Prop` with
  a `Decidable` instance (so it can be both proved about and evaluated), or a
  plain function. What follows from the rules is a `theorem`.
- **Legal assessments are inputs.** Whether an initiative respects unity of
  subject matter, or an act has a constitutional basis, is a field the caller
  fills in; the model computes what follows.
- **Interpretive choices are flagged** in the doc comment of the definition
  that makes them (search for "read as" and "Reading adopted").
- **Half cantonal votes** are counted in units of one half, so 23
  Standesstimmen are `46`.
- **Time limits** include the last day; a period in months ends on the
  same-numbered day, or the last day of a shorter month.

## Scope & Limitations

This Lean formalization is designed to verify the **structural integrity**,
**internal cross-references**, and **explicit logical or mathematical rules**
encoded in the statutory model.

It is a formal verification tool, not a legal reasoning engine. Specifically,
it does not account for:

* **Judicial interpretation** and discretionary judgment
* **Statutory ambiguity** or open-textured legal standards, such as good faith
  (*Treu und Glauben*, Art. 2 ZGB), "important reasons" (*wichtige Gründe*) or
  proportionality, whose concrete meaning comes from case law
* **Factual disputes** and evidentiary weighing
* **Case law and judicial gap-filling** (*Lückenfüllung*). Switzerland has no
  binding precedent, but rulings of the Federal Supreme Court (BGE) are
  followed in practice, and Art. 1 Abs. 2–3 ZGB directs the judge to fill gaps
  in the law by the rule they would make as legislator, guided by established
  doctrine and case law. Where a definition here adopts one reading of a
  provision, its doc comment says so.

## Coverage

Federal Constitution, version in force since 3 March 2024.

| Module | Provisions |
| --- | --- |
| `SwissLaw.Basic` | calendar dates and time limits (no statute) |
| `SwissLaw.BV.Cantons` | Art. 1, 142 Abs. 4, 150 Abs. 1–2 |
| `SwissLaw.BV.PoliticalRights` | Art. 136, 143, 144 Abs. 1, 145, 175 Abs. 3 |
| `SwissLaw.BV.Majorities` | Art. 142 |
| `SwissLaw.BV.Assembly` | Art. 148 Abs. 2, 149, 150, 151 Abs. 2, 156 Abs. 2, 157, 159 |
| `SwissLaw.BV.Referendum` | Art. 138, 139 Abs. 1–2, 140, 141, 165 |
| `SwissLaw.BV.Revision` | Art. 139 Abs. 3 and 5, 139b, 193, 194, 195 |
| `SwissLaw.BV.Examples` | worked cases (hypothetical figures) |

Not yet covered: fundamental rights (Art. 7–36), the division of powers between
Confederation and cantons (Art. 42–135), the Federal Council and administration
(Art. 174–187), the courts (Art. 188–191c), the transitional provisions
(Art. 196–197).

## Some of what is proved

- The 46 seats of the Council of States (Art. 150 Abs. 1) follow from the
  per-canton rule (Abs. 2), and a canton's seats equal its weight in half votes.
- The cantonal majority is 12 of 23 votes; an 11½ : 11½ split is a rejection.
- Double majority implies popular majority; neither majority implies the other
  (examples).
- No canton can hold more than 175 National Council seats.
- "Majority of members" (Art. 159 Abs. 3) means 101 and 24, and implies both
  quorum and the ordinary majority.
- Every non-urgent federal act is subject to the optional referendum; an act is
  subject to the mandatory one exactly in the case of Art. 140 Abs. 1 Bst. c.
- Art. 139 Abs. 3 and Art. 194 Abs. 2–3 state the same validity test.
- Art. 195 agrees with Art. 140 Abs. 1 Bst. a read with Art. 142 Abs. 2.
- The percentage-sum rule of Art. 139b Abs. 3 agrees with the obvious result
  when one text leads among both people and cantons.
