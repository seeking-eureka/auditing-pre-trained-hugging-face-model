# Critical Analysis (v2): "Auditing a Pre-Trained Hugging Face Financial Risk Model"

Repository: https://github.com/seeking-eureka/auditing-pre-trained-hugging-face-model (commit `c44d9d7`)
Live page: https://seeking-eureka.com/auditing-pre-trained-hugging-face-model/ (byte-identical to `docs/index.html` on 2026-12-13)
Scope: `index.qmd` in depth; `README.md`, `article.md` and published outputs checked for consistency.
Review date: 2026-12-13
Companion: `2026-12-13_finbert-audit_fix-it-to-do-list_v2.md`

---

## Verdict

The code runs and its computed tables reproduce. The governance conclusions, which are the point of the study, are not reliable.

All 15 findings on the audit card are typed by hand. Several are wrong or out of date:

1. **License.** The card says Apache 2.0. The model card now licenses the weights CC BY-NC-SA 4.0 (non-commercial). Apache 2.0 covers only the training code.
2. **Training data.** The card says Reuters and Bloomberg articles labeled by Prosus AI analysts. The fine-tuning data is Financial PhraseBank: sentences labeled by 16 outside annotators.
3. **Annotator agreement.** The card says it is not published. It is.
4. **Regulation.** SR 11-7 was superseded by SR 26-2 on 2026-04-17, before the study's date (2026-05-11).
5. **"Truncation is silent."** By default the Hugging Face pipeline warns and then fails. Truncation is silent when the caller sets `truncation=True`.
6. **Stress test.** No test text reaches the limit, and the token heuristic undercounts by 7–23%.

The README's link to the rendered study also returns 404 (F14).

**Recommendation:** Don't promote or reuse this as a template until the P0 and P1 items are fixed. The structure is worth keeping.

---

## What was checked

| Check | Method | Result |
|---|---|---|
| Clean render | Scratch copy without caches or `docs/`, empty HF cache; R 4.5.2, Quarto 1.8.26, hfhub 0.1.2, tok 0.2.2 | Renders |
| Tables 1–5 | Purled the chunks and recomputed; compared with `docs/index.html` | Match |
| Token counts | `tok` with `bert-base-uncased`; `vocab.txt` compared with FinBERT's | 14 / 73 / 136 / 422; vocabularies identical |
| Truncation | FinBERT revision `0bc2ac10`, safetensors, `transformers` 5.27.1, `torch` 2.15.0, CPU | See F6 |
| Hub history | API commits, file trees, model cards at `4556d130` and `0bc2ac10` | See F1, F8 |
| Sources | SR 26-2 letter and guidance, FinBERT paper, PhraseBank card, ProsusAI/finBERT README, Yoo et al. | As cited below |

Not checked: the released weights' actual training configuration; accuracy on any firm-relevant text; the FinBERT paper's citation count.

---

## Findings

**P0** = wrong conclusion or legal/regulatory exposure; **P1** = material analytical flaw; **P2** = correctness or credibility; **P3** = polish.

### F1 (P0). License misstated

The card reads "open-source (Apache 2.0 license)."

