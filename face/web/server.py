"""Local, read-only file server. All dashboard and report logic lives in JS."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit
import mimetypes
import os
import sys

WEB = Path(__file__).resolve().parent
DATA = Path(os.getenv("DATA", WEB.parent / "data"))
ROUTES = {"/" + name: WEB / name for name in
          ("index.html", "report.html", "style.css", "app.js", "moods.js")}
ROUTES["/"] = WEB / "index.html"
for name in ("history.csv", "source.csv", "alerts.log"):
    ROUTES["/" + name] = DATA / "collector" / name
ROUTES["/forecast.csv"] = DATA / "brain/forecast.csv"


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        route = urlsplit(self.path).path
        if route not in ROUTES:
            self.send_error(404)
            return
        path = ROUTES[route]
        is_data = route.endswith((".csv", ".log"))
        try:
            if path.is_symlink():
                self.send_error(403)
                return
            with path.open("rb") as stream:
                # Read only complete records. At one sample/second the last
                # MiB covers an hour of metrics with room to spare.
                if is_data and stream.seek(0, 2) > 1048576:
                    stream.seek(-1048576, 2)
                    stream.readline()
                else:
                    stream.seek(0)
                body = stream.read()
                if is_data:
                    body = body[:body.rfind(b"\n") + 1]
        except FileNotFoundError:
            if not is_data:
                self.send_error(404)
                return
            body = b""
        mime = "text/plain" if is_data else mimetypes.guess_type(str(path))[0]
        self.send_response(200)
        self.send_header("Content-Type", (mime or "text/plain") + "; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Security-Policy", "default-src 'self'; object-src 'none'; frame-ancestors 'none'")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    host = "0.0.0.0" if "--container" in sys.argv else "127.0.0.1"
    port = int(os.getenv("PET_PORT", "8080"))
    print(f"Fanar listening on {host}:{port}", flush=True)
    ThreadingHTTPServer((host, port), Handler).serve_forever()
