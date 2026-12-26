# Benchmarks

![The battle of the models in the AMD kingdom on vLLM-powered horses](assets/battle_of_LLM_models_gemini.png)

These tests help researchers choose how to run models with vLLM 0.19 + ROCm 7.2.0
on 2× R9700 (gfx1201 / RDNA 4). Start with the table below.
Tensor parallelism splits work within each model layer across GPUs.
Whether TP=2 helps or is necessary depends on model size and quantization,
which reduces the precision of the stored weights.

The plateau is the point where more simultaneous requests bring little extra
throughput (tokens generated per second). OOM means the GPU ran out of memory.
AWQ uses model activations to guide weight quantization.

## The TP=2 arc

| Regime | Representative model | TP=2 verdict |
|---|---|---|
| Harmful | Qwen 2.5 7B FP16 (15 GB) | TP=2 plateau ~24% below TP=1 — sync cost > parallelism gain |
| Envelope-defining | Qwen 3.6 27B FP8 / BF16 | FP8 OOMs on TP=1; both variants need TP=2 |
| Mandatory | Qwen 2.5 72B AWQ (39 GB) | Even quantized doesn't fit one 32 GB card |

Each study's `results/` subdirectory and [`../RELEASES.md`](../RELEASES.md)
give the main figures and analysis for individual models.

## Sub-studies (Paper #1)

Two studies extend the tests with simultaneous requests. Both
report structure and method publicly; the measured numbers are embargoed
per METHODOLOGY §11.2/§11.3.

- **Precision ablation (BF16 vs AWQ)**
  ([`PLAN-2026-06-30-precision-ablation-bf16-vs-awq.md`](PLAN-2026-06-30-precision-ablation-bf16-vs-awq.md)).
  The plan compares BF16 floating-point weights with AWQ versions of the same
  models. It covers combinations of architecture × size (4.5–12B across Qwen,
  Llama, Mistral, Bielik) on RDNA 4. It includes
  energy per token under the historical label W/token. The design aims to
  separate the effect of AWQ processing from the choice of Polish models.
  Each pair starts from the same saved model weights (checkpoint).
  `scripts/orchestrators/run_ablation_bielik45_awq_sweep.sh` tests the AWQ
  version at every request count under Tier A, the repeated-run protocol.
  `run_envelope_gate1_ablation.sh` checks memory limits and runs Gate-1
  checks on newly quantized AWQ models. For PLLuM,
  `run_ablation_pllum8b_pair_sweep.sh` and `run_ablation_pllum12b_pair_sweep.sh`
  test the BF16 version followed by the AWQ version of each checkpoint.
  The keys are `pllum-8b` / `pllum-12b` and `pllum-8b-awq` / `pllum-12b-awq`
  in `run_concurrent.py` and `bench_with_thermals.py`.
  The analysis uses `scripts/analysis/aggregate_power_efficiency.py`,
  `power_efficiency_plots.R` and `plot_family_split.py`.
- **N=1 single-stream anchor**
  ([`PLAN-2026-06-21-N1-anchor-run.md`](PLAN-2026-06-21-N1-anchor-run.md)).
  This Tier A test measures latency, the time a request takes, with one
  request at a time. It contributes to the statistical comparisons and is
  also stored and reported separately. Only the {10..1000} concurrent runs
  enter the analysis of where throughput levels off (METHODOLOGY §7.4).
  `scripts/orchestrators/run_n1_anchor_smallmid.sh` runs small and midsize
  configurations. `run_n1_anchor_70b.sh` covers the Llama-PLLuM-70B AWQ family.
  The analysis uses `scripts/analysis/aggregate_n1_anchor.py` and `ladder_table_plots.R`.
  `regen_ladder.sh` combines the measurements into the N {1..1000} series.

## Layout

```
assets/                    Cover image and static media
methodology/               Sweep design, gfx1201 env vars, hardware/iGPU separation
scripts/                   Benchmark harness (see below)
results/<model-config>/    One subdir per study, each with its own README
```

`scripts/` groups tools by task. `low_level/` tests peak matrix multiplication
speed (GEMM), `runners/` starts vLLM, and `instrumentation/` records temperatures.
`orchestrators/` runs the tests across settings. The remaining tools are in
`plotting/` and `analysis/`.

## Model suite

The 21 models in the Phase 2 v0.3 suite include Qwen 2.5/3.5/3.6, the Bielik v2.3
and v3.0 family, PLLuM and Mistral/Mixtral. The initial sweep covered a subset.
See [`METHODOLOGY.md`](../METHODOLOGY.md) §4 for repository IDs, sizes and weight formats.

## Methodology and embargo

- [`methodology/`](methodology/README.md) covers the test design, required gfx1201 environment variables and negative results.
- Public vs. paper-embargoed result split: [`results/README.md`](results/README.md)
