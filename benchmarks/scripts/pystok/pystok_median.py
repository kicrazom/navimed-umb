"""Mediana z powtórzeń siatki PyStok: silnik × model × tp × współbieżność.

Użycie: python3 pystok_median.py [katalog_wyników] > tabela.md
Bierze tylko przebiegi chat (api 'chat' albo brak pola = stare przebiegi, też chat)
† k = w k przebiegach część żądań nie wróciła (failed > 0); liczby zostają w tabeli.
"""

import glob
import json
import os
import statistics as st
import sys
from collections import defaultdict

CORE = ["bielik-11b-v31-instruct", "PLLuM-12B-chat-2512", "Qwen3-8B"]
ENGINES = ["vllm", "sglang", "llamacpp"]


def load(d):
    runs = defaultdict(list)
    for f in glob.glob(os.path.join(d, "*.json")):
        try:
            r = json.load(open(f))
        except ValueError:
            continue
        if (
            not isinstance(r, dict)
            or "output_throughput" not in r
            or r.get("api") not in (None, "chat")
        ):
            continue
        key = (
            os.path.basename(str(r.get("model_id"))),
            str(r.get("tp")),
            r.get("engine"),
            r.get("max_concurrency"),
        )
        runs[key].append(
            (r["output_throughput"], r["median_ttft_ms"], r.get("failed") or 0)
        )
    return runs


def cell(v):
    if not v:
        return "—"
    t = [x[0] for x in v]
    bad = sum(1 for x in v if x[2])
    return f"{st.median(t):.1f} ({min(t):.1f}–{max(t):.1f}; n={len(t)})" + (
        f" †{bad}" if bad else ""
    )


def main(d):
    runs = load(d)
    print(
        "Przepustowość wyjściowa, tok/s: mediana (min–max; n przebiegów). 512 tokenów wejścia, 128 wyjścia.\n"
    )
    for tp in ("1", "2"):
        print(f"### tp={tp}\n")
        print("| model | c | " + " | ".join(ENGINES) + " |")
        print("|---|---|" + "---|" * len(ENGINES))
        for m in CORE:
            for c in (1, 4, 8):
                print(
                    f"| {m} | {c} | "
                    + " | ".join(cell(runs.get((m, tp, e, c))) for e in ENGINES)
                    + " |"
                )
        print()
    spread = [
        (max(t) - min(t)) / st.median(t) * 100
        for k, v in runs.items()
        if k[0] in CORE and k[2] in ENGINES and len(v) >= 2
        for t in [[x[0] for x in v]]
    ]
    if spread:
        print("† k — w k przebiegach z n część żądań zakończyła się błędem.\n")
        print(
            f"Rozrzut (max−min)/mediana w komórkach z n≥2: mediana {st.median(spread):.1f}%, maksimum {max(spread):.1f}% ({len(spread)} komórek)."
        )


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "benchmarks/results/pystok")
