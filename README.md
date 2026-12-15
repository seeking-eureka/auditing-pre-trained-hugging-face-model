# Auditing a Pre-Trained Financial Risk Model With Hugging Face
> A Practical Introduction to Model Governance Using `hfhub` and `tok`

**Author:** Patrick Lefler

**Published:** 2026-05-13 · **Revised:** 2026-12-13

**Rendered:** https://seeking-eureka.com/auditing-pre-trained-hugging-face-model/

---

## Introduction

> How risk practitioners can audit an open-source AI model's published files in R, producing a governance record at a pinned revision, without a GPU. Rendering the study needs no Python.

## Overview

The study audits FinBERT (`ProsusAI/finbert`), a BERT-based classifier of financial sentiment. It reads the configuration, tokenizer, vocabulary, model card and file hashes from the Hugging Face Hub and builds an audit card that says where each finding comes from. It is written for practitioners with intermediate R skills, at banks or insurers. One table of model outputs was produced separately in Python.

## Key Findings

- **Licensing.** The model card now licenses the weights CC BY-NC-SA 4.0, which restricts commercial use. The card available in May 2026 stated no license. Apache-2.0 covers the training code only.
- **Provenance.** The classifier was fine-tuned on Financial PhraseBank sentences about Finnish-listed companies. Only 2,264 of 4,846 sentences have unanimous labels.
- **Input length.** The architecture accepts 512 tokens, but the FinBERT paper trained with at most 64. In our constructed test the default pipeline failed on over-length input, and with truncation turned on it labeled an adverse disclosure *neutral*.
- **Vocabulary.** Terms such as CET1, LIBOR and EBITDA split into several pieces. The effect on accuracy was not measured.
- **Regulation.** For banks, SR 26-2 has replaced SR 11-7; FinBERT is an in-scope third-party model with rigor set by materiality. For New York insurers, Circular Letter No. 7 (2024) covers use in underwriting and pricing.

## Tech Stack

- **Language:** R (Python only for `tools/truncation_demo.py`)
- **Framework:** [Quarto](https://quarto.org/) website; packages pinned with `renv`

## Pages

Overview, Model Files, Input Length, Governance and Reproducibility.

## Reproduce

```bash
Rscript -e 'renv::restore()'   # once
quarto render                  # writes docs/
Rscript tests/check.R          # checks the key numbers
```

## Repository Structure

```
├── *.qmd                # Site pages
├── _quarto.yml          # Website configuration (output: docs/)
├── params.yaml          # Pinned revisions and limits
├── R/                   # Shared setup, data and computation
├── assets/              # Logo and favicon
├── data/                # Hub snapshots and truncation results
├── tools/               # Snapshot and truncation scripts
├── tests/               # Checks and the pre-revision baseline
├── docs/                # Rendered site (GitHub Pages)
├── renv.lock            # Package versions
└── CHANGELOG.md
```

## License

The code and text are under the MIT License (see [LICENSE](LICENSE)). It does not cover the FinBERT weights or the Financial PhraseBank data.

## Contact

Patrick Lefler — [LinkedIn](https://www.linkedin.com/in/patricklefler/) | [GitHub Pages](https://patrick-lefler.github.io) | [Substack](https://substack.com/@pflefler)
