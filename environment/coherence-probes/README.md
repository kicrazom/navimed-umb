# AWQ-QA coherence probes (Gate 2)

These AWQ-QA records help reviewers check whether the models still produce
coherent Polish after quantization. Start with the verdict in each JSON file,
then read the corresponding raw responses. This is Gate 2 of the four-gate
evaluation for the eight `Llama-PLLuM-70B-*-awq` checkpoints
(see `docs/sessions/2026-05-22-test-plan-phase2-70b-awq.md`).

## What this is

AWQ uses model activations to guide the reduction in precision of model weights.
The project produced all eight checkpoints using this method.
On models with grouped-query attention (GQA), `llm-compressor` skips the AWQ
activation scaling step for `v_proj`. A Gate-1 check can rule out degenerate
output without establishing that the model still produces coherent Polish.

This probe checks for damage from quantization. It does **not** evaluate model
quality or score reasoning, factual accuracy, fluency or clinical utility.
METHODOLOGY §8 (Lerchner 2026) limits the claims to the system running the model.

## Producer

The command `scripts/sanity_sweep_pllum70b_awq.sh --stage probe` runs
`scripts/awq_coherence_probe.py`. Each model runs with TP=2 (tensor parallelism
splits each layer across both GPUs), `--enforce-eager` and the environment
settings in METHODOLOGY §3.1. The script sends ~5 varied Polish prompts.
It checks language, non-degeneracy and length, and saves the responses for human review.

## Files

- `<date>-<model>-coherence-probe.json` records each prompt's status,
  automatic flags and overall verdict (`PASS` / `REVIEW` / `FAIL`).
- `<date>-<model>-coherence-raw.txt` contains the exact model responses
  for human review.

## Verdict semantics

- `PASS` means every prompt returned `ok` and passed all three automatic checks.
- `REVIEW` means at least one response needs human review. The flag alone does
  **not** determine whether to repeat quantization. The maintainer makes that
  decision, taking the documented `v_proj` issue into account.
- `FAIL` means the model never became ready to serve requests.

The repetition check can flag short, correct answers. A human pass can override
the automatic verdict for the sweep. The log retains both verdicts.

## Embargo

PUBLIC engineering content per METHODOLOGY §11.1, same class as Gate-1
sanity output. The probe carries no throughput, latency, or scaling
numbers — those §11.2 EMBARGOED artifacts are produced only by Gate 3
(the sweep). Probe JSON and raw output are safe to commit.
