#!/usr/bin/env bash
# Ламає образ ate-controller, як у демо лекції 2. Відкат: fix.sh
set -euo pipefail
kubectl -n ate-system set image deployment/ate-controller \
  "$(kubectl -n ate-system get deploy ate-controller -o jsonpath='{.spec.template.spec.containers[0].name}')=ghcr.io/kagent-dev/substrate/atecontroller:v1.0.1a"
