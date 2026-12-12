# The 100-item plan: status

The plan drew on two earlier formalizations of national law, one of the
United States Code and one of Canadian federal law, and added interactive
views. The plan that follows it is [ROADMAP.md](ROADMAP.md). Each item is marked:

- **done**;
- **changed**: done differently, or dropped, with the reason;
- **partial**: what exists, and what is missing.

## A. Structural layer

| # | Item | Status |
|---|---|---|
| 1 | Generator from Fedlex Akoma Ntoso XML | done (`tools/generate.py`) |
| 2 | Kernel types with status | done (`Kernel/Structure.lean`) |
| 3 | Letter suffixes, transitional provisions | done (Ziffern of Art. 196–197 as `Z<n>`) |
| 4 | Citations from the words | done |
| 5 | Per-act citation theorem with positions | done (`ref_faults`) |
| 6 | External citations against an SR index | done. 92 % of 993 have their act identified. The index stays in the untracked cache |
| 7 | Citations of repealed provisions as a class | done. They are faults of their own kind, and historical citations («in der Fassung vom …») are excluded |
| 8 | Defined terms and their uses | done. 31 terms; 6 are never used |
| 9 | Fault certificates per act | done |
| 10 | Shards for memory | **changed**: not needed, because the whole library builds in under a minute |
| 11 | Amendment history from the footnotes | done (1 058 events) |
| 12 | German, French and Italian structure compared | done; the differences are findings |
| 13 | Versions and structural diffs | done; the three previous versions of every act are compared |
| 14 | Delegation edges from preambles, checked | done (522, all exist) |
| 15 | Term scope across the act family | done |
| 16 | SR index of the whole collection | done; kept local, see 6 |
| 17 | Short titles and abbreviations for the resolver | done |

## B. Rules layer

| # | Item | Status |
|---|---|---|
| 18 | `Norm` type | done (`Kernel/Norm.lean`) |
| 19 | Located norms, location proved | done (coverage theorems check paths against the structure) |
| 20 | Verbatim quote | done. The quote is the subdivision's own text, taken from the same XML |
| 21 | Coverage theorem | done, for every article a model cites |
| 22 | `modelled` marker | done; the figures are in `results/counts.json` |
| 23 | Typed overrides | done |
| 24 | Kernel check of override targets | done (`badOverrides`) |
| 25 | Legal fictions | **changed**: «gilt als» is a norm kind, `fiction`, not an override kind. A fiction does not point at another provision |
| 26 | Links from models to norms | done (`models` field) |
| 27 | Model citations checked against the structure | done: every module has an in-force theorem |

## C. Findings

| # | Item | Status |
|---|---|---|
| 28 | Five families | done |
| 29 | Basis, never mixed | done |
| 30 | Second readings | done (`data/verify/`). They corrected 26 of 47 findings and withdrew 2 |
| 31 | Outdated wording: deadlines, former bodies | done |
| 32 | «entmündigt» | done |
| 33 | Art. 140 Abs. 2 «a.» twice | done: the second is «abis. …», a repealed letter |
| 34 | Totals against components | done (BV seats, ERV going and gone concern) |
| 35 | Art. 139b Abs. 3 tie | done, proved |
| 36 | Art. 141 overlap | done, proved, with the reading stated |
| 37 | Screening notes | done: the reading findings and their counter-readings |

## D. Meaning

