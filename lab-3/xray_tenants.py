#!/usr/bin/env python3
"""Lab-3: два простори (tenants) у xray, ізоляція, remember / recall / forget.

Запускати на машині з kubectl до abox. Адмінський токен xray друкує в лог один раз, під час
першого старту; скрипт бере його звідти (або з XRAY_ADMIN_TOKEN) і ніде не показує.
"""
import json
import os
import re
import subprocess
import time
import urllib.error
import urllib.request

BASE = "http://127.0.0.1:18099"


def kubectl(*args):
    return subprocess.run(["kubectl", *args], capture_output=True, text=True, check=True).stdout


class MCP:
    def __init__(self, path, token):
        self.url, self.token, self.session = BASE + path, token, None
        self.rpc("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "lab3", "version": "1"}})
        self.rpc("notifications/initialized", {}, notify=True)

    def rpc(self, method, params, notify=False):
        headers = {"Authorization": "Bearer " + self.token, "Content-Type": "application/json",
                   "Accept": "application/json, text/event-stream"}
        if self.session:
            headers["Mcp-Session-Id"] = self.session
        body = {"jsonrpc": "2.0", "method": method, "params": params}
        if not notify:
            body["id"] = 1
        with urllib.request.urlopen(urllib.request.Request(self.url, json.dumps(body).encode(), headers), timeout=30) as r:
            text, self.session = r.read().decode(), r.headers.get("Mcp-Session-Id") or self.session
        data = [line[5:] for line in text.split("\n") if line.startswith("data:")]
        return json.loads(data[-1] if data else text or "{}")

    def call(self, tool, **args):
        reply = self.rpc("tools/call", {"name": tool, "arguments": args})
        result = reply.get("result") or reply.get("error") or {}
        text = " ".join(c.get("text", "") for c in result.get("content", [])) or json.dumps(result)
        return text, bool(result.get("isError")) or "error" in reply


def show(title, text):
    print(f"{title}: {re.sub('xat_[A-Za-z0-9_-]+', 'xat_***', ' '.join(text.split()))[:420]}")


def main():
    admin = os.environ.get("XRAY_ADMIN_TOKEN")
    if not admin:
        found = re.search(r"xat_[A-Za-z0-9_-]+", kubectl("-n", "xray", "logs", "deploy/xray", "-c", "xray"))
        if not found:
            raise SystemExit("адмінського токена в лозі вже немає, задай XRAY_ADMIN_TOKEN")
        admin = found.group(0)
    forward = subprocess.Popen(["kubectl", "-n", "xray", "port-forward", "svc/xray", "18099:80"],
                               stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        time.sleep(4)
        root = MCP("/mcp/admin", admin)
        print("admin tools:", sorted(t["name"] for t in root.rpc("tools/list", {})["result"]["tools"]))
        agents = {}
        for name in ("lab-a", "lab-b"):
            text, failed = root.call("tenant_create", tenant=name)
            show(f"tenant_create {name}", text)
            text, failed = root.call("agent_create", agent=name, tenants=[name])
            if failed:
                text, failed = root.call("agent_rotate", agent=name)
            show(f"agent_create {name}", text)
            token = re.search(r"xat_[A-Za-z0-9_-]+", text).group(0)
            text, failed = root.call("agent_grant", agent=name, tenant=name)
            show(f"agent_grant {name}", text)
            agents[name] = token
        a, b = (MCP(f"/mcp/t/{n}", agents[n]) for n in agents)
        tools = {t["name"]: t for t in a.rpc("tools/list", {})["result"]["tools"]}
        print("\nagent tools:", sorted(tools))
        for t in ("remember", "recall", "forget"):
            print(t, json.dumps(tools[t]["inputSchema"].get("properties", {}), ensure_ascii=False)[:900])

        print("\n== remember у lab-a")
        fact = "Pattern: an image tag with a trailing letter such as v1.0.1a does not exist in the registry; check the releases of the source repository."
        text, failed = a.call("remember", text=fact, title="Image tag typo", type="pattern", about="atecontroller")
        show("ПОМИЛКА" if failed else "remember", text)
        note = re.search(r'mem\.[^\s",]+::[^\s",}]+', text)
        time.sleep(3)
        print("\n== recall")
        for who, client in (("lab-a", a), ("lab-b", b)):
            show(f"{who} recall", client.call("recall", query="why does the image not pull")[0])
        print("\n== чужий простір: токен lab-b на /mcp/t/lab-a")
        try:
            MCP("/mcp/t/lab-a", agents["lab-b"])
            print("ДОСТУП Є: ізоляція не працює")
        except urllib.error.HTTPError as e:
            print(f"відмовлено, HTTP {e.code}")
        if note:
            print("\n== forget")
            show("forget", a.call("forget", qn=note.group(0))[0])
            time.sleep(2)
            show("recall після forget", a.call("recall", query="why does the image not pull")[0])
    finally:
        forward.kill()


if __name__ == "__main__":
    main()
