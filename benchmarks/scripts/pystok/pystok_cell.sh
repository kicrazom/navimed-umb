#!/usr/bin/env bash
# Jedna komórka siatki PyStok: silnik × model × tp, jeden przebieg. Klient dla KAŻDEGO silnika = `vllm bench serve`
#   (OpenAI-compatible) → ten sam protokół i te same definicje TTFT/TPOT/przepustowości.
# Użycie:  HIP_VISIBLE_DEVICES=1 ./pystok_cell.sh vllm|sglang ~/models/bielik-11b-v31-instruct 1
#          HIP_VISIBLE_DEVICES=1 GGUF=~/models/gguf/x-f16.gguf ./pystok_cell.sh llamacpp ~/models/x 1
#          (katalog HF zawsze podany — z niego tokenizer klienta i nazwa modelu)
# GPU_MEM=0.97 — udział VRAM dla silnika (vLLM domyślnie 0.9, SGLang 0.85); potrzebne, gdy wagi zajmują >85–90% kart (MoE 30B BF16, 16.11).
# Karta(y) muszą być WOLNE — współdzielona karta zatruwa pomiar.
set -euo pipefail
ENGINE=$1; MODEL=$2; TP=$3
: "${HIP_VISIBLE_DEVICES:?ustaw HIP_VISIBLE_DEVICES (np. 1 albo 0,1)}"
# NIE ustawiaj ROCR_VISIBLE_DEVICES na tę samą wartość: ROCR zawęża listę i przenumerowuje karty od 0,
# więc ROCR=1 + HIP=1 = „No HIP GPUs are available” (15.11). Wystarczy HIP_VISIBLE_DEVICES.
PORT=${PORT:-8190}
VENV=${VENV:-$HOME/venvs/vllm/bin}
NAME=$(basename "$MODEL")
OUT=${OUT:-$(cd "$(dirname "$0")/../../.." && pwd)/benchmarks/results/pystok}  # katalog ignorowany przez git
STAMP=$(date +%F-%H%M%S)
CELL="$ENGINE-$NAME-tp$TP-$STAMP"
# API=completions: surowe uzupełnianie tekstu, bez szablonu rozmowy (szablon Bielika dokleja ~1050 tokenów; Radiance mierzony tak 07.12)
BK=(--backend openai-chat --endpoint /v1/chat/completions)
[ "${API:-chat}" = completions ] && BK=(--backend openai --endpoint /v1/completions) && CELL="$CELL-completions"
mkdir -p "$OUT"

