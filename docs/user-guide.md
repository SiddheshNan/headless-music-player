# User Guide

## Library & Uploads

Headless Music Player scans `HMP_MUSIC_DIR` (default `/app/music` in Docker) for `.mp3`, `.flac`, `.ogg`, and `.wav` files, including subfolders.

- **Metadata & Cover Art**: Embedded tags (title, artist, album, duration) and cover art are indexed and cached automatically.
- **Browser Uploads**: Click **Upload** in the web UI to drag and drop songs from your phone or laptop with per-file progress.
- **Rescan**: If you copy files directly into the `music/` folder on disk, press **Rescan** to pick them up.

## Queue & Playback

There is one global play queue shared across all connected browsers:

- **Play / Pause / Seek / Next / Previous**: Standard transport controls. Pressing **Previous** more than 3 seconds into a track restarts it.
- **Play Next & Add to Queue**: Insert tracks right after the current song or append them to the end.
- **Shuffle**: Toggles between insertion order and a shuffled play order (keeping the current track first). Turning shuffle off restores the original insertion order.
- **Repeat**: Cycles through `off`, `all`, and `one`.

## Volume Normalization (LUFS)

A background analyzer measures track loudness using BS.1770 LUFS (`miniaudio` + `numpy`). When enabled on the **Settings** page, the player automatically scales playback gain per track so songs play at a consistent loudness.

## Mono Output

By design, `PygameBackend` opens the mixer in **mono** (44.1 kHz, 16-bit), making it ideal for single-speaker Raspberry Pi setups.

## Mobile Companion Client

A Flutter mobile companion app lives in `client/` in the repository, providing native mobile remote control over the same HTTP/JSON API.
