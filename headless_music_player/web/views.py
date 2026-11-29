"""Server-rendered page and the partials the page script swaps in."""

import socket

import segno
from flask import Blueprint, current_app, render_template, request

from ..config import SUPPORTED_EXTENSIONS
from .serialize import queue_json, runtime, settings_json, state_json, track_json

views = Blueprint("views", __name__)


@views.app_template_filter("mmss")
def mmss(ms):
    seconds = max(0, int(ms or 0) // 1000)
    if seconds >= 3600:
        return f"{seconds // 3600}:{seconds % 3600 // 60:02d}:{seconds % 60:02d}"
    return f"{seconds // 60}:{seconds % 60:02d}"


def _library_context():
    lib = runtime().library
    return {"library_tracks": [track_json(t) for t in lib.tracks()], "library_version": lib.version}


@views.get("/")
def index():
    state = state_json()
    return render_template(
        "index.html",
        state=state,
        queue=queue_json(),
        max_upload_bytes=current_app.config.get("MAX_CONTENT_LENGTH") or 0,
        extensions=SUPPORTED_EXTENSIONS,
        **_library_context(),
    )


def _connect_url() -> str:
    """Return a LAN-reachable base URL for the mobile app QR code."""
    host = request.host
    hostname, sep, port = host.partition(":")
    if hostname.lower() in {"localhost", "127.0.0.1", "::1"}:
        try:
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
                sock.connect(("8.8.8.8", 80))
                lan_ip = sock.getsockname()[0]
            host = f"{lan_ip}{sep}{port}" if sep else lan_ip
        except OSError:
            pass
    return f"{request.scheme}://{host}"


def _qr_svg(url: str) -> str:
    return segno.make(url).svg_inline(scale=4, border=2, dark="#111317", light="#FFFFFF")


@views.get("/settings")
def settings():
    connect_url = _connect_url()
    return render_template(
        "settings.html",
        settings=settings_json(),
        devices=runtime().engine.output_devices(),
        connect_url=connect_url,
        connect_qr_svg=_qr_svg(connect_url),
    )


@views.get("/partials/queue")
def queue_partial():
    return render_template("partials/queue.html", queue=queue_json())


@views.get("/partials/library")
def library_partial():
    current = state_json()["current"]
    current_track_id = current["track"]["id"] if current and current["track"] else None
    return render_template("partials/library.html", current_track_id=current_track_id, **_library_context())
