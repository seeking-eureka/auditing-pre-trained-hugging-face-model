"""Produce data/truncation_demo.csv. Run once, offline; not part of the render.

Usage (from the project root): python tools/truncation_demo.py
Requires: torch, transformers, safetensors, pyyaml.
"""
import csv

import torch
import transformers
import yaml
from transformers import AutoModelForSequenceClassification, AutoTokenizer, pipeline

with open("params.yaml") as handle:
    REVISION = yaml.safe_load(handle)["revision_current"]
FILLER = (
    "The Company reports its results in accordance with generally accepted "
    "accounting principles and files quarterly reports with the Commission."
)
DECISIVE = (
    "The Company has filed for bankruptcy protection and expects losses to "
    "wipe out shareholder equity."
)
LONG = " ".join([FILLER] * 30 + [DECISIVE])

tokenizer = AutoTokenizer.from_pretrained("ProsusAI/finbert", revision=REVISION)
model = AutoModelForSequenceClassification.from_pretrained(
    "ProsusAI/finbert", revision=REVISION, use_safetensors=True
)
classify = pipeline("text-classification", model=model, tokenizer=tokenizer)


def run(call, text, **kwargs):
    tokens = len(tokenizer(text)["input_ids"])
    try:
        out = classify(text, **kwargs)[0]
        return [call, tokens, out["label"], f"{out['score']:.3f}"]
    except RuntimeError:
        return [call, tokens, "RuntimeError", ""]


rows = [
    run("Decisive sentence alone", DECISIVE),
    run("Long text, pipeline default", LONG),
    run("Long text, truncation=True", LONG, truncation=True),
]

with open("data/truncation_demo.csv", "w", newline="") as handle:
    handle.write(
        f"# revision={REVISION}; weights=model.safetensors; "
        f"transformers={transformers.__version__}; torch={torch.__version__}\n"
    )
    writer = csv.writer(handle, lineterminator="\n")
    writer.writerow(["call", "tokens", "result", "score"])
    writer.writerows(rows)
