#!/usr/bin/env bash
set -euo pipefail

tmp_dir=$(mktemp -d)
port="${SMOKE_PORT:-34871}"
base_url="http://127.0.0.1:$port"
node node_modules/next/dist/bin/next start --hostname 127.0.0.1 --port "$port" >"$tmp_dir/server.log" 2>&1 &
server_pid=$!
cleanup() {
  result=$?
  kill "$server_pid" 2>/dev/null || true
  wait "$server_pid" 2>/dev/null || true
  if [ "$result" -ne 0 ]; then
    cat "$tmp_dir/server.log" >&2
  fi
  rm -rf "$tmp_dir"
}
trap cleanup EXIT

for _ in {1..30}; do
  kill -0 "$server_pid"
  if curl -fsS --max-time 2 "$base_url/" -o "$tmp_dir/home.html" 2>/dev/null; then
    break
  fi
  sleep 1
done

grep -Fq 'robots.txt' "$tmp_dir/home.html"
status=$(curl -sS --max-time 5 -o /dev/null -w '%{http_code}' "$base_url/__ci_missing_route__")
test "$status" = 404
echo 'Production smoke: home page rendered; unknown route returned 404.'
