# Methodology — benchmark-specific notes

These notes help researchers reproduce individual studies in [`results/`](../results/).
Start with **[`METHODOLOGY.md`](../../METHODOLOGY.md)** for the two phases,
workload, reporting format, required environment variables and embargo policy.
[`hardware_context.md`](hardware_context.md) explains how to select the discrete
graphics cards (dGPU) and exclude integrated graphics (iGPU). It also describes
the layout of the CPU core groups (CCDs).

> Earlier revisions repeated parts of the protocol and diverged from
> `METHODOLOGY.md`. These studies require `enforce_eager=True` for **all**
> models on gfx1201 (METHODOLOGY §3.2), including the hybrid-attention
> Qwen 3.5/3.6 models. The setting disables CUDA graph capture, which fails
> with `HSA_STATUS_ERROR_INVALID_PACKET_FORMAT` regardless of architecture.

## Run identifiers (Plan A / Plan B)

The `run_plan_*.sh` scripts vary the number of simultaneous requests (N)
by model following METHODOLOGY §5.2. Plan A (Qwen 7B) reached N≈3000.
Its large key/value (KV) cache held the data needed to reuse earlier tokens
for all requests. Plan B (Qwen 72B AWQ) used the standard range up to N=1000
at `max_model_len=4096`. AWQ uses model activations to guide weight quantization.

## Negative results (rule out optimization paths)

- **H7.** `VLLM_V1_USE_PREFILL_DECODE_ATTENTION=1` (from
  [`kyuz0/amd-r9700-vllm-toolboxes`](https://github.com/kyuz0/amd-r9700-vllm-toolboxes))
  has no effect and gives no warning on stable vLLM 0.19.0+rocm721.
  Only the TheRock-patched git build from kyuz0 implements this setting.
- **CCD1 pinning.** Restricting the process to `taskset -c 8-15,24-31`
  (the 96 MB 3D V-Cache CCD) left throughput, the rate of token generation,
  unchanged across repeated runs at N=100. GPU utilisation reached 100%
  while CPU utilisation was ~14%. The CPU did not limit speed in these runs.
  (Concrete tok/s embargoed per METHODOLOGY §11.2.)

## Prompt set and prefix caching

Plans A/B use 8 prefixes × 20 topics = 160 unique prompts and reuse them when
N > 160. By default, vLLM reuses calculations for repeated prompt beginnings
(prefix caching). This raises throughput compared with unique prompts.
The TP=1 : TP=2 ratio stays the same. TP denotes the number of GPUs sharing
the work in each layer through tensor parallelism. A unique-prompt sweep
is queued for the Polish-language phase.
