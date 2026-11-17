#!/usr/bin/env python3
"""Self-updating hot-reload server for the disk dashboard.
Serves ./ and exposes GET /_mtime -> {"t": <epoch>, "static": <epoch>} so the page
reloads only when static files (html/css/js) change; data files (json) re-render live."""
import http.server, os, json

os.chdir(os.path.dirname(os.path.abspath(__file__)))
WATCH = ("index.html", "style.css", "app.js", "plan.html", "health.json", "status.json", "todo.json")
_SELF = os.path.abspath(__file__)

class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        if self.path.startswith("/_mtime"):
            static = ("index.html", "style.css", "app.js", "plan.html", "live.html")
            data = ("health.json", "status.json", "todo.json")
            m_static = max((os.path.getmtime(w) for w in static if os.path.exists(w)), default=0)
            m_data = max((os.path.getmtime(w) for w in data if os.path.exists(w)), default=0)
            body = json.dumps({"t": max(m_static, m_data), "static": int(m_static)}).encode()
            self.send_response(200); self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body))); self.end_headers()
            self.wfile.write(body); return
        # static file
        rel = self.path.split("?",1)[0]
        if rel in ("/",""): rel = "/index.html"
        if rel == "/live": rel = "/live.html"
        p = os.path.join(".", rel.lstrip("/"))
        if not os.path.isfile(p):
            self.send_response(404); self.end_headers(); return
        ctype = {
            ".html": "text/html; charset=utf-8",
            ".css": "text/css; charset=utf-8",
            ".js": "application/javascript; charset=utf-8",
            ".json": "application/json; charset=utf-8",
            ".svg": "image/svg+xml",
            ".png": "image/png",
            ".jpg": "image/jpeg",
            ".ico": "image/x-icon",
        }.get(os.path.splitext(p)[1].lower(), "application/octet-stream")
        body = open(p,"rb").read()
        self.send_response(200); self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        # never cache JSON (live data); cache static assets briefly
        if p.endswith(".json"):
            self.send_header("Cache-Control", "no-store, no-cache, must-revalidate")
        else:
            self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        self.wfile.write(body)

if __name__ == "__main__":
    http.server.ThreadingHTTPServer(("127.0.0.1", 8788), H).serve_forever()
