#!/usr/bin/env bash
# Питає ключі приховано, перевіряє їх і передає в Secrets кластера через SSH.
# Кожен ключ зберігається окремо; порожній Enter пропускає його.
# На диск цього комп'ютера й у командний рядок ключі не потрапляють.
set -euo pipefail

HOST="${HOST:?вкажи ВМ з abox, наприклад HOST=ubuntu@192.0.2.10}"
KEY="${KEY:-$HOME/.ssh/id_ed25519}"

ask() { # назва, змінна, префікс заголовка, url
  local value code
  while true; do
    printf '\n%s: встав ключ (Cmd+V) і натисни Enter. На екрані нічого не з'\''явиться.\nПорожній Enter = пропустити: ' "$1"
    read -rs value; echo
    value="$(printf '%s' "$value" | tr -d '[:space:]')"
    if [ -z "$value" ]; then echo "$1: пропущено"; return; fi
    code="$(printf '%s%s' "$3" "$value" | curl -s -m 20 -o /dev/null -w '%{http_code}' -H @- "$4" || true)"
    [ "$code" = 200 ] && break
    echo "$1: ключ не прийнято (HTTP $code, довжина ${#value}). Спробуй ще раз."
  done
  echo "$1: ключ працює, зберігаю..."
  printf '%s\n' "$value" | ssh -i "$KEY" -o BatchMode=yes "$HOST" "
    set -e
    read -r $2; export $2 ALWAYSON_IDENTITY=\"\$HOME/.alwayson-identity\"
    cd ~/abox && bash scripts/seed.sh < /dev/null 2>&1 | grep -E 'set from'"
  echo "$1: збережено"
}

ask GitHub GITHUB_PERSONAL_ACCESS_TOKEN 'Authorization: Bearer ' https://api.github.com/user
ask Gemini GEMINI_API_KEY 'x-goog-api-key: ' 'https://generativelanguage.googleapis.com/v1beta/models'

echo; echo "Перезапускаю агента..."
ssh -i "$KEY" -o BatchMode=yes "$HOST" '
  kubectl -n ego rollout restart deploy >/dev/null
  kubectl -n alwayson rollout restart deploy/alwayson >/dev/null
  kubectl -n alwayson rollout status deploy/alwayson --timeout=3m'
echo "ГОТОВО"
