#!/usr/bin/env bash
# Pi 一式の起動スクリプト（MSYS2 の bash でも、同梱の mingit/usr/bin/bash.exe でも動く）。
# Windows 10 1607 でも動くように、Bun 製の pi.exe ではなく Node.js 22 で Pi を動かす。
# 設定は Pi の既定の %USERPROFILE%\.pi\agent（無いものだけ一式の defaults/ から写す）。Pi の bash は同梱の MinGit（PC ごとの違いを無くすため）。
# 使い方: 作業フォルダで  /c/tools/pi-kit-local/pi.sh   （1 回だけ依頼するなら  pi.sh -p "依頼"、続きは -c）
case "$0" in */*) KIT=${0%/*} ;; *) KIT=. ;; esac   # dirname を使わない（cmd から同梱の bash で呼ばれたとき PATH に無いことがある）
KIT=$(cd "$KIT" && pwd)
W=$(cd "$KIT" && pwd -W)                     # C:/tools/pi-kit-local の形（node.exe は Windows のプログラムなので）
. "$KIT/agent-dir.sh"
CLI="$W/app/node_modules/@earendil-works/pi-coding-agent/dist/bundle/cli.js"
# MinGit を PATH の先頭に置くのは node.exe に渡す分だけ。この bash から MinGit のコマンドを直接動かすと、
# MSYS2 から使ったときに 2 つの msys ランタイムが混ざる。
NODE_PATH_ENV="$KIT/mingit/usr/bin:$KIT/mingit/cmd:$PATH"
# mintty（MSYS2 の端末）は Windows のコンソールではないので、node.exe の画面（TUI）を出すには winpty が要る
# （1607 には ConPTY も無い）。端末から対話的に使うときだけ、winpty があれば挟む。-p やパイプのときは挟まない。
if [ -t 0 ] && [ -t 1 ] && command -v winpty >/dev/null 2>&1; then
  PATH="$NODE_PATH_ENV" exec "$(command -v winpty)" "$KIT/node/node.exe" "$CLI" "$@"
fi
PATH="$NODE_PATH_ENV" exec "$KIT/node/node.exe" "$CLI" "$@"
