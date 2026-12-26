# NaviMed-UMB

[![License: CC BY 4.0](https://img.shields.io/badge/License-CC_BY_4.0-lightgrey.svg)](https://creativecommons.org/licenses/by/4.0/)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.19851346.svg)](https://doi.org/10.5281/zenodo.19851346)
[![Version](https://img.shields.io/badge/version-0.5.2-blue.svg)](https://github.com/kicrazom/navimed-umb/releases/tag/v0.5.2)

NaviMed-UMB is a reproducible benchmark for researchers who want to run language
models locally for work with Polish clinical text. Start with the
**[NaviMed-UMB dashboard](https://kicrazom.github.io/navimed-umb/)**.
Its interactive table shows which models load and how much memory they need.
These limits define the hardware envelope. The dashboard also links to model cards and methods.

The benchmark runs on a consumer AMD RDNA 4 workstation (2× Radeon AI PRO R9700,
gfx1201) using ROCm 7.2 and vLLM 0.19.
The tests measure system performance and do not assess clinical accuracy.

The project began as a workstation engineering log. It now supports forthcoming
papers on methodology, quantization and clinical AI. Quantization reduces the
precision used to store model weights. The workstation is the first layer (L1) of a
three-layer design (workstation → retrieval → arena) for medical AI under local control.

**How the tests work.** Tier-A tests use n = 10 repetitions for each
`(quant, TP, N)` combination. These settings specify the weight format, the number
of graphics cards (GPUs) and the number of simultaneous requests. Tensor parallelism
(TP) divides the work within each model layer across the GPUs. Each repetition starts a fresh process, with a cooldown between runs.
The summaries use medians. Earlier Tier-0 runs were exploratory single measurements
(see [`METHODOLOGY.md`](METHODOLOGY.md) §7.4–7.5).
Comparisons use two-sided Mann–Whitney U tests and report effect sizes.
The Holm–Bonferroni correction accounts for tests at all eight request counts,
including N = 1 (`METHODOLOGY.md` 1.9, §7.4).

> **Security note.** Keep secrets and patient data out of workstation records,
> public benchmarks and external releases. The repository uses `detect-secrets`
> before commits and requires an embargo classification for each artifact
> (`METHODOLOGY.md` §11). These safeguards do not establish that every
> historical artifact was checked.

## What's inside

| Directory | What it holds |
|---|---|
| [`bom/`](bom/) | Hardware bill of materials, power topology, UPS integration, PCIe map |
| [`environment/`](environment/) | Dated software/system manifests (pip freeze, ROCm, kernel) for reproducibility, plus sanity-test JSONs and coherence-probe outputs per release campaign |
| [`benchmarks/`](benchmarks/) | vLLM / ROCm benchmark harness (Phase 1 envelope + Phase 2 scaling sweep), methodology, plotting scripts, and per-model results (`benchmarks/results/` is gitignored — embargo-protected per §11) |
| [`scripts/`](scripts/) | Orchestration scripts: `sanity_sweep_pllum70b_awq.sh` (three-stage Gate 1/2/3 runner), `kill_port.sh` (process-isolated cleanup), `_env.sh` (gfx1201 env vars) |
| [`calibration/`](calibration/) | Polish clinical SmPC corpus (published on HuggingFace), its English counterpart, and quantization scripts — separately licensed |
| [`ai-workstation-dashboard/`](ai-workstation-dashboard/) | Real-time CPU/GPU monitoring (FastAPI + psutil + rocm-smi) |
| [`docs/sessions/`](docs/sessions/) | Long-form engineering session reports and debugging logs (one per substantive session) |
| [`logbook/`](logbook/) | Short chronological build-diary entries (one per day of substantive activity) |
| `history/` (local only) | Layer 1 raw session logs imported from external assistants (Claude, GPT) — append-only, gitignored |
| `literature/` (local only) | Source-of-truth references for papers and tools cited in the project — gitignored |
| `logs/` (local only) | Per-run sweep logs (gitignored; embargo-protected) |

## Key documents

- [`METHODOLOGY.md`](METHODOLOGY.md) version 1.9 (2026-10-08) describes Phase 1 (hardware limits) and Phase 2 (varying the number of simultaneous requests). It explains what the checks can establish (§8) and the §11.1/§11.2/§11.3 embargo rules for the 21-model suite. Cross-stack work remains deferred to v0.7 (§4.7).
- [Reproduce](site/reproduce.html) lists exact software versions, required environment variables and kernel parameters.
- [`RELEASES.md`](RELEASES.md) covers v0.1.0 → v0.5.2 and releases between versions. These include the 2026-05-23 public Llama-PLLuM-70B AWQ release and the 2026-05-26 Run-3 consumer-GPU 8B/12B AWQ release. AWQ uses model activations to guide weight quantization.
- [`CITATION.cff`](CITATION.cff) gives the preferred citation, also available through GitHub's "Cite this repository".
- [`AI_USAGE_DISCLOSURE.md`](AI_USAGE_DISCLOSURE.md) describes the use of generative AI, including local proofreading with Bielik-11B in May 2026.

## Platform at a glance

AMD Ryzen 9 9950X3D · 2× GIGABYTE Radeon AI PRO R9700 32 GB (gfx1201, RDNA 4) ·
96 GB DDR5-6000 · Kubuntu 24.04 · ROCm 7.2.0 · vLLM 0.19.0+rocm721 ·
PyTorch 2.10.0+git8514f05 · transformers 5.8.1 (v0.3+ protocol).

The processor (CPU) and GPUs communicate over **PCIe Gen4 x8/x8, measured on the root ports**.
The x16 reading refers to a connection inside each card.
See [`bom/pci-topology.md`](bom/pci-topology.md).

The benchmark campaigns used kernel 6.17 (the April manifest records 6.17.0-22-generic).
The 2026-08-23 cooling study used kernel 7.0.0-30 and an NL-LC1-42 all-in-one
liquid cooler (AIO). The cooler change on 2026-08-23 made no measurable thermal
difference under sustained load on all cores ([`bom/cooling-test/report.md`](bom/cooling-test/report.md)).
See [`bom/readme.md`](bom/readme.md) for the parts list and power connections.
The dated software records are in [`environment/`](environment/).
The full pip freeze dates from 2026-04-26, before the transformers 5.8.1 update.

The campaign used `quiet splash` with `GRUB_CMDLINE_LINUX` empty (§3.1a).
Since 2026-08-30, `throughput_sweep_v0.3.py` records `kernel_cmdline` for each run
and redacts `root=UUID=` and `BOOT_IMAGE=`. Earlier records remain unchanged.
[Reproduce](site/reproduce.html) and [`METHODOLOGY.md`](METHODOLOGY.md) §2.1
give the firmware context. The original concurrent runs used BIOS 1715.
The single-request reference used BIOS 2202, so the comparison spans different firmware versions.

## Public artifacts

- **Ten Hugging Face model cards.** The Llama-PLLuM-70B family
  (`mozarcik/Llama-PLLuM-70B-{base,instruct,chat}-{2412,2508,2512}-awq`, 8 variants)
  targets 2× R9700 / TP=2. The two Run-3 variants released 2026-05-26 each fit on
  a single R9700. They are `mozarcik/Llama-PLLuM-8B-chat-2512-awq` (Llama 3.1 base)
  and `mozarcik/PLLuM-12B-chat-2512-awq` (Mistral-Nemo base).
  To the author's knowledge, these are the first public AWQ W4A16 quantizations
  of each variant with native vLLM support. See [`huggingface.co/mozarcik`](https://huggingface.co/mozarcik).
  The corrected [Bielik-11B-v3.0-Instruct-AWQ entry](site/results.html) credits
  SpeakLeash for the AWQ checkpoint (revision `0de6dd1`). The project did not quantize it.
- **One Hugging Face dataset.** [`mozarcik/clinical-pl-smpc-awq-calibration`](https://huggingface.co/datasets/mozarcik/clinical-pl-smpc-awq-calibration)
  contains 418 Polish *Charakterystyka Produktu Leczniczego* (ChPL / SmPC) passages
  from EMA, each ~512 tokens (units of text processed by a model).
  The passages cover 61 medicines from a catalog of 81 international nonproprietary
  names (INN) across 9 NFZ drug programmes. The focus is pulmonology and thoracic
  oncology. The corpus contains no protected health information (PHI).
  Researchers can reuse it to calibrate quantization for Polish clinical text.
- **One companion tool.** [`kicrazom/leChatonFat4Navi`](https://github.com/kicrazom/leChatonFat4Navi)
  is an AMD fork of leChatonFat. It provides local models for the Opencode coding agent
  on 2× R9700. It supports llama.cpp (ROCm / Vulkan, GGUF), SGLang and vLLM
  (safetensors), SearXNG search and MCP tools. Tool calls were tested with Bielik-11B-v3.1.
  Its measurements fall outside the benchmark. See its README and the
  [Harness page](https://kicrazom.github.io/navimed-umb/lechat.html).
- **One LinkedIn announcement** ([activity 7464059097575907328](https://www.linkedin.com/posts/lukasz-minarowski-73b3233b_navimed-umb-hardware-envelope-studies-for-activity-7464059097575907328)).
- **One Zenodo deposit.** The concept DOI [10.5281/zenodo.19851346](https://doi.org/10.5281/zenodo.19851346) resolves to the latest version. The current version is v0.5.2 at [10.5281/zenodo.24206670](https://doi.org/10.5281/zenodo.24206670). Earlier releases include v0.5.1 at [10.5281/zenodo.22070559](https://doi.org/10.5281/zenodo.22070559), v0.5.0 at [10.5281/zenodo.21207763](https://doi.org/10.5281/zenodo.21207763) and v0.4.0 at [10.5281/zenodo.20364953](https://doi.org/10.5281/zenodo.20364953).

## Status

The current release, **v0.5.2** (2026-11-13), updates the methodology and documentation.
The release incorporates METHODOLOGY 1.8 and 1.9. The updated protocol sums
power across cards during generation, defines the eight-point Holm family
and corrects the Bielik model list.
The release also records kernel parameters for each run, completes the missing
N = 1 measurements and adds a companion [Harness](https://kicrazom.github.io/navimed-umb/lechat.html)
page. No new public benchmark results; the §11.2/§11.3 embargo is unchanged.

The previous release, **v0.5.1** (2026-08-23), corrected the PCIe description and
reported the CPU cooling study. See [`RELEASES.md`](RELEASES.md) for the full history.

The 2026-08-23 CPU-cooling A/B/C study ([`bom/cooling-test/`](bom/cooling-test/))
compared an air tower with a 420 mm AIO. One run without radiator airflow was
invalid and remains only as a negative control. Both coolers performed similarly
under sustained load on all cores. The **PCIe correction** ([`bom/pci-topology.md`](bom/pci-topology.md))
documents symmetric x8/x8 Gen4 links at the CPU root ports. The earlier "full x16 each"
reading came from inside the cards. The release also added bilingual hardware
documentation, a fan efficiency page and [`scripts/deploy-site.sh`](scripts/deploy-site.sh)
for reproducible GitHub Pages deployments.

Throughput measures the rate of text generation. Latency measures how long a request takes.
Per-N throughput/latency/power numbers remain embargoed
§11.2/§11.3 pending paper acceptance; engineering envelope, methodology, and site
documentation are public.

## AI assistance

The author uses cloud language models (Anthropic Claude, OpenAI GPT, Google Gemini)
to coordinate work, analyze results, write code, draft text and review changes.
The author also uses open-weight models on the project's R9700 hardware to proofread Polish text.
AI tools do not produce measurements. Every number comes from instrumented runs
on the workstation. The author alone is responsible for experimental design,
hardware configuration, empirical results and scientific claims.
[`AI_USAGE_DISCLOSURE.md`](AI_USAGE_DISCLOSURE.md) records which tools were used,
when and for what purpose. The `Co-Authored-By` trailers in the Git history
identify contributions to individual changes.

## License

The repository uses **dual licensing**.

- The [MIT License](LICENSE-CODE) covers **code**.
- [CC BY 4.0](LICENSE) covers **documentation, methodology, lab logs and benchmark findings**.
- **The `calibration/` dataset** derives from third-party regulatory documents
  (EMA-published SmPC). [`calibration/LICENSE`](calibration/LICENSE) governs its use.
  The root CC-BY-4.0 / MIT licenses **do not apply** to this dataset.

## Author

**Łukasz Minarowski, MD, PhD**
Department of Respiratory Physiopathology
Medical University of Białystok, Poland
ORCID: [0000-0002-2536-3508](https://orcid.org/0000-0002-2536-3508)
Email: lukasz.minarowski@umb.edu.pl

---

*The project aims to check each change before commit, document it in
`logbook/` and `docs/sessions/`, or explicitly classify it under the embargo policy.
For a humorous illustration of LLM benchmarking, see
[`benchmarks/assets/battle_of_LLM_models_gemini.png`](benchmarks/assets/battle_of_LLM_models_gemini.png).*
