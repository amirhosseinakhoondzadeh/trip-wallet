#!/usr/bin/env python3
"""Record live Frankfurter API answers for the replay server.

Reads one request on each line of tool/recordings/requests.txt, fetches each
from the live API and writes the bodies plus index.json next to it:

    python3 tool/record_responses.py

Standard library only. Makes one GET for each line and nothing else.
"""

import argparse
import datetime
import json
import os
import re
import sys
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from replay_server import request_key  # noqa: E402


def file_name(key):
    name = re.sub(r"[^A-Za-z0-9]+", "-", key.removeprefix("GET /")).strip("-")
    return f"{name}.json"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--api", default="https://api.frankfurter.dev")
    parser.add_argument("--recordings", default=os.path.join(HERE, "recordings"))
    args = parser.parse_args(argv)

    with open(os.path.join(args.recordings, "requests.txt"), encoding="utf-8") as fh:
        paths = [line.strip() for line in fh if line.strip() and not line.startswith("#")]

    index = {}
    for path in paths:
        key = request_key(path)
        request = urllib.request.Request(
            args.api + path,
            headers={"Accept": "application/json", "User-Agent": "trip-wallet-recorder"},
        )
        try:
            with urllib.request.urlopen(request, timeout=20) as response:
                status, body = response.status, response.read()
        except urllib.error.HTTPError as error:
            status, body = error.code, error.read()
        name = file_name(key)
        with open(os.path.join(args.recordings, name), "wb") as out:
            out.write(body)
        index[key] = {"status": status, "file": name}
        print(f"{status} {key} -> {name}")

    recorded_at = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    with open(os.path.join(args.recordings, "index.json"), "w", encoding="utf-8") as out:
        json.dump({"source": args.api, "recorded_at": recorded_at, "requests": index},
                  out, indent=2, sort_keys=True)
        out.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
