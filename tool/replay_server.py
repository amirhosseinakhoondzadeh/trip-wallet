#!/usr/bin/env python3
"""Serve recorded Frankfurter API answers on a local port.

The app reads its API address from --dart-define=RATES_API_URL, so pointing
it at this server gives the same data on every run, with no network:

    python3 tool/replay_server.py                 # http://127.0.0.1:8787
    python3 tool/replay_server.py --fail          # every request gets 503
    python3 tool/replay_server.py --delay 2       # answer after two seconds

Recordings live in tool/recordings/: index.json maps a request to a file.
A request that was not recorded gets 404 with a JSON message. Standard
library only.
"""

import argparse
import json
import os
import socket
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qsl, urlsplit

HERE = os.path.dirname(os.path.abspath(__file__))


def request_key(path_and_query):
    """'GET /v2/rates?quotes=USD,GBP&base=EUR' with sorted parameters."""
    parts = urlsplit(path_and_query)
    params = sorted(parse_qsl(parts.query, keep_blank_values=True))
    query = "&".join(f"{k}={v}" for k, v in params)
    return f"GET {parts.path}" + (f"?{query}" if query else "")


def load_index(folder):
    with open(os.path.join(folder, "index.json"), encoding="utf-8") as fh:
        return json.load(fh)["requests"]


def make_handler(folder, index, fail, delay):
    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            if delay:
                time.sleep(delay)
            key = request_key(self.path)
            if fail:
                self._send(503, {"status": 503, "message": "replay server set to fail"})
                return
            entry = index.get(key)
            if entry is None:
                self._send(404, {"status": 404, "message": f"not recorded: {key}"})
                return
            with open(os.path.join(folder, entry["file"]), "rb") as fh:
                body = fh.read()
            self._send_bytes(entry.get("status", 200), body)

        def _send(self, status, payload):
            self._send_bytes(status, json.dumps(payload).encode("utf-8"))

        def _send_bytes(self, status, body):
            self.send_response(status)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, fmt, *args):
            stamp = time.strftime("%H:%M:%S")
            sys.stdout.write(f"{stamp} {self.address_string()} {fmt % args}\n")
            sys.stdout.flush()

    return Handler


def port_is_free(host, port):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as probe:
        probe.settimeout(0.5)
        return probe.connect_ex((host, port)) != 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8787)
    parser.add_argument("--recordings", default=os.path.join(HERE, "recordings"))
    parser.add_argument("--fail", action="store_true", help="answer 503 to everything")
    parser.add_argument("--delay", type=float, default=0.0, help="seconds before each answer")
    args = parser.parse_args(argv)

    if not port_is_free(args.host, args.port):
        print(f"Port {args.port} on {args.host} is already in use. Nothing started.",
              file=sys.stderr)
        return 2

    index = load_index(args.recordings)
    server = ThreadingHTTPServer(
        (args.host, args.port),
        make_handler(args.recordings, index, args.fail, args.delay),
    )
    mode = "failing" if args.fail else f"{len(index)} recorded requests"
    print(f"Replaying on http://{args.host}:{args.port} ({mode}). Ctrl+C stops it.",
          flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
