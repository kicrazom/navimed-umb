# Environment manifests

These dated records help researchers recreate the software and system settings
for a benchmark session or release. Start with the short version list below,
then check the full package list and operating system details.

## Files (2026-04-26 snapshot — release v0.1.0)

- `critical_versions_2026-04-26.txt` lists the main software versions,
  including Python, vLLM, PyTorch and HIP.
- `pip_freeze_2026-04-26.txt` records all packages installed in the vLLM
  virtual environment using `pip freeze`.
- `system_info_2026-04-26.txt` records the kernel, operating system distribution,
  ROCm runtime and CPU details from `uname`, `lsb_release`, `rocm-smi --version` and `lscpu`.

## Cited from

- `paper/v0.1-hardware-envelope.md` (top 8 critical versions)
- `benchmarks/methodology/hardware_context.md`
- `docs/sessions/2026-04-26-qwen36-vllm-envelope.md`

## Versioning

New records accompany model changes and ROCm/PyTorch/vLLM upgrades.
Earlier records remain in Git history.
