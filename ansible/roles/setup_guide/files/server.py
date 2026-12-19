#!/usr/bin/env python3
"""Homelab setup guide: serves the page and keeps its progress in one JSON file.

GET /api/state returns the saved progress ({} before the first save); PUT /api/state
replaces it. The page falls back to browser storage when this API isn't there.
"""
import http.server
import json
import os
import sys
import tempfile

ROOT = os.environ.get("GUIDE_ROOT", "/opt/setup-guide/www")
STATE = os.path.join(os.environ.get("STATE_DIRECTORY", "/var/lib/setup-guide"), "state.json")
MAX_BYTES = 256 * 1024


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def _send(self, code, body):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path.split("?")[0] != "/api/state":
            return super().do_GET()
        try:
            with open(STATE, "rb") as f:
                body = f.read()
        except FileNotFoundError:
            body = b"{}"
        self._send(200, body)

    def do_PUT(self):
        if self.path != "/api/state":
            return self._send(404, b'{"error":"not found"}')
        n = int(self.headers.get("Content-Length") or 0)
        if not 0 < n <= MAX_BYTES:
            return self._send(413, b'{"error":"empty or too large"}')
        try:
            data = json.loads(self.rfile.read(n))
            ok = isinstance(data, dict) and set(data) <= {"v", "done"} and all(
                isinstance(data.get(k, {}), dict) for k in ("v", "done"))
        except ValueError:
            ok = False
        if not ok:
            return self._send(400, b'{"error":"expected {v: {...}, done: {...}}"}')
        fd, tmp = tempfile.mkstemp(dir=os.path.dirname(STATE))
        with os.fdopen(fd, "w") as f:
            json.dump(data, f)
        os.replace(tmp, STATE)
        self._send(200, b'{"ok":true}')

    def log_message(self, fmt, *args):
        if not self.path.startswith("/api/"):
            super().log_message(fmt, *args)


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8095
    http.server.ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
