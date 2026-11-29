# Configuration & Data

## Environment Variables

All runtime configuration is read from `HMP_*` environment variables (defined in `headless_music_player/config.py`):

| Variable | Default (Docker) | Default (Local) | Description |
| :--- | :--- | :--- | :--- |
| `HMP_MUSIC_DIR` | `/app/music` | `./runtime/music` | Directory scanned for audio files. |
| `HMP_RUNTIME_DIR` | `/app/data` | `./runtime` | Directory for `state.json` and caches. |
| `HMP_HOST` | `0.0.0.0` | `0.0.0.0` | Bind address when running directly via Python. |
| `HMP_PORT` | `8000` | `8000` | HTTP port when running directly via Python. |
| `HMP_MAX_UPLOAD_MB` | `500` | `500` | Maximum upload size in megabytes. |

In Docker, Gunicorn binds to `0.0.0.0:8000` with **1 worker** and 4 threads (`--workers 1 --threads 4`). Exactly one worker process is required because the audio device and player state live in-process.

## Data Directory Layout

Mount `/app/data` to persist state across container restarts:

- `state.json` — Versioned, atomically written state containing the queue, current track, playback position, volume, repeat/shuffle modes, and selected audio output device.
- `cache/library.json` — Cached track metadata index.
- `cache/covers/` — Content-hashed cover art files.

## Healthcheck

The Docker image includes a built-in healthcheck polling `GET /api/health` on port `8000` every 30 seconds.
