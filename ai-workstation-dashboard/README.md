# AI Workstation Dashboard · v1.2.0
This dashboard helps operators monitor a local AI workstation in real time.
It supports multiple AMD graphics cards through ROCm. Check the requirements
below, then use the startup instructions under the preview.
Built for Ryzen 9 9950X3D + 2× Radeon AI PRO R9700 + Kubuntu 24.04.

## Dashboard Preview
<p align="center">
  <img src="assets/Screenshot_AI_Workstation_Dashboard.png" alt="AI Workstation Dashboard" width="1200"/>
</p>

On Ryzen 9 9950X3D + 2× Radeon AI PRO R9700 + Kubuntu 24.04, run `./start.sh`.
If the Python virtual environment is missing, `start.sh` runs `setup.sh` automatically.
Open **http://localhost:8666** in your browser.

> The default port is 8666. The originally proposed port 6666 falls within
> the 6665–6669 IRC range. Chrome and Firefox block that range
> (`ERR_UNSAFE_PORT`), so the browser cannot reach the dashboard there.

## Configuration (environment variables)

| Variable         | Default                  | Meaning                          |
|------------------|--------------------------|----------------------------------|
| `DASHBOARD_HOST` | `0.0.0.0`                | Bind address                     |
| `DASHBOARD_PORT` | `8666`                   | HTTP/WS port                     |
| `QDRANT_URL`     | `http://127.0.0.1:6333`  | Qdrant probe base URL            |
| `VLLM_HOST`      | `127.0.0.1`              | Host used when probing vLLM      |
| `VLLM_PORTS`     | *(empty)*                | Extra ports to probe even if no process is running (shown as DOWN). Live `vllm serve` instances are **discovered automatically** — no configuration needed. |

## What it monitors

- **Compute channels.** Each gauge (CPU, GPU 0, GPU 1, integrated GPU or iGPU)
  shows utilisation % and temperature, with a 60 s load history underneath.
  Each unit has a colour (blue / teal / violet / sea green).
  The general thresholds (>75 % or >65 °C for amber, >90 % or >80 °C for red)
  override these colours. See the changelog for the CPU thresholds and the
  power check used to distinguish GPU activity from idle waiting.
- **Model → GPU.** Labels under each card identify all models it serves.
  Each vLLM service also has a `GPU n` label. The dashboard reads assignments
  from `rocm-smi --showpidgpus`, falling back to `HIP_VISIBLE_DEVICES`.
  It shows `GPU ?` if it cannot identify the card.
- **VRAM.** Each card shows used and total graphics memory. Memory alerts
  are independent of temperature.
- **AI Services.** The panel lists Qdrant (:6333) collections and point counts.
  It detects running vLLM instances from the process list and shows their
  status, port, model and cards.
- **Network.** Separate download and upload charts show 60 s of activity
  and adjust units automatically (B/s → KB/s → MB/s). Only physical interfaces
  count. Traffic between local services stays off the charts.
- **Memory / Storage / Processes.** The dashboard shows RAM and swap use,
  space used on each volume and the processes using the most CPU time.

## Architecture

```
.venv/                     ← isolated Python environment
backend/
  server.py                ← FastAPI + psutil + rocm-smi
  requirements.txt
  frontend/
    index.html             ← self-contained dashboard (no build step)
setup.sh                   ← creates venv, installs deps
start.sh                   ← launches server from venv
ai-dashboard.service       ← systemd unit for autostart
```

## Endpoints

| Endpoint           | Description                        |
|--------------------|------------------------------------|
| `GET /`            | Dashboard UI                       |
| `GET /api/snapshot`| Single JSON snapshot (polling)     |
| `GET /api/services`| AI services health only (Qdrant/vLLM) |
| `WS /ws`           | Real-time stream (1s ticks)        |

## Access from other devices

By default, the server listens on `0.0.0.0:8666`. The settings above control the address and port.

```
- Local: http://localhost:8666
- Network: http://<host-ip>:8666
```

## Autostart with systemd

```bash
sudo cp ai-dashboard.service /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now ai-dashboard

# Check status:
sudo systemctl status ai-dashboard

# View logs:
journalctl -u ai-dashboard -f
```

## Requirements

- Python 3.10+ with `python3-venv`
- `rocm-smi` for GPU metrics (optional, the dashboard works without it)

```bash
# If python3-venv is missing:
sudo apt install python3-venv

# For GPU support:
sudo apt install rocm-smi-lib
```

## Updating

```bash
cd ~/ai-dashboard
.venv/bin/pip install --upgrade -r backend/requirements.txt
sudo systemctl restart ai-dashboard   # if using systemd
```

## Changelog

### v1.5.0 — 2026-07-14
- **The dashboard no longer relies on `GPU use (%)` alone.** A resident vLLM
  engine can keep the GPU queue busy even with no requests. The driver reports
  100 %, which used to trigger a red warning on an idle card. The table shows
  readings from GPU 0 (R9700, 300 W cap, sysfs @0.4 s).

  | state | busy % | power | temp |
  |---|---|---|---|
  | idle-spin (2 engines resident, no requests) | **100 %** | 94–107 W (≤36 % of cap) | 65 °C |
  | real work (parallel bge-m3 embedding burst) | **100 %** | up to 304 W (100 % of cap) | 67 °C |

  The busy % reading was 100 in both states. The dashboard treats a high
  busy % as work only when the GPU draws ≥50 % of its power cap.
  This threshold (`POWER_ACTIVE_FRAC`) lies between the observed idle ceiling
  of 0.36 and the working level of ≈1.0.
