# AWQ quantization scripts

These scripts are for researchers reproducing the quantization of the
Llama-PLLuM-70B family to AWQ W4A16 on AMD Instinct MI300X (AMD Developer Cloud).
AWQ uses model activations on calibration text to guide how it reduces the
precision of model weights. Start with the script list and check the paths
before running a batch. For the full procedure, see
[`../../docs/sessions/2026-05-21-pllum-70b-awq-amd-mi300x.md`](../../docs/sessions/2026-05-21-pllum-70b-awq-amd-mi300x.md).

| Script | Role |
|---|---|
| `quant_llmc.py` | AWQ W4A16 quantization via llm-compressor (compressed-tensors, pack-quantized) |
| `run_quant.sh` | Batch orchestrator — run 1 (5 checkpoints): download BF16 → quant → AWQ |
| `run_quant2.sh` | Batch orchestrator — run 2 (3 checkpoints) |
| `upload_hf.sh` | Publish AWQ checkpoints to Hugging Face |
| `upload2.sh` | Publish run-2 checkpoints + set public |

`quant_llmc.py` uses [`../clinical-pl/corpus.jsonl`](../clinical-pl/corpus.jsonl)
for calibration. It contains 418 passages from Polish Summaries of Product
Characteristics (SmPC). The scripts retain the original settings for
reproducibility (METHODOLOGY §3.3). Adapt the MI300X paths (`/scratch/...`)
to your system before rerunning them.

## Precision-ablation quants (RDNA 4, local)

The local runs used `quant_llmc.py` with the same compressed-tensors W4A16
settings and `clinical-pl/corpus.jsonl` calibration text. They ran on the
**2× R9700 workstation**. The MI300X was used for the cloud runs.
The table lists the AWQ versions prepared for the BF16-vs-AWQ precision study
([`../../benchmarks/PLAN-2026-06-30-precision-ablation-bf16-vs-awq.md`](../../benchmarks/PLAN-2026-06-30-precision-ablation-bf16-vs-awq.md)).

| Model | Base arch | AWQ artifact |
|---|---|---|
| Bielik-4.5B-v3.0-Instruct | Mistral-PL | `bielik-4.5b-v30-awq` |
| Qwen2.5-7B-Instruct | Qwen | `qwen25-7b-instruct-awq` |
| Mistral-Nemo-Instruct-2407 | Mistral | `mistral-nemo-instruct-2407-awq` |

Each AWQ version has a previously benchmarked BF16 counterpart.
Starting from the same checkpoint allows a comparison of precision while
holding model identity fixed. Using the same Polish clinical SmPC corpus
keeps calibration consistent across architectures and relevant to clinical text.
