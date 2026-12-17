#!/usr/bin/env bash
# Переводить споти на Gemini: egress і заглушка ключа в шаблоні задачі.
# Helm upgrade чарту alwayson повертає обидва об'єкти, тоді запустити ще раз.
set -euo pipefail
export PATH="$HOME/.ax/bin:$PATH"
cd "$(dirname "$0")"
AX=(ax --context kind-abox)
"${AX[@]}" apply -f k8s/agent-gateway.yaml || {
  "${AX[@]}" delete gateway alwayson-agent; sleep 10; "${AX[@]}" apply -f k8s/agent-gateway.yaml; }
kubectl -n alwayson get cm alwayson-agent-task -o json | python3 -c '
import json, sys
cm = json.load(sys.stdin)
t = cm["data"]["task.yaml"]
if "name: GEMINI_API_KEY" not in t:
    t = t.replace("  env:\n", "  env:\n  - {name: GEMINI_API_KEY, value: replaced-by-egress}\n", 1)
print(json.dumps({"data": {"task.yaml": t}}))' > /tmp/task-patch.json
kubectl -n alwayson patch cm alwayson-agent-task --type merge --patch-file /tmp/task-patch.json
kubectl -n alwayson rollout restart deploy/alwayson
kubectl -n alwayson rollout status deploy/alwayson --timeout=3m
