#!/usr/bin/env bash
# Перевіряє egress always-on агента зсередини пісочниці. Запускати на ВМ.
set -uo pipefail
export PATH="$HOME/.ax/bin:$PATH"
cd "$(dirname "$0")"
AX=(ax --context kind-abox)
"${AX[@]}" delete task egress-probe >/dev/null 2>&1; sleep 8
"${AX[@]}" apply -f probe-task.yaml
timeout 240 "${AX[@]}" resume task egress-probe
sleep 5
"${AX[@]}" ssh egress-probe -- sh -s < probe-inside.sh
"${AX[@]}" delete task egress-probe