SGL_IMAGE=${SGL_IMAGE:-sglang-rdna4:v0.5.18}
LLAMA=${LLAMA:-$HOME/code/llama.cpp}
case $ENGINE in
  vllm) SERVE=("$VENV/vllm" serve "$MODEL" --port "$PORT" --served-model-name "$NAME"
               --enforce-eager --tensor-parallel-size "$TP" --dtype bfloat16 --max-model-len 4096
               ${GPU_MEM:+--gpu-memory-utilization "$GPU_MEM"})
        VER="vllm $("$VENV/vllm" --version 2>/dev/null | tail -1)" ;;
  sglang)
    # Flagi wymuszone przez gfx1201: triton attention,
    # bez grafów (= enforce-eager), bez AITER. Karta = renderD(128+indeks HIP), w kontenerze od 0.
    DEVS=(--device /dev/kfd --group-add "$(stat -c %g /dev/kfd)")
    for i in ${HIP_VISIBLE_DEVICES//,/ }; do
      DEVS+=(--device "/dev/dri/renderD$((128 + i))" --group-add "$(stat -c %g /dev/dri/renderD$((128 + i)))")
    done
    SERVE=(docker run --rm --name "pystok-sglang-$PORT" "${DEVS[@]}" --shm-size 16g
           -p "127.0.0.1:$PORT:30000" -v "$(dirname "$MODEL")":/models:ro -v sglang-cache:/home/sglang/.cache
           -e SGLANG_USE_AITER=0 -e SGLANG_USE_AITER_AR=0 -e HIP_FORCE_DEV_KERNARG=1
           -e HSA_FORCE_FINE_GRAIN_PCIE=1 -e HF_HUB_OFFLINE=1
           --entrypoint /opt/conda/envs/sglang-rdna4/bin/python "$SGL_IMAGE" -m sglang.launch_server
           --model-path "/models/$NAME" --served-model-name "$NAME" --host 0.0.0.0 --port 30000
           --tensor-parallel-size "$TP" --dtype bfloat16 --context-length 4096 --mem-fraction-static "${GPU_MEM:-0.85}"
           --attention-backend triton --disable-cuda-graph --disable-custom-all-reduce)
    VER="sglang $SGL_IMAGE" ;;
  llamacpp)
    # GGUF F16 z tego samego checkpointu: GGUF=/ścieżka.gguf. „tp=2” = --split-mode row.
    : "${GGUF:?ustaw GGUF=/ścieżka/model-f16.gguf}"
    SPLIT=(); [ "$TP" -gt 1 ] && SPLIT=(--split-mode "${SPLIT_MODE:-row}") && CELL="$CELL-${SPLIT_MODE:-row}"
    # row na HIP: „device ROCm0 does not support split buffers” (15.11) → SPLIT_MODE=layer
    # -np 8 slotów × 4096 kontekstu = najwyższa współbieżność siatki (c=8)
    SERVE=("$LLAMA/build/bin/llama-server" -m "$GGUF" --alias "$NAME" --host 127.0.0.1 --port "$PORT"
           -ngl 999 -np 8 -c 32768 --jinja ${CHAT_TEMPLATE:+--chat-template-file "$CHAT_TEMPLATE"} "${SPLIT[@]}")
    VER="llama.cpp $(git -C "$LLAMA" describe --tags --always 2>/dev/null) HIP" ;;
  *) echo "silnik '$ENGINE' nieznany (vllm|sglang|llamacpp)"; exit 2 ;;
esac

"${SERVE[@]}" > "$OUT/$CELL.server.log" 2>&1 &
SRV=$!
trap 'docker rm -f "pystok-sglang-$PORT" >/dev/null 2>&1; kill "$SRV" 2>/dev/null; wait "$SRV" 2>/dev/null || true' EXIT

# localhost z basha bywa blokowany przez netguard → czekamy Pythonem
"$VENV/python" - "$PORT" "$SRV" <<'PY' || { echo "serwer nie wstał"; tail -30 "$OUT/$CELL.server.log"; exit 1; }
import os, sys, time, urllib.request
port, pid = sys.argv[1], int(sys.argv[2])
for _ in range(900):
    try:
        urllib.request.urlopen(f"http://127.0.0.1:{port}/v1/models", timeout=2); sys.exit(0)
    except Exception:
        try: os.kill(pid, 0)
        except OSError: sys.exit(1)
        time.sleep(1)
sys.exit(1)
PY

META=(engine="$ENGINE" tp="$TP" hip_visible_devices="$HIP_VISIBLE_DEVICES"
      engine_version="$VER" client="vllm bench serve $("$VENV/vllm" --version 2>/dev/null | tail -1)" kernel="$(uname -r)"
      api="${API:-chat}" serve_cmd="${SERVE[*]}")
for C in 1 4 8; do
  "$VENV/vllm" bench serve "${BK[@]}" \
    --base-url "http://127.0.0.1:$PORT" --model "$NAME" --served-model-name "$NAME" --tokenizer "$MODEL" \
    --dataset-name random --random-input-len 512 --random-output-len 128 --ignore-eos \
    --num-prompts $((C * 8)) --max-concurrency "$C" --seed 0 \
    --percentile-metrics ttft,tpot,itl,e2el \
    --save-result --result-dir "$OUT" --result-filename "$CELL-c$C.json" \
    --metadata "${META[@]}" concurrency="$C" >> "$OUT/$CELL.bench.log" 2>&1
  [ -s "$OUT/$CELL-c$C.json" ] || { echo "FAIL: brak $CELL-c$C.json"; tail -5 "$OUT/$CELL.bench.log"; exit 1; }
done
echo "OK: $OUT/$CELL-c{1,4,8}.json"
