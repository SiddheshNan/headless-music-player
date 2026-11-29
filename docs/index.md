---
layout: home

hero:
  name: "Headless Music Player"
  text: "Your Pi or PC, controlled from any browser."
  tagline: Play local music through your Raspberry Pi or Linux machine's speakers—no screen required, no database, one Docker container.
  image:
    src: /logo.svg
    alt: Headless Music Player
  actions:
    - theme: brand
      text: Get Started
      link: /getting-started
    - theme: alt
      text: Docker & GHCR
      link: /deployment
    - theme: alt
      text: View on GitHub
      link: https://github.com/SiddheshNan/headless-music-player

features:
  - title: One Small Container
    details: Multi-arch GHCR images (linux/amd64 and linux/arm64) for Raspberry Pi and Linux PCs. No database and no Node at runtime.
  - title: Persistent Queue & State
    details: Picks up right where you left off after a restart or power cut—queue, track, position, and volume are saved atomically.
  - title: Loudness Normalization
    details: Background BS.1770 LUFS analysis levels out track volumes automatically so you never have to reach for the volume knob.
  - title: Flexible Audio Output
    details: Switch between the 3.5 mm jack, HDMI, or a USB DAC directly from the Settings page, with automatic boot-time retry.
  - title: Browser & Mobile Control
    details: Fast server-rendered web UI for phones and desktops (light & dark), plus a Flutter mobile companion client.
  - title: Drag-and-Drop Uploads
    details: Upload .mp3, .flac, .ogg, and .wav files straight from your phone or laptop with per-file progress.
---
