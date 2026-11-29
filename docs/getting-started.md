# Getting Started

Headless Music Player plays audio directly from the machine it runs on (a Raspberry Pi's 3.5 mm jack, HDMI, or USB DAC, or a Linux PC's sound card). Your phone or laptop acts purely as a remote control—playback continues even when you close the browser.

> **Status:** Early (pre-1.0). Expect rough edges and occasional breaking changes.

## Prerequisites

- **Hardware**: A Raspberry Pi (Pi 3, 4, or 5 running 64-bit Raspberry Pi OS) or any Linux PC (`amd64` / `arm64`) with ALSA (`/dev/snd`).
- **Software**: Docker and Docker Compose.

## Quick Start with Docker Compose (GHCR)

Create a folder for your setup and download `docker-compose.yml` (or copy the snippet below):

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

Add some music and start the container:

```bash
mkdir -p music data
cp /path/to/your/songs/* music/
docker compose up -d
```

Open `http://<device-ip>:8000` in any browser on your local network.

## Local Development (Without Docker)

You need Python 3.10+. No Node.js is required for the server—CSS is compiled via the standalone Tailwind CLI downloaded by `scripts/build_css.py`.

```bash
git clone https://github.com/SiddheshNan/headless-music-player.git
cd headless-music-player
python -m venv .venv && source .venv/bin/activate
pip install -e ".[dev]"
python scripts/build_css.py
python -m headless_music_player --dev
```

If you are developing on a machine without a sound card (or in CI), set `SDL_AUDIODRIVER=dummy`:

```bash
SDL_AUDIODRIVER=dummy python -m headless_music_player --dev
```

Run tests and linting with:

```bash
pytest
ruff check .
```
