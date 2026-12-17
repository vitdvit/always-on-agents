#!/usr/bin/env bash
# Sample sandbox: запуск, запис файлу, suspend/resume, перевірка, що стан зберігся.
# Запускати на ВМ always-on-k8s поруч із simple-task.yaml.
set -uo pipefail
export PATH="$HOME/.ax/bin:$PATH"
cd "$(dirname "$0")"
AX=(ax --context kind-abox)
run() { echo "\$ ax $*"; timeout 240 "${AX[@]}" "$@" < /dev/null 2>&1 | head -40; echo; }

"${AX[@]}" delete task simple-task >/dev/null 2>&1; sleep 8
run apply -f simple-task.yaml
run resume task simple-task
sleep 5
run get tasks
run ssh simple-task -- sh -c 'date -u > /workspace/marker; cat /workspace/marker; uname -a; cat /proc/uptime'
run suspend task simple-task
sleep 8
run get tasks
run resume task simple-task
sleep 5
run ssh simple-task -- sh -c 'echo "після відновлення:"; cat /workspace/marker'
run describe task simple-task
