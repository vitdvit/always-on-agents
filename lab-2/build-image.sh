#!/usr/bin/env bash
# Збирає alwayson з патчами lab-2 і lab-5 та завантажує образ у kind. Запускати на ВМ.
set -euo pipefail
cd "$(dirname "$0")"
REV=8ee46f3 TAG=localhost/alwayson-lab:0.14.5-lab3
src="$(mktemp -d)"; trap 'rm -rf "$src"' EXIT
git clone -q -b feat/avatar https://github.com/triageagent-dev/alwayson "$src"
git -C "$src" checkout -q "$REV"
git -C "$src" apply "$PWD/alwayson-github-owner.patch" "$PWD/../lab-5/alwayson-schedule-task.patch"
docker build -q --build-context alwayson="$src" -t "$TAG" ~/abox/alwayson/image
kind load docker-image "$TAG" --name abox
