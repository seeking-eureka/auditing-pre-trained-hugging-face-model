# Changelog

## 2026-12-14

- Reorganized the single page as a website: Overview, Model Files, Input Length, Governance and Reproducibility.
- Shared calculations moved to `R/`, settings to `params.yaml`; packages pinned with `renv`.
- Retired `article.md`, its images and the screenshot script.
- Added reader notes under the computed tables and the plot.

## 2026-12-13

Revision following a critical review (finding IDs from `2026-12-13_finbert-audit_critical-analysis_v2.md`).

- F1: weights license corrected to CC BY-NC-SA 4.0; code and data licenses stated separately.
- F2, F3: training data and annotator agreement corrected.
- F4: regulatory basis moved to SR 26-2; New York insurer guidance added and scoped.
- F5, F6: exact token counts; over-length test and precomputed inference results.
- F7: audit card reads artifacts where possible and states the basis of each row.
- F8, F12: model revision pinned; file hashes, weight formats and change table added.
- F9, F10, F11: vocabulary categories, figure text and unsupported claims corrected.
- F13: Quarto options and code hygiene; Abstract removed; website footer and license page added.
- F14: published link in the README corrected.
- F15: 64-token training length reported.
- F16: article corrected and its images regenerated.
- Removed tracked knitr caches, `index_files/`, `article.html`, `article_files/` and `docs/temp`.

### Not done

- No real 10-K excerpt: the over-length example is constructed.
- Accuracy by input length, the released weights' training settings, and how often real filings exceed 512 tokens were not measured or confirmed.
- Sidebar, logo, `renv`, reader notes under tables and a reproducibility page are out of scope.
