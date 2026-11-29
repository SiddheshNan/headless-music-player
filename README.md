<p align="center"><img src="assets/logo.svg" width="96" alt="Headless Music Player logo"></p>

<h1 align="center">Headless Music Player</h1>

<p align="center">Play music on a headless Raspberry Pi or Linux PC, and control it from any browser on your network.</p>

<p align="center">
  <a href="https://github.com/SiddheshNan/headless-music-player/actions/workflows/ci.yml"><img src="https://github.com/SiddheshNan/headless-music-player/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://github.com/SiddheshNan/headless-music-player/releases"><img src="https://img.shields.io/github/v/release/SiddheshNan/headless-music-player?include_prereleases" alt="Release"></a>
  <a href="https://github.com/SiddheshNan/headless-music-player/pkgs/container/headless-music-player"><img src="https://img.shields.io/badge/ghcr.io-amd64%20%7C%20arm64-blue" alt="GHCR"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="License"></a>
</p>

<p align="center">
  <a href="docs/getting-started.md">Documentation</a> ·
  <a href="docs/DESIGN.md">Design</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>

> **Status: early.** It works, but expect rough edges and breaking changes before 1.0.

The audio comes out of the Pi or PC itself (3.5 mm jack, USB DAC, or HDMI). Your phone or laptop is only the remote control, so playback keeps going when you close the page.

---

## Key Features

- **One Small Container:** Multi-arch GHCR images (`linux/amd64` and `linux/arm64`) with no database and no Node.js at runtime.
- **Global Play Queue:** Play, pause, seek, next/previous, play next, shuffle, and repeat (`off`, `all`, `one`).
- **Local Library & Uploads:** Scans `.mp3`, `.flac`, `.ogg`, and `.wav` files (including subfolders) with metadata, cover art, search, and drag-and-drop browser uploads.
- **Volume Normalization:** Background BS.1770 LUFS analysis keeps tracks at a consistent loudness.
- **Output Switching & Boot Resilience:** Pick your 3.5 mm jack, HDMI, or USB DAC from Settings; if a sound card appears late at boot, the engine waits and starts playing once it's ready.
- **Power-Cut Recovery:** Atomically persists queue, current track, playback position, and volume in `state.json`.
- **Fast Web UI + Mobile Client:** Server-rendered Jinja + Tailwind/daisyUI interface (light and dark), plus a Flutter mobile companion in [`client/`](client/).
- **Mono Output:** Intentional mono playback for single-speaker setups.

---

## Quick Start

You need a Raspberry Pi running 64-bit Raspberry Pi OS (or any Linux PC with ALSA) and Docker.

### Docker Compose (Recommended)

```yaml
services:
  headless-music-player:
    image: ghcr.io/siddheshnan/headless-music-player:latest
    container_name: music-player
    restart: unless-stopped
    ports:
      - "8000:8000"
    devices:
      - /dev/snd
    group_add:
      - audio
    volumes:
      - ./music:/app/music
      - ./data:/app/data
```

```bash
mkdir -p music data && cp /path/to/your/songs/* music/
docker compose up -d
```

### Docker Run

```bash
docker run -d \
  --name music-player \
  --restart unless-stopped \
  -p 8000:8000 \
  --device /dev/snd \
  --group-add audio \
  -v "$(pwd)/music:/app/music" \
  -v "$(pwd)/data:/app/data" \
  ghcr.io/siddheshnan/headless-music-player:latest
```

Open `http://<device-ip>:8000`. Add songs via the **Upload** button, or copy them into `music/` and press **Rescan**. If you hear nothing, check the host's output and levels with `alsamixer`.

---

## Configuration

| Variable | Default (Docker) | Description |
| :--- | :--- | :--- |
| `HMP_MUSIC_DIR` | `/app/music` | Folder scanned for audio files |
| `HMP_RUNTIME_DIR` | `/app/data` | Folder for `state.json` and cover art cache |
| `HMP_MAX_UPLOAD_MB` | `500` | Maximum browser upload size (MB) |

> **Security note:** There is no login—anyone who can reach port `8000` can control playback. Keep it on your private network or behind a VPN/reverse proxy ([SECURITY.md](SECURITY.md)).

---

## Current Limitations

- Designed for **single-host local network** playback (one Gunicorn worker owns the sound card).
- No multi-room sync or user authentication built in.
- Output is **mono** by design.

---

## Development

You need Python 3.10+. No Node.js is required for the server—the CSS is built with the Tailwind standalone CLI downloaded by `scripts/build_css.py`.

```bash
python -m venv .venv && source .venv/bin/activate
pip install -e ".[dev]"
python scripts/build_css.py
python -m headless_music_player --dev   # http://localhost:8000
pytest
```

To preview the VitePress documentation site locally:

```bash
npm --prefix docs install
npm --prefix docs run docs:dev
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for branch conventions (`dev` for PRs, `main` for releases) and [docs/DESIGN.md](docs/DESIGN.md) for architecture details.

---

## Contributing & License

Issues and pull requests are welcome on the `dev` branch. Please follow the [Code of Conduct](CODE_OF_CONDUCT.md) and report security issues privately per [SECURITY.md](SECURITY.md).

Licensed under the [MIT License](LICENSE).
