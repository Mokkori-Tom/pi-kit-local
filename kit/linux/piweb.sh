#!/usr/bin/env bash
# pi-web（ブラウザの画面）の起動スクリプト（Linux）。作業フォルダで実行 → http://127.0.0.1:9999。止めるときは Ctrl+C。
# 認証が無いので、待ち受けは 127.0.0.1 だけ。会話の記録は pi.sh と同じ agent/sessions。
case "$0" in */*) KIT=${0%/*} ;; *) KIT=. ;; esac
KIT=$(cd "$KIT" && pwd)
export PI_CODING_AGENT_DIR="$KIT/agent"
if command -v xdg-open >/dev/null 2>&1; then (sleep 2; xdg-open http://127.0.0.1:9999 >/dev/null 2>&1) & fi
exec "$KIT/web/pi-web" -addr 127.0.0.1:9999 -workspace "$PWD" -session-dir "$KIT/agent/sessions" \
  -update-interval 0 -pi-bin "$KIT/bin/pi"
