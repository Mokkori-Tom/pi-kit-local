#!/usr/bin/env bash
# pi-kit-local: ローカル LLM 用の Pi 一式（Pi + Web UI の pi-web + 設定）を作る。
#
#   ./build-kit.sh windows [出力フォルダ]   → pi-kit-local-windows.zip（Windows 10 1607 でも動く）
#   ./build-kit.sh linux   [出力フォルダ]   → pi-kit-local-linux.tar.gz
#
# Windows 版: Pi の単体版 pi.exe は Bun 製で、Bun は Windows 10 1809 以降の ConPTY を要求するので 1607 では起動しない。
#   そこで Node.js 22 の持ち運び版で Pi を動かす。Pi の bash には MinGit（Git for Windows の最小版）を同梱する。
#   pi-web は Linux と macOS 版しか配られていないので、Windows 対応の変更（pi-web-windows.patch）を当てて作る。
# Linux 版: Pi の公式の単体版（Bun 製）がそのまま動く。pi-web も同じ変更を当てて作る（-pi-arg が使えるだけで中身は同じ）。
#
# 作る側に要るもの: bash, curl, unzip, zip, tar, sha256sum, npm, go, git（Linux か WSL で動かす想定）
set -euo pipefail

TARGET=${1:-}
case "$TARGET" in windows|linux) ;; *) echo "usage: $0 windows|linux [out-dir]" >&2; exit 2 ;; esac

NODE_V=v22.23.5                 # Windows 版で Pi を動かす Node.js（Pi は 22.19 以上が要る）
PI_V=1.7.0                      # @earendil-works/pi-coding-agent
PI_SUMS_URL=https://github.com/earendil-works/pi/releases/download/v$PI_V/SHA256SUMS
MINGIT_TAG=v2.56.1.windows.2    # Windows 版の bash（MinGit）
MINGIT_ZIP=MinGit-2.56.1.2-64-bit.zip
MINGIT_SHA=e9a9cad9be796c049d2bf709aadb728d85615011675b8e0c67548bda66f30d28
PIWEB_REPO=https://github.com/khangkontum/pi-web.git
PIWEB_BASE=v0.4.2               # この上に pi-web-windows.patch を当てる

HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$(realpath -m "${2:-$HERE/build}")
W=$OUT/work-$TARGET; K=$OUT/pi-kit-local
rm -rf "$W" "$K"; mkdir -p "$W" "$K/web" "$K/defaults"

build_piweb() {   # $1 = GOOS, $2 = 出力ファイル名
  echo "== pi-web $PIWEB_BASE + pi-web-windows.patch（画面を埋め込んで $1 向けにビルド）"
  git clone -q "$PIWEB_REPO" "$W/pi-web"
  (cd "$W/pi-web" && git checkout -q "$PIWEB_BASE" && git apply "$HERE/pi-web-windows.patch")
  (cd "$W/pi-web/web" && npm ci --no-audit --no-fund >/dev/null && npx vite build >/dev/null 2>&1)
  (cd "$W/pi-web" && go test ./... >/dev/null && GOOS=$1 GOARCH=amd64 go build -trimpath -o "$K/web/$2" ./cmd/pi-web)
  cp "$W/pi-web/LICENSE" "$W/pi-web/NOTICE" "$K/web/"
  echo "khangkontum/pi-web $PIWEB_BASE + pi-web-windows.patch (https://github.com/Mokkori-Tom/pi-web/tree/windows)" > "$K/web/SOURCE.txt"
}

if [ "$TARGET" = windows ]; then
  mkdir -p "$K/node" "$K/app" "$K/mingit"
  echo "== Node.js $NODE_V（win-x64、node.exe だけ使う）"
  curl -fsSL -o "$W/node.zip" "https://nodejs.org/dist/$NODE_V/node-$NODE_V-win-x64.zip"
  curl -fsSL -o "$W/SHASUMS256.txt" "https://nodejs.org/dist/$NODE_V/SHASUMS256.txt"
  (cd "$W" && grep " node-$NODE_V-win-x64.zip\$" SHASUMS256.txt | sed "s/node-$NODE_V-win-x64.zip/node.zip/" | sha256sum -c - >/dev/null)
  unzip -q -j "$W/node.zip" "node-$NODE_V-win-x64/node.exe" "node-$NODE_V-win-x64/LICENSE" -d "$K/node"

  echo "== Pi $PI_V（npm で Windows 向けに入れる。依存部品の版は kit/app-lock で固定、インストール時のスクリプトは走らせない）"
  cp "$HERE/kit/app-lock/package.json" "$HERE/kit/app-lock/package-lock.json" "$K/app/"
  grep -q "\"version\": \"$PI_V\"" "$K/app/package-lock.json"
  (cd "$K/app" && npm ci --no-audit --no-fund --ignore-scripts --omit=dev --os=win32 --cpu=x64 >/dev/null)
  T=$K/app/node_modules/@earendil-works/pi-tui/native
  rm -rf "$T/darwin" "$T/linux" "$T/win32/prebuilds/win32-arm64"   # Windows x64 以外のネイティブ部品は要らない

  echo "== MinGit $MINGIT_TAG（sh.exe の中身は bash なので、Pi が探す bash.exe という名前の写しを置く）"
  curl -fsSL -o "$W/$MINGIT_ZIP" "https://github.com/git-for-windows/git/releases/download/$MINGIT_TAG/$MINGIT_ZIP"
  echo "$MINGIT_SHA  $W/$MINGIT_ZIP" | sha256sum -c - >/dev/null
  unzip -q "$W/$MINGIT_ZIP" -d "$K/mingit"
  cp "$K/mingit/usr/bin/sh.exe" "$K/mingit/usr/bin/bash.exe"

  build_piweb windows pi-web.exe
  echo "== 起動スクリプト・設定・README"
  cp "$HERE"/kit/windows/{pi.cmd,piweb.cmd,pi.sh,piweb.sh,agent-dir.sh,README.md} "$K/"
  cp "$HERE"/kit/defaults/*.json "$K/defaults/"
  (cd "$OUT" && rm -f pi-kit-local-windows.zip && zip -qr pi-kit-local-windows.zip pi-kit-local \
     && sha256sum pi-kit-local-windows.zip | tee pi-kit-local-windows.zip.sha256)
else
  echo "== Pi $PI_V（公式の Linux x64 版。公式のチェックサムで確かめる）"
  curl -fsSL -o "$W/pi-linux-x64.tar.gz" "https://github.com/earendil-works/pi/releases/download/v$PI_V/pi-linux-x64.tar.gz"
  curl -fsSL -o "$W/SHA256SUMS" "$PI_SUMS_URL"
  (cd "$W" && grep ' pi-linux-x64.tar.gz$' SHA256SUMS | sha256sum -c - >/dev/null)
  tar -xzf "$W/pi-linux-x64.tar.gz" -C "$W" && mv "$W/pi" "$K/bin"

  build_piweb linux pi-web
  echo "== 起動スクリプト・設定・README"
  cp "$HERE"/kit/linux/{pi.sh,piweb.sh,agent-dir.sh,README.md} "$K/"
  cp "$HERE"/kit/defaults/*.json "$K/defaults/"
  (cd "$OUT" && rm -f pi-kit-local-linux.tar.gz && tar -czf pi-kit-local-linux.tar.gz pi-kit-local \
     && sha256sum pi-kit-local-linux.tar.gz | tee pi-kit-local-linux.tar.gz.sha256)
fi
rm -rf "$W"