- The [current model card](https://huggingface.co/ProsusAI/finbert) (2026-10-12) licenses the weights CC BY-NC-SA 4.0 and says "This license restricts commercial use."
- The [code repository](https://github.com/ProsusAI/finBERT) states that Apache 2.0 does not cover the weights or the training data.
- [Financial PhraseBank](https://huggingface.co/datasets/takala/financial_phrasebank) is CC BY-NC-SA 3.0; commercial users must contact the authors.
- At publication, the model card (revision `4556d130`) had **no license field**. The correct finding then was "weights license not stated; fine-tuning data is non-commercial." The explicit notices came five months later, so the author could not have quoted them. "Apache 2.0" for the model was still unsupported by the model card.

Whether a particular internal use counts as "non-commercial" is a legal question. The audit should flag it for counsel.

### F2 (P0). Training-data provenance is wrong

| Study says | Sources say |
|---|---|
| ~4,840 articles | Sentences: 4,840 (dataset card) or 4,845 (FinBERT paper) |
| Reuters and Bloomberg | English news on OMX Helsinki-listed companies, retrieved from LexisNexis; Bloomberg is not mentioned |
| Labeled by Prosus AI analysts | 16 annotators: 3 researchers and 13 Aalto University master's students |
| Trained on news headlines | Sentence-level fine-tuning |

Reuters enters only through further pre-training on a subset of TRC2. The [FinBERT paper](https://arxiv.org/abs/1908.10063) dates TRC2 to 2008–2010.

### F3 (P0). "Inter-rater reliability not published" is false

PhraseBank ships by agreement level: ≥50% (4,846), ≥66% (4,217), ≥75% (3,453) and 100% (2,264). Under half (47%) are unanimous. These are agreement shares, not a chance-corrected statistic such as kappa, and the audit should say so.

Agreement level matters for performance: [Yoo et al. (2022)](https://aclanthology.org/2022.finnlp-1.9.pdf) report BERT-base accuracy of 97.4% on the unanimous subset and 86.9% on the ≥50% subset. The FinBERT paper reports results on both all data and the unanimous subset, so a quoted accuracy means little without naming the subset.

### F4 (P0). Superseded regulatory framework

[SR 26-2](https://www.federalreserve.gov/supervisionreg/srletters/SR2602.htm) (2026-04-17) "supersedes and replaces" SR 11-7 and SR 21-8. The interagency text was also issued as [OCC Bulletin 2026-13](https://www.occ.gov/news-issuances/bulletins/2026/bulletin-2026-13.html) and [FDIC FIL-15-2026](https://www.fdic.gov/news/financial-institution-letters/2026/agencies-revise-interagency-model-risk-management-guidance).

What the [guidance](https://www.federalreserve.gov/supervisionreg/srletters/SR2602a1.pdf) says that bears on this study:

- It "does not set forth enforceable standards or prescriptive requirements," and is expected to be most relevant above $30 billion in total assets.
- Rigor scales with materiality (exposure and purpose).
- Generative and agentic AI are out of scope; non-generative, non-agentic AI is covered (footnote 3). A discriminative classifier used to produce decision inputs fits.
- Section VII expects understanding of a vendor model's "conceptual soundness, design, development data, and performance," plus ongoing monitoring.

So "independent validation … not discretionary" overstates the position. Validation remains sound practice, proportionate to materiality.

"NYDFS model risk guidance" names no instrument. [Insurance Circular Letter No. 7 (2024)](https://www.dfs.ny.gov/industry-guidance/circular-letters/cl2024-07) is specific but concerns insurance underwriting and pricing.

### F5 (P1). The stress test neither measures nor stresses

| Text | Words | Heuristic | Exact | Error |
|---|---|---|---|---|
| Short headline | 11 | 13 | 14 | −7% |
| Earnings call excerpt | 50 | 56 | 73 | −23% |
| Regulatory disclosure | 104 | 113 | 136 | −17% |
| "10-K risk section (long)" | 345 | 366 | 422 | −13% |

- The heuristic splits on whitespace only, so words with attached punctuation miss the vocabulary and get a flat 1.35 multiplier. No source supports 1.35.
- Exact counting is available in R. `ProsusAI/finbert` has no `tokenizer.json` (404), but its `vocab.txt` is identical to `bert-base-uncased` and the normalizer settings agree.
- The "long" text is one paragraph repeated five times, is not from a filing, and uses 82% of the window.
- "512 tokens (~380 words)" is 512 ÷ 1.35. Measured ratios on these four texts are 1.09–1.42 tokens per word, or about 360–470 words. Four short samples are a weak basis for any range.

### F6 (P1). Default behavior misdescribed; the real failure not shown

On a 618-token input (30 neutral sentences, then one bankruptcy sentence):

| Call | Result |
|---|---|
| Bankruptcy sentence alone | negative, 0.965 |
| Full text, pipeline default | Warning, then `RuntimeError` (618 vs. 512) |
| Full text, `truncation=True` | neutral, 0.904, no flag in the output |

The decisive sentence starts at content token 601, beyond the 510 that fit. This is one constructed example: it shows the failure can happen, not how often. Other libraries and serving stacks may truncate by default, so the integration in use should be tested.

The control belongs in the calling code and its review. The claim that most earnings calls and 10-K sections exceed the limit is plausible but not demonstrated.

### F7 (P1). The "programmatic audit" is hand-typed

- All 15 audit-card findings are string literals. Changing the model would not change the card.
- Every Table 1 and 3 value taken from a config has a `%||%` fallback. `tokenizer_config.json` has no `tokenizer_class` or `padding_side`, so "BertTokenizer" and "right" are the author's defaults shown as audited values.
- Special tokens are literals.
- Omitted: `strip_accents` (null, so accents are stripped under lowercasing), `tokenize_chinese_chars`, `architectures`, `hidden_act`, `_name_or_path`.
- The model card, the source of F1 and F2, is never downloaded.

### F8 (P1). No revision pinning

The study advises pinning a commit hash and then pulls `main`. The repository had four commits on 2026-10-12 (license terms, card reorganization, safetensors, copyright notice). `config.json`, `tokenizer_config.json`, `special_tokens_map.json` and `vocab.txt` are unchanged from `4556d130`; the model card and weight files are not the same set. Two knitr cache directories are tracked in git.

### F15 (P1). Fine-tuning used 64-token sequences

The [FinBERT paper](https://arxiv.org/abs/1908.10063) reports a **maximum sequence length of 64 tokens** and a training split of 3,101 sentences. The study treats 512 as the operating limit. That is the architectural limit; an input of 400 tokens fits but is several times longer than anything the paper's setup fed the classifier.

This is probably the most important limitation for long documents, ahead of truncation. Two cautions: it describes the paper's implementation, not a verified record of the released weights; and we have not measured how accuracy changes with length. The right audit statement is "performance above about 64 tokens is untested by the published setup; validate or chunk by sentence."

### F14 (P1). The published link is broken

[README.md](README.md) points to `patrick-lefler.github.io/rQuarto_auditing_pre-trained_hugging_face_financial_risk_model_2026-05-13/`, which returns 404. GitHub Pages serves `main:/docs` at `seeking-eureka.com/auditing-pre-trained-hugging-face-model/`.

### F9 (P2). Vocabulary classification

- "Special token" = 1,000, of which 994 are `[unusedN]` placeholders; 5 are control tokens and 1 is the bracket character `[`.
- `[[:punct:]]` misses symbols, so `$ + < = > ^ \` | ~` fall into "Other," with ordinals and decades.
- "Capitalized word" and "Uppercase / acronym" can't occur in this uncased vocabulary.
- "Numeric: limited coverage" gets the mechanism wrong: 398 of 861 numeric tokens are year-like, and `13.4%` splits into `13 . 4 %` because of punctuation pre-tokenization. Domain terms do fragment: CET1 → `ce ##t ##1`, LIBOR → `li ##bor`, EBITDA → `e ##bit ##da`.
- "Absent tokens are mapped to [UNK]" is wrong for WordPiece: words split into pieces; `[UNK]` appears when a word can't be composed from them (an emoji, for example).
- "High subword ratio indicates morphologically rich coverage": the vocabulary is stock BERT's, so this says nothing about FinBERT.

### F10 (P2). Prose contradicts the figure

It says subword tokens are the largest share. Lowercase words are 71.2%; subwords 19.1%.

### F11 (P2). Unsupported or wrong claims

- "Under 50 lines of code": the chunks have 369 non-blank, non-comment lines.
- "One of the most cited" and "used in firms for credit risk, market surveillance…": unsourced. The Hub API showed 3,175,454 downloads (rolling 30 days) and 1,305 likes on 2026-12-13; downloads don't show production use.
- "12 to 18 months before vendor announcements": unsourced.
- "Prosus AI / Naspers": the card's copyright holder is MIH AI B.V.
- "~110M parameters": correct (109,484,547 from the config) but not computed.
- "Token ID" in Table 2 is a class index.
- "Neutral … may warrant further manual review": under PhraseBank's scheme, neutral also covers content not relevant to the share price.
- The footer says the analysis used `plotly`; no chunk calls it.

### F12 (P2). Security scope

At publication the only PyTorch weights were `pytorch_model.bin`, a pickle that can execute code on load. `model.safetensors` arrived 2026-10-12. The audit records neither weight formats nor file hashes.

### F16 (P2). `article.md` has its own defects

- It repeats F1–F6 and F9–F11 (partly through screenshots).
- A callout contains leftover template text: "This is an example of a callout where the icon is removed."
- The Table 2 image link lacks the `.png` extension.
- The title reads "Huggy Face" (also in README).
- The `tok` screenshot shows a call that fails with 404.

### F13 (P3). Quarto and code hygiene

- `date: "2026-05-11"` vs. README's 2026-05-13.
- `html-math-method` at YAML top level has no effect there; `embed-math` is not a documented Quarto HTML option.
- `%||%` is redefined, with a comment saying it comes from rlang.
- `library(tok)` and `library(plotly)` are loaded and unused.
- Hard-coded table numbers and `row_spec`/`pack_rows` indices.
- README's repository tree lists `data/`, `models/`, `output/`, `INSTRUCTIONS.md` and `finbert_model_audit.qmd`, none of which exist.
- No `.gitignore`; caches, `index_files/`, `article_files/` and `docs/temp` are tracked.
- No references section.

---

## What holds up

- A no-GPU metadata audit is a useful entry point for risk teams.
- Architecture values and label order (0 positive, 1 negative, 2 neutral) are correct.
- The Hugging Face versus API-model callout is clear.
- The broad message (input length and domain shift matter; a model card is not validation) is sound.

---

## Priority summary

| ID | Sev. | Issue |
|---|---|---|
| F1 | P0 | License misstated |
| F2 | P0 | Training data wrong |
| F3 | P0 | Annotator agreement is published |
| F4 | P0 | SR 11-7 superseded |
| F5 | P1 | Stress test inaccurate and never truncates |
| F6 | P1 | Truncation behavior misdescribed |
| F7 | P1 | Audit card hand-typed; fallbacks hide gaps |
| F8 | P1 | No revision pinning |
| F14 | P1 | README link broken |
| F15 | P1 | 64-token fine-tuning length not reported |
| F9–F12, F16 | P2 | Vocabulary, prose, claims, security, article |
| F13 | P3 | Hygiene |

---

## Changes from the earlier version

- **Added:** F14 (broken link), F15 (64-token training length), F16 (article defects).
- **Corrected:** TRC2 is 2008–2010, not 2008–2009. None of the card's 15 findings is computed; the earlier "4 of 15 come from the artifacts" meant 4 *could*. The paper counts 4,845 sentences.
- **Qualified:** the author couldn't have quoted the October license notices in May; the truncation demo is a single constructed case.
- **Environment:** this review used tok 0.2.2 and Quarto 1.8.26 (earlier: 0.2.3 and 1.8.25).
