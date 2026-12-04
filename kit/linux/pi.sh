#!/usr/bin/env bash
# Pi 一式の起動スクリプト（Linux）。設定はこのフォルダの agent/ にあり、各自のホームには書かない。
# 使い方: 作業フォルダで  ~/pi-kit-local/pi.sh   （1 回だけ依頼するなら  pi.sh -p "依頼"、続きは -c）
case "$0" in */*) KIT=${0%/*} ;; *) KIT=. ;; esac
KIT=$(cd "$KIT" && pwd)
export PI_CODING_AGENT_DIR="$KIT/agent"
exec "$KIT/bin/pi" "$@"
