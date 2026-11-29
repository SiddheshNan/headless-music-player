# Contributing to Headless Music Player

Thanks for helping. The project is small and early, so for anything bigger than a bug fix please open an issue first and describe what you want to change. It saves both of us a rewrite.

## Setup

You need Python 3.10+. Docker is only needed to build the image.

```bash
python -m venv .venv && source .venv/bin/activate
pip install -e ".[dev]"
python scripts/build_css.py            # downloads Tailwind + daisyUI into .tools/, builds app.css
python -m headless_music_player --dev  # http://localhost:8000, templates reload on change
```

Put some music in `runtime/music/`. Everything written at runtime (`state.json`, the cover cache) lands in `runtime/` and is gitignored. Set `SDL_AUDIODRIVER=dummy` to run without a sound card.

While changing templates or `static/js/app.js`, keep `python scripts/build_css.py --watch` running so new Tailwind classes end up in the CSS.

## Layout

```
headless_music_player/   the app
  app.py                 app factory: wires library, store, audio backend and engine to Flask
  config.py              Settings (HMP_* environment variables) and tuning constants
  engine.py              PlayerEngine: one thread runs every command and tick; publishes snapshots
  playqueue.py           PlayQueue: the queue model, no I/O
  store.py               state.json: versioned, atomic writes, migration
  audio/                 AudioBackend protocol, pygame backend, fake backend for tests
  library/               folder scan, tags, cover store, index cache
  web/                   JSON API, page views, request validation
  templates/, static/    Jinja templates, app.js, input.css (built to app.css)
tests/                   pytest; no sound card needed
scripts/build_css.py     Tailwind standalone CLI + daisyUI
scripts/build.py         release build
client/                  Flutter mobile companion app
docs/                    VitePress documentation site & DESIGN.md
```

[docs/DESIGN.md](docs/DESIGN.md) explains how the pieces fit. Read the relevant section before changing how something behaves, and update it in the same pull request when you do.

## Branches & Pull Requests

- Target the **`dev`** branch for all pull requests.
- `main` is the release branch; releases are tagged (`vX.Y.Z`) from `main`.

## Before you open a pull request

```bash
pytest
ruff check .
python scripts/build_css.py
npm --prefix docs run docs:build   # if you edited docs/
```

- Keep changes focused; one pull request per fix or feature.
- Match the code around you. Comments explain why, not what, and only where it isn't obvious.
- Only the engine changes playback or the queue. New behavior is an engine command with a test in `tests/test_engine.py` (fake backend, fake clock).
- Check every request field with the helpers in `web/validate.py`.
- The UI stays server-rendered: markup lives in templates, and `app.js` only sends actions and swaps in partials. No frontend framework or Node build.
- Audio output is mono on purpose.

## Releases

`python scripts/build.py` asks for the version, writes it into `headless_music_player/__init__.py` and `pyproject.toml`, builds the CSS and the Docker image. Pushing a `vX.Y.Z` tag publishes the image to GitHub Container Registry for `linux/amd64` and `linux/arm64`.

By contributing you agree that your work is licensed under the [MIT license](LICENSE).