| # | Item | Status |
|---|---|---|
| 38–55 | FINMAG, BankG, ERV, LiqV, deposit protection, secrecy, FIDLEG, FINIG, KAG, FinfraG, takeovers, GwG | done; see the module table in the README |
| 56 | Tax reporting (AIA) | **changed**: dropped, being outside the 15 acts |
| 57 | Data protection | **changed**: dropped, being outside the 15 acts |
| 58 | Penal table | done (52 clauses) |
| 59 | Time limits | done (`Time.lean`) |
| 60 | Thresholds as parameters | done for the figures the modules use: `SwissLaw.Params` registers 22 ordinance figures with act, site and quoted source, and proves each tied to the module that applies it; the GwV-FINMA thresholds are in `GwG.Thresholds`, the ERV, LiqV and OffV tables are generated from the sources. The cantonal holidays and the Werktag reading are parameters |
| 61 | Inclusion across acts | done (institutional ⊆ professional ⊆ qualified, and the two gaps) |
| 62 | Delegation bounds | done for the figures both levels state: `SwissLaw.DelegationBounds` proves the BankV sandbox under the BankG fintech cap, the KKV fund-unit limit within KAG Art. 59, the FINIV security equal to the FINIG minimum capital, and records one figure not within: FINIV Art. 31 Abs. 2 lets insurance stand in for half of the own funds FINIG Art. 23 Abs. 2 requires. Every delegation norm an ordinance names is proved to exist |
| 63 | Monotonicity | done, across all models |
| 64 | Totality | done by construction: segments and categories are functions, so every client has exactly one |
| 65 | Worked cases | done (invented parties) |
| 66 | Executable checkers with JSON | **changed**: one exe, `lake exe swisslaw`, with a `rule` field |
| 67 | Dates against Python | done (4 200 values) |
| 68 | Revision routes | done (`BV/RevisionRoutes.lean`) |
| 69 | Closed-form summaries | done: the prospectus exemptions, the double majority, the identification thresholds and, later (ROADMAP 7), the referendum classification |

## E. Verification

| # | Item | Status |
|---|---|---|
| 70 | Audit | done; it also checks quotations, the manifest and imports |
| 71 | CI | done |
| 72 | Golden expectations | done (`data/golden.json`) |
| 73 | Independent recount | done. It found the letter-range bug (`VERIFICATION.md`) |
| 74 | Mutation tests | done: all 8 caught; the first run exposed a gap |
| 75 | Quote fidelity | done (643 of 643) |
| 76 | Manifest | done |
| 77 | REPRODUCE.md | done |
| 78 | CORRECTIONS.md | done |
| 79 | CONTRIBUTING.md | done |
| 80 | CHANGELOG and tags | done |
| 81 | `results/` | done |
| 82 | Size check | done |
| 83 | doc-gen4 | **changed**: `lake exe api` and `docs/api.html`. doc-gen4 would add a large dependency to a library that has none |
| 84 | Module-import check | done |

## F. Visualization

| # | Item | Status |
|---|---|---|
| 85 | Explorer | done |
| 86 | Cross-reference graph | **changed**: the graph is between acts. The incoming and outgoing citations of each article are in the explorer |
| 87 | Treemap | done |
| 88 | Coverage dashboard over commits | done: the table in `views.html`, and per-act coverage in `counts.json`, which the golden check and git history track |
| 89 | Fault charts with takeaways | done (`docs/media/*.png`, `tools/charts.py`) |
| 90 | Decision flows from Lean | **changed**: the revision-routes diagram and the calculators show the flows. Drawing them from Lean terms would need a term-to-diagram printer, which is not worth it at this size |
| 91 | Browser calculators checked by vectors | done |
| 92 | Canton map | **changed**: a tile cartogram, with no external geodata |
| 93 | Animated timeline | **changed**: it covers all 15 acts, not only the Constitution |
| 94 | Reproducible video | done (`tools/video.py`, SVG frames through ffmpeg) |
| 95 | Animated tie walkthrough | partial: the cartogram's tie preset steps to 11½ : 11½ interactively; there is no narrated animation |
| 96 | Revision-routes diagram | done |
| 97 | Banner and favicon | done; the flag marks the subject matter only |
| 98 | Dark mode, palettes, rate toggle | done |
| 99 | GitHub Pages | ready: `docs/` is self-contained. Turning Pages on is a repository setting |
| 100 | Diff viewer | done |
