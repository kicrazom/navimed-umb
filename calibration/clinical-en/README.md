# Clinical-EN SmPC AWQ/GPTQ Calibration Corpus

This English counterpart to the [`clinical-pl/`](../clinical-pl/README.md) corpus
is for researchers who calibrate quantization and evaluate its effects on
English or multilingual clinical language models. Start with the corpus file below. Each record links a passage
to its source.

The 412 passages (~150 words / ~512-token budget) cover pulmonology and thoracic
oncology. Tokens are the units of text processed by a model. The passages come
from the **English** Summary of Product Characteristics (SmPC / Annex I of EMA
Product Information) for the **same medicines** as the Polish corpus.

AWQ / AutoAWQ / GPTQ use calibration text when reducing the precision of model
weights (quantization). The corpus also supports cross-language calibration
experiments alongside the `mozarcik/Llama-PLLuM-70B-*-awq` series.

> **PL summary / streszczenie.** To angielski odpowiednik korpusu `clinical-pl/`.
> Oba korpusy obejmują te same leki z katalogu (81 INN, 9 programów lekowych NFZ,
> zob. `clinical-pl/drug-catalog-EN.md`). Tekst pochodzi z **angielskiej** ChPL
> (Annex I) w tych samych dokumentach EPAR EMA. Każdy z 412 fragmentów ma taki
> sam zestaw pól jak w polskim korpusie, z wartością `language: "en"`.
> Skrypt `fetch_pi.py` pobiera angielskie pliki PDF z informacją o produkcie.
> Skrypt `extract_corpus.py` wyodrębnia Annex I, dzieli tekst na fragmenty po
> ~150 słów i zapisuje je w `corpus.jsonl`. Weryfikacja potwierdziła **dosłowną**
> zgodność z pobranymi dokumentami EMA (412/412, 0 zmyślonych fragmentów).

## Files

| Path | Description |
|---|---|
| `corpus.jsonl` | 412 chunks, per-chunk provenance schema (below), `language: "en"` |
| `extract_corpus.py` | Extraction script (EN PI PDF → chunked corpus) — EN-parametrized copy of the PL script |
| `fetch_pi.py` | Downloads the English Product Information PDFs from EMA into `epar_raw/` |
| `manifest.json` | medicine → brand_name → EPAR slug (derived from the verified `clinical-pl` `source_url`s) |
| `fetch_log.json` | Audit log of what was fetched (URL, bytes, sha256) vs skipped (with reason) |
| `RUNBOOK.md` | Exact commands + URL list to rebuild / refresh the corpus from scratch |
| `epar_raw/` | Source English PI PDFs — **not tracked** (third-party EMA content; see LICENSE) |

Both corpora use the same drug catalog. See `../clinical-pl/drug-catalog-EN.md`
and `-PL.md` (81 international nonproprietary names, or INN, across 9 NFZ drug programmes).

## Per-chunk schema

Identical to `clinical-pl/`, with `language: "en"`:

```json
{
  "text": "4.1 Therapeutic indications TAGRISSO as monotherapy is indicated for: ...",
  "source_authority": "EMA",
  "source_document_type": "SmPC / Product Information",
  "source_url": "https://www.ema.europa.eu/en/documents/product-information/tagrisso-epar-product-information_en.pdf",
  "medicine": "osimertinib",
  "brand_name": "TAGRISSO",
  "language": "en",
  "retrieved_at": "2026-06-06",
  "chunk_id": "EMA_osimertinib_en_0001",
  "license_note": "EMA reproduction policy; source attribution required"
}
```

## How this differs from the Polish pipeline

The English workflow follows `clinical-pl/extract_corpus.py`. Only the download
step and language-specific settings differ.

1. **Source documents.** EMA publishes one EPAR per centrally-authorised medicine with
   Product Information in every EU language. The PL corpus used the **Polish** PI; this
   corpus uses the **English** PI PDF of the *same* EPAR
   (`.../product-information/<slug>-epar-product-information_en.pdf`).
2. **Explicit fetch step.** `fetch_pi.py` downloads the English PIs into `epar_raw/`
   (the PL corpus assumed pre-downloaded PDFs in `chpl_raw/`). The brand→EPAR-slug
   `manifest.json` is derived directly from the verified `clinical-pl` `source_url`s,
   so no URL is guessed.
3. **Language-bound parsing tokens** (the only changes inside the extractor):
   - Annex boundary `ANEKS II` → `ANNEX II`
   - Section-6 tail `6. DANE FARMACEUTYCZNE` → `6. PHARMACEUTICAL PARTICULARS`
   - Running-header drop-line `CHARAKTERYSTYKA PRODUKTU LECZNICZEGO` → `SUMMARY OF PRODUCT CHARACTERISTICS`
   - Pharmaceutical-form strip keywords → English (`tablets`, `capsule`, `solution`, …)
   - `language: "en"`, `chunk_id` suffix `_en_` instead of `_pl_`
4. **Shared extraction rules.** Both versions keep only Annex I and drop
   boilerplate from section 6+ onwards. They split text at sentence boundaries
   into ~150-word passages (hard cap 255, min 80). Both sample proportionally
   by medicine and separately by section. The `SECTION_WEIGHT` setting gives
   clinical efficacy and pharmacology more weight. This logic is byte-for-byte
   identical to the Polish version.

The English and Polish corpora contain 412 and 418 passages respectively.
English passages range from a minimum of 80 words to a median of 161 and a
maximum of 255 (PL median 161). Both cover all 61 medicines. The most common
sections in both are 4.2 / 4.8 / 5.1 / 4.1 / 4.6.

## Provenance & anti-hallucination

- **Each passage's `text` comes directly from an EMA English PI PDF** in
  `epar_raw/`. An automated check matched **412/412** passages to continuous
  spans of source text after the extractor removed page numbers and running
  headers. No text was fabricated or paraphrased.
- **Every `source_url` was fetched.** The file `fetch_log.json` records each
  medicine's URL, byte count and sha256. Downloads covered 61/61 medicines, 0 skipped.
- **Every `brand_name` matches the source document and the PL corpus.** The
  check against the manifest found 0 brand mismatches.
- **No patient data / no protected health information (PHI).** SmPC documents
  describe medicines, including efficacy, dosing, adverse reactions,
  pharmacokinetics and aggregate trial data. They do not describe individuals.
  An automated pattern scan found 0 hits.

## Rebuild / refresh

See `RUNBOOK.md` for the exact two commands (`fetch_pi.py` then `extract_corpus.py`),
the venv setup (pymupdf), and the full list of EMA URLs. The build is fully
reproducible and auditable.

## License and source attribution

The same terms apply as for `clinical-pl/`. The corpus is governed by
`calibration/LICENSE`. The repository root licenses do **not** apply.

### Source text

Source text is derived from **EMA-published English** SmPC / Product Information documents.

EMA source text: © European Medicines Agency. EMA-published documents are reproduced and
distributed under EMA's content-reproduction policy, which permits reproduction and/or
distribution, in whole or in part, for non-commercial and commercial purposes, provided
that EMA is always acknowledged as the source.

### Compilation

Compilation, drug selection, extraction workflow, chunking, dataset structuring and
metadata: Łukasz Minarowski / navimed-umb.

No claim is made that the underlying SmPC source text is licensed under CC-BY-4.0,
CC-BY-NC-4.0, MIT, Apache-2.0 or any other open-source license.

> **This directory (`calibration/`) is governed by `calibration/LICENSE`, NOT by the
> repository's root CC-BY-4.0 / MIT licenses.**
