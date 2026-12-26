# Engine grid: vLLM vs SGLang vs llama.cpp on 2× R9700

These scripts let readers repeat the engine tests from "LLM-y bez CUDA"
(PyStok #86, 2026-12-16). Start with the command for your engine and card count.
The same client (`vllm bench serve`) sends requests to all three engines through
their OpenAI-compatible API.

```bash
# one cell: engine, HF model directory, number of cards
HIP_VISIBLE_DEVICES=1   ./pystok_cell.sh vllm   ~/models/Qwen3-8B 1
HIP_VISIBLE_DEVICES=0,1 ./pystok_cell.sh sglang ~/models/Qwen3-8B 2
HIP_VISIBLE_DEVICES=0,1 SPLIT_MODE=layer GGUF=~/models/gguf/qwen3-8b-f16.gguf \
  ./pystok_cell.sh llamacpp ~/models/Qwen3-8B 2

# medians over repeated runs, from the repository root
python3 benchmarks/scripts/pystok/pystok_median.py > table.md
```

Each request uses 512 random input tokens and 128 output tokens with seed 0.
Tokens are the units of text a model processes. Concurrency is the number of
simultaneous requests. Test 1, 4 and 8, sending 8 × concurrency requests in total
at each setting. Run each configuration at least three times on idle cards.

To change the defaults, set `VENV` (vLLM virtual environment's `bin` directory),
`LLAMA` (llama.cpp checkout with a HIP build), `SGL_IMAGE` (SGLang container
built for RDNA 4), `PORT`, `GPU_MEM` or `OUT` (results directory).

Results land in `benchmarks/results/pystok/`, which is gitignored. Result files are
embargoed until publication of the accompanying paper (`METHODOLOGY.md` §11).
