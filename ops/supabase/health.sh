#!/usr/bin/env bash
set -euo pipefail
cd /opt/msmc-supabase/stack
fail() {
  logger -p user.err -t msmc-health -- "$1"
  echo "$1" >&2
  exit 1
}
trap 'fail "Supabase health check failed at line $LINENO"' ERR
docker compose ps --format json | jq -es 'length==11 and all(.[]; .Health=="healthy" and .State=="running")' >/dev/null
docker compose config --format json | jq -e '[.services[].ports[]? | .host_ip] == ["127.0.0.1","127.0.0.1","127.0.0.1"]' >/dev/null
key=$(sed -n 's/^SUPABASE_PUBLISHABLE_KEY=//p' .env)
curl --max-time 10 -fsS -H "apikey: $key" http://127.0.0.1:18000/auth/v1/health >/dev/null
docker compose exec -T db pg_isready -U postgres -d postgres >/dev/null
[[ $(df -Pm . | awk 'NR==2 {print $4}') -ge 10240 ]] || fail "Less than 10 GiB free"
[[ $(awk '/MemAvailable/ {print $2}' /proc/meminfo) -ge 524288 ]] || fail "Less than 512 MiB available"
[[ -n $(find ../last-success -mmin -1560 -print) ]] || fail "Backup older than 26 hours"
if [[ -f ../live ]]; then
  url=$(sed -n 's/^SUPABASE_PUBLIC_URL=//p' .env)
  [[ $url == https://makindyesmc.go.ug || $url == https://api.makindyesmc.go.ug ]] || fail "Unexpected Supabase URL"
  curl --max-time 10 -fsS -H "apikey: $key" "$url/rest/v1/cms_entries?collection=eq.leadership&select=slug" | jq -e 'length>=4' >/dev/null
fi
date -u +%FT%TZ > ../last-healthy
