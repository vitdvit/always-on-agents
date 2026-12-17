#!/usr/bin/env python3
"""Питає alwayson через /api/chat і друкує виклики інструментів та відповідь.

Запуск на ВМ: kubectl -n alwayson port-forward deploy/alwayson 18090:8090 &
              python3 ask.py "питання"
"""
import json
import sys
import urllib.request

body = {"messages": [{"role": "user", "text": sys.argv[1]}]}
req = urllib.request.Request(
    "http://127.0.0.1:18090/api/chat",
    json.dumps(body).encode(),
    {"Content-Type": "application/json", "Origin": "http://127.0.0.1:18090"},
)
with urllib.request.urlopen(req, timeout=300) as resp:
    for raw in resp:
        line = raw.decode().strip()
        if not line.startswith("data:"):
            continue
        ev = json.loads(line[5:])
        kind = ev.get("type")
        if kind == "tool":
            print("TOOL ", ev.get("tool"), json.dumps(ev.get("args"), ensure_ascii=False)[:300])
        elif kind in ("text", "error"):
            print(f"\n{kind.upper()}: {ev.get('text')}")
