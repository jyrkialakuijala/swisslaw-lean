# Changelog

Versions are tagged in git. Each names the consolidated versions of the source
texts it was built from (`tools/acts.json`).

## Unreleased

- Findings explorer (`docs/findings.html`, data from `tools/explore.py`): every
  finding with its article text, theorem, detector and second reading; filters,
  search, keyboard navigation and a link per finding. The bars of the findings
  chart in `views.html` open it. CI checks its data is current.

## v0.2.0 — 2026-12-09

Sources: BV 2024-03-03; FINMAG 2025-04-01; BankG, GwG, GwV, FINIG, FIDLEG, KAG
2026-10-01; BankV, LiqV, FinfraV 2025-01-01; ERV 2025-01-24; GwV-FINMA
2023-01-01; FIDLEV 2022-01-01; FinfraG 2024-02-01.

**Meaning layer**

- BankG: licence, deposit protection, secrecy and systemic importance.
- ERV: large exposures, systemically important banks and the simplified regime.
- FIDLEG: prospectus and third-party payments.
- KAG: qualified investors.
- FINMAG: supervision.
- FINIG: licence cascade and capital.
- FinfraG: holdings and takeovers, derivatives, market abuse.
- GwG: due diligence and reporting.
- A penal table across eight acts.
- BV: revision routes and logic findings.
- Time limits: working days, Easter, suspension.
- Every module has an in-force theorem.

**Structure**

- Citations of other acts are resolved against the collection in force and checked into the 15 acts (`Gen.CrossRefs`).
- The delegation norms of the ordinances are checked.
- New data: defined terms and their uses, the amendment history from the footnotes, French and Italian structural comparison, and diffs between consolidated versions.

**Rules layer** (`Gen.Norms`)

- One rule per subdivision in force of every cited article, with coverage theorems.
- Overrides stated in set phrases.

**Findings**

- Typed by family and basis.
- Proved findings carry their theorem.
- Every curated finding has a recorded second reading.

**Verification**

- Quotation check.
- Source manifest.
- Independent recount.
- Golden numbers.
- Mutation test.
- Calendar against Python `datetime`.
- Module-import check.

**Interfaces**

- `lake exe swisslaw` (JSON CLI).
- `lake exe api`, with `docs/api.html`.
- `docs/views.html` with seven views.
- Static charts.
- A video rendered from data.

**Corrections**

- Article ranges, letter ranges and combined labels.
- Citation recognition.
- Annexes in the source texts.
- Five quotations.

See `CORRECTIONS.md`. Changed counts: 1 776 → 1 836 articles.

## v0.1.0 — 2026-12-09

- Federal Constitution: cantons, political rights, majorities, the Federal Assembly, referendums, revision.
- Structural layer for 15 acts, with kernel-checked internal citations.
- FIDLEG client segmentation and conduct.
- ERV capital.
- LiqV ratios.
- Explorer and calculators checked against Lean.
