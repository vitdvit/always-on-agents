# Виконується в пісочниці. Друкує лише коди відповідей і перші рядки.
CA=/run/ate/egress-trust-bundle/trust-bundle.pem
GW=https://agentgateway-external.agentgateway-system.svc.cluster.local
t() { name=$1; shift; code=$(curl -s -m 15 --cacert "$CA" -o /tmp/out -w '%{http_code}' "$@" 2>/tmp/err); echo "$name -> HTTP $code $(head -c 110 /tmp/out 2>/dev/null | tr '\n' ' ')"; }
: > /tmp/out
t "xray MCP initialize" "$GW/mcp/t/alwayson" -H 'Authorization: Bearer replaced-by-egress' -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"probe","version":"1"}}}'
t "GitHub /user" https://api.github.com/user -H 'Authorization: Bearer replaced-by-egress' -o /dev/null
t "Gemini models" 'https://generativelanguage.googleapis.com/v1beta/models?pageSize=1' -H 'x-goog-api-key: replaced-by-egress' -o /dev/null
: > /tmp/out
t "Kubernetes API без токена" -k https://kubernetes.default.svc.cluster.local/version
: > /tmp/out
t "example.com (не дозволено)" https://example.com
echo "ключі в оточенні: $(env | grep -cE 'AIza|AQ\.|ghp_|github_pat_|xat_')"