- **Power readings.** Each ring shows watts and the share of the power cap,
  with a `working` or `idle-spin` label. Idle waiting dims the usual colour.
  The dashboard still displays `use %`.
- **Temperature thresholds vary by component.** The old 65 °C warning could
  trigger on an idle 9950X3D. Its control temperature (Tctl) is 60–70 °C at
  idle and throttling starts at ~95 °C. The CPU thresholds are now 85 °C
  for elevated and 95 °C for critical. Heat triggers alerts independently of power.
- The iGPU reports socket power without a cap, so its power row is hidden.

### v1.4.0 — 2026-07-14
- **Model → GPU mapping.** `rocm-smi --showpidgpus` maps process IDs to cards.
  The dashboard checks `vllm serve` and its children because the `VLLM::EngineCore`
  child holds the GPU context. It falls back to `HIP_VISIBLE_DEVICES` from
  `/proc/<pid>/environ` and shows `GPU ?` if the assignment is unknown.
  The "GPU(s)" column in `rocm-smi --showpids` only counts devices.
- **Automatic discovery.** New `vllm serve` instances appear on any port.
  The reranker on :8103 appeared during testing without a code change.
  Discovery and optional `VLLM_PORTS` replaced `VLLM_EMBED_URL` / `VLLM_CHAT_URL`.
  A running process shows `LOADING` until its API responds.
- **Panel colours.** See the design note in `index.html`. The palette assigns
  4 colours to channels, 2 to states and 1 to status. Each OKLCH colour has
  two shades, with contrast checked against the actual background
  (marks ≥3:1, text ≥6.7:1).
- **Alert colours.** Inline colour settings took precedence over `.chan.critical`,
  leaving a card at 100 % / 84 °C teal. Assigning colours through classes
  allows the red warning to override them.
- VRAM bars carry their own thresholds (a hot card with 14 % VRAM no longer shows a red memory bar).

### v1.3.0 — 2026-07-14
- **Load rings replace tables.** The rings (CPU, GPU 0, GPU 1, iGPU) show
  utilisation and temperature. They replace separate CPU temperature and GPU
  panels and duplicate CPU readings.
- **Channel and alert colours.** Amber and red override the usual blue, teal,
  purple and sea green on tinted panels. The dataviz `validate_palette.js`
  checked each colour against `#101828` for lightness, chroma, separation
  under colour vision deficiencies and ≥3:1 contrast.
- **vLLM ×2.** Separate checks cover the embedder (:8101, `VLLM_EMBED_URL`)
  and the generation model (:8102, `VLLM_CHAT_URL`). This retired `VLLM_URL`.
- **Network throughput.** The dashboard sums data transferred in bytes/s
  over physical interfaces only and scales display units automatically.
  Including `lo` previously counted local RAG traffic (vLLM/Qdrant over
  127.0.0.1) as network traffic. Separate cards show 60 s trends.
- Layout fits one screen (1400×1000) without scrolling.

### v1.2.0 — 2026-07-14
- **Port 8000 → 8666.** Configure the port and address with `DASHBOARD_PORT` /
  `DASHBOARD_HOST`. The settings in `server.py` apply to `start.sh`, the systemd
  unit and the frontend. Browsers block 6666 in the IRC port range.
- **AI Services panel.** Qdrant collection and point counts and vLLM model
  status come from `GET /api/services`. The cache lasts 5 s. Overrides use
  `QDRANT_URL`/`VLLM_URL`.
- **Backend.** Blocking collectors (psutil/rocm-smi/urllib) moved off the
  event loop with `asyncio.to_thread`. A shared cache means N WebSocket
  clients no longer trigger N× rocm-smi per tick. CORS now allows only GET.
- **Frontend.** Offline system fonts replaced the Google Fonts CDN.
  The WebSocket URL now uses `location.host` instead of a fixed `:8000`.
  Colours indicate utilisation (green→amber→red). This release also removed
  decorative gradients and added HTML escaping for dynamic strings.

### v1.1.1 — 2026-05-26
- **Network panel.** A cyan TX (upload) 60s chart now sits below the amber
  RX (download) chart. Independent scales keep low activity readable.
  The v1.1.0 README described both directions, although only RX appeared.

### v1.1.0 — 2026-05-20
- The **Network / Download** panel shows RX/TX throughput (MB/s), an automatically
  scaled 60s download chart and link details (interface, state, negotiated speed).
  The backend uses `get_network()` with `psutil.net_io_counters`.

### v1.0.0
- The initial dashboard monitored CPU use and temperature, RAM/Swap, disk use,
  GPUs (multi-GPU ROCm) and leading processes. It used FastAPI and WebSocket
  with a self-contained frontend.
