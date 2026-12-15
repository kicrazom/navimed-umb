# Engine grid: vLLM vs SGLang vs llama.cpp on 2× R9700

Scripts behind the talk "LLM-y bez CUDA" (PyStok #86, 2026-12-16). One client
(`vllm bench serve`) measures all three engines through their OpenAI-compatible API.

```bash
# one cell: engine, HF model directory, number of cards
HIP_VISIBLE_DEVICES=1   ./pystok_cell.sh vllm   ~/models/Qwen3-8B 1
HIP_VISIBLE_DEVICES=0,1 ./pystok_cell.sh sglang ~/models/Qwen3-8B 2
HIP_VISIBLE_DEVICES=0,1 SPLIT_MODE=layer GGUF=~/models/gguf/qwen3-8b-f16.gguf \
  ./pystok_cell.sh llamacpp ~/models/Qwen3-8B 2

# medians over repeated runs, from the repository root
python3 benchmarks/scripts/pystok/pystok_median.py > table.md
```

Workload: 512 random input tokens, 128 output tokens, seed 0, concurrency 1, 4 and 8,
8 × concurrency requests. Run every cell at least three times, on idle cards.

Override with environment variables: `VENV` (vLLM venv `bin`), `LLAMA` (llama.cpp
checkout with a HIP build), `SGL_IMAGE` (SGLang container built for RDNA 4), `PORT`,
`GPU_MEM`, `OUT` (result directory).

Results land in `benchmarks/results/pystok/`, which is gitignored. Result files are
embargoed until publication of the accompanying paper (`METHODOLOGY.md` §11).
