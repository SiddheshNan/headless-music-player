# HTTP & JSON API

All API endpoints are served under `/api` by `headless_music_player/web/api.py`.

## System & State

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/health` | Healthcheck endpoint returning `200 OK`. |
| `GET` | `/api/state` | Current engine snapshot (status, position, current track, queue, modes, versions). |

## Playback

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `POST` | `/api/playback/play` | Start playback (optionally a specific `track_id` or `entry_id`). |
| `POST` | `/api/playback/toggle` | Toggle between play and pause. |
| `POST` | `/api/playback/pause` | Pause playback. |
| `POST` | `/api/playback/stop` | Stop playback and rewind. |
| `POST` | `/api/playback/next` | Advance to the next track in the queue. |
| `POST` | `/api/playback/prev` | Restart current track (>3s in) or go to previous track. |
| `POST` | `/api/playback/seek` | Seek to a position in seconds/ms. |
| `POST` | `/api/playback/volume` | Set user volume (`0.0` – `1.0`). |

## Library

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/library` | List all indexed tracks in the library. |
| `POST` | `/api/library/rescan` | Trigger a rescan of `HMP_MUSIC_DIR`. |
| `POST` | `/api/library/upload` | Upload audio files (`multipart/form-data`). |
| `GET` | `/api/library/covers/<name>` | Fetch a cached cover art image. |

## Queue

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/queue` | Get the current queue entries. |
| `POST` | `/api/queue` | Replace or update queue state. |
| `POST` | `/api/queue/add` | Add a track to the queue (append or play next). |
| `DELETE` | `/api/queue/<entry_id>` | Remove an entry from the queue by its entry ID. |
| `POST` | `/api/queue/clear` | Clear all entries from the queue. |
| `POST` | `/api/queue/shuffle` | Toggle or set shuffle mode. |
| `POST` | `/api/queue/repeat` | Set repeat mode (`off`, `all`, `one`). |
| `POST` | `/api/queue/play-all` | Queue the entire library (optionally shuffled) and start playing. |

## Settings & Audio Outputs

| Method | Endpoint | Description |
| :--- | :--- | :--- |
| `GET` | `/api/settings` | Read current player settings (normalization, output device). |
| `POST` | `/api/settings` | Update player settings. |
| `GET` | `/api/audio/outputs` | List available ALSA/SDL audio output devices. |
