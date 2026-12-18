import json
import os
import subprocess
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse, parse_qs

IMAGE = "fight-sim:1.0"
PORT = 8000
HOST = os.environ.get("HOST", "localhost")

stats = {"ok_count": 0, "error_count": 0, "seconds_total": 0.0}


class Handler(BaseHTTPRequestHandler):

    def do_GET(self):
        url = urlparse(self.path)

        if url.path == "/":
            self.show_page()
        elif url.path == "/calculate":
            self.calculate(parse_qs(url.query))
        elif url.path == "/metrics":
            self.show_metrics()
        elif url.path == "/health":
            self.show_health()
        else:
            self.send_error(404)

    def show_page(self):
        with open("index.html", "rb") as f:
            page = f.read()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.end_headers()
        self.wfile.write(page)

    def calculate(self, query):
        power = query.get("power", [""])[0]
        chin = query.get("chin", [""])[0]
        round_num = query.get("round", [""])[0]

        start = time.time()
        run = subprocess.run(
            ["docker", "run", "--rm", IMAGE, power, chin, round_num],
            capture_output=True, text=True, timeout=20
        )
        stats["seconds_total"] += time.time() - start

        if run.returncode == 0:
            stats["ok_count"] += 1
            answer = {"ok": True, "output": run.stdout.strip()}
        else:
            stats["error_count"] += 1
            answer = {"ok": False, "output": run.stderr.strip() or "Calculation failed."}

        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps(answer).encode())

    def show_metrics(self):
        total = stats["ok_count"] + stats["error_count"]
        text = (
            "# HELP fight_sim_calculations_total Calculations done, by result.\n"
            "# TYPE fight_sim_calculations_total counter\n"
            'fight_sim_calculations_total{result="ok"} %d\n'
            'fight_sim_calculations_total{result="error"} %d\n'
            "# HELP fight_sim_calculation_seconds Time spent on calculations.\n"
            "# TYPE fight_sim_calculation_seconds summary\n"
            "fight_sim_calculation_seconds_sum %f\n"
            "fight_sim_calculation_seconds_count %d\n"
        ) % (stats["ok_count"], stats["error_count"], stats["seconds_total"], total)

        self.send_response(200)
        self.send_header("Content-Type", "text/plain; version=0.0.4")
        self.end_headers()
        self.wfile.write(text.encode())

    def show_health(self):
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(json.dumps({"status": "ok"}).encode())


if __name__ == "__main__":
    print("Open http://localhost:%d in your browser (Ctrl+C to stop)" % PORT)
    HTTPServer((HOST, PORT), Handler).serve_forever()