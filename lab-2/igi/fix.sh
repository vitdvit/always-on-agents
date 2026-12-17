#!/usr/bin/env bash
# Виправлення, яке запропонував агент.
set -euo pipefail
kubectl set image deployment/ate-controller -n ate-system \
  "$(kubectl -n ate-system get deploy ate-controller -o jsonpath='{.spec.template.spec.containers[0].name}')=ghcr.io/kagent-dev/substrate/atecontroller:v1.0.1"
kubectl -n ate-system rollout status deployment/ate-controller --timeout=120s
