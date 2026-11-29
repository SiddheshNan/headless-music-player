# Docker & GHCR Deployment

Pre-built multi-architecture Docker images are published to the GitHub Container Registry (GHCR) on every tagged release:

- **Registry**: `ghcr.io/siddheshnan/headless-music-player`
- **Architectures**: `linux/amd64` (PC / x86_64) and `linux/arm64` (64-bit Raspberry Pi OS on Pi 3, 4, 5)
- **Tags**: `latest`, `X.Y`, `X.Y.Z` (e.g., `0.2.0`)

::: info Production Images Only
Only tagged releases are published to GHCR. If you want to test unreleased changes from `dev`, build locally with `docker compose -f docker-compose.dev.yml up -d --build`.
:::

## Docker Compose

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

## Docker Run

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

## Updating

```bash
docker compose pull
docker compose up -d
```

Your queue, volume, and cover art cache in `./data` are preserved across updates.

## Audio Hardware & Troubleshooting

### Selecting an Output Device
Open **Settings** in the web UI to switch between `System default` and any ALSA output device detected by SDL (3.5 mm headphone jack, HDMI, or USB DAC).

### No Sound on Raspberry Pi
1. Verify the host sees your sound card:
   ```bash
   aplay -l
   ```
2. Check host volume and unmute channels using `alsamixer`.
3. Ensure `/dev/snd` is passed to the container and `audio` is in `group_add`.

### USB DAC Appears Late at Boot
If your USB DAC takes a few seconds to initialize after power-on, the engine automatically retries opening the configured audio device every 5 seconds until it becomes available.

### Desktop Linux (PipeWire / PulseAudio)
The container uses `SDL_AUDIODRIVER=alsa` by default. If your desktop Linux host exclusively locks `/dev/snd` via PipeWire/PulseAudio, you may need to configure ALSA passthrough or select the appropriate ALSA device in Settings.

## Network Security

Headless Music Player has **no authentication**—anyone who can reach port `8000` can control playback, modify the queue, and upload files.

- Keep it on your trusted local network.
- Do **not** port-forward `8000` to the public internet.
- For remote access, put it behind a VPN (such as Tailscale or WireGuard) or an authenticated reverse proxy.
