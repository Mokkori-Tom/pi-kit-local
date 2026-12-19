#!/usr/bin/env bash
# pi-web（ブラウザの画面）の起動スクリプト（MSYS2 の bash でも、同梱の mingit/usr/bin/bash.exe でも動く）。
# 作業フォルダで実行 → http://127.0.0.1:9999。止めるときは Ctrl+C。会話の記録は pi.sh と同じ %USERPROFILE%\.pi\agent\sessions。
# 認証が無いので、待ち受けは 127.0.0.1 だけ。
# pi-web に足すフラグは、このスクリプトの引数か環境変数 PIWEB_ARGS（空白区切り）で渡す。例: piweb.cmd -stt-url http://127.0.0.1:8125
case "$0" in */*) KIT=${0%/*} ;; *) KIT=. ;; esac   # dirname を使わない（cmd から同梱の bash で呼ばれたとき PATH に無いことがある）
KIT=$(cd "$KIT" && pwd)
W=$(cd "$KIT" && pwd -W)                     # C:/tools/pi-kit-local の形（pi-web.exe と node.exe は Windows のプログラム）
. "$KIT/agent-dir.sh"
CLI="$W/app/node_modules/@earendil-works/pi-coding-agent/dist/bundle/cli.js"
# 少し待ってからブラウザを開く（ping も cmd も Windows のコマンドなので、MSYS2 でも MinGit でも動く）
{ ping -n 3 127.0.0.1 >/dev/null; cmd //c start "" http://127.0.0.1:9999; } &
# Pi が使う bash は同梱の MinGit。PATH の先頭に置くのは pi-web.exe（とその子の node.exe）に渡す分だけ。
PATH="$KIT/mingit/usr/bin:$KIT/mingit/cmd:$PATH" exec "$KIT/web/pi-web.exe" -addr 127.0.0.1:9999 \
  -workspace "$(pwd -W)" -session-dir "$AGENT_W/sessions" -update-interval 0 -pi-bin "$W/node/node.exe" -pi-arg "$CLI" \
  $PIWEB_ARGS "$@"                           # PIWEB_ARGS はわざと引用符なし（空白で分ける）。後に書いたフラグが勝つ
