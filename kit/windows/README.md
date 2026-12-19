# Pi 一式（Windows。Windows 10 1607 でも動く。起動は sh）

## 最初に一度だけ
1. この pi-kit-local フォルダを手元のディスク（例 C:\tools\pi-kit-local）に置く。
2. defaults/models.json の 2 か所を直す（初めて起動したときに %USERPROFILE%\.pi\agent\ へ写される。起動した後に直すなら そちらの models.json）。
   - "baseUrl": "http://SERVER:PORT/v1" → 同じ PC の llama-server なら "http://127.0.0.1:8080/v1"
   - "contextWindow": 32768 → llama-server の -c を -np で割った値（-np 1 なら -c と同じ）
   モデルの "id": "coder" を変えたら、settings.json の "defaultModel" も同じ名前にする（"local/名前" とつなげて書くと効かない。"defaultProvider" と分けて書く）。
   画像を読ませるなら llama-server に --mmproj を付ける（"input": ["text", "image"] は入れてある。
   --mmproj なしで画像を送るとエラーになるので、画像を使わないなら "input" を消す）。

## 使い方

入口は cmd（ダブルクリックでも動く）。中身の処理は sh で、同梱の bash が走らせる。
- ブラウザで使う:  piweb.cmd をダブルクリック、またはコマンドプロンプトで作業フォルダから  C:\tools\pi-kit-local\piweb.cmd
  → http://127.0.0.1:9999 が開く。ダブルクリックしたときの作業フォルダは一式のフォルダなので、画面で作業フォルダを選び直す。止めるときは窓で Ctrl+C。
- 端末で使う:      コマンドプロンプトで作業フォルダから  C:\tools\pi-kit-local\pi.cmd   （cmd の窓なら winpty は要らない）
- 1 回だけ依頼:    pi.cmd -p "依頼"   （続きは  pi.cmd -c -p "続きの依頼"）
- pi-web にフラグを足す: piweb.cmd の引数か環境変数 PIWEB_ARGS（空白区切り）。例  piweb.cmd -stt-url http://127.0.0.1:8125（音声入力）

MSYS2 に慣れていれば、MSYS2 のシェルから sh を直接走らせてもよい（端末で対話的に使うなら winpty が要る）。
- /c/tools/pi-kit-local/piweb.sh 、 /c/tools/pi-kit-local/pi.sh（mintty では winpty が自動で挟まる）
- 会話の記録は %USERPROFILE%\.pi\agent\sessions。ブラウザと端末で同じ会話を行き来できる。

## 中身
- node/   Node.js 22 系（node.exe だけ。同梱した物の版は web/SOURCE.txt）。Bun 製の pi.exe は Windows 10 1809 以降の ConPTY が要り、1607 では起動しないので使わない。
- app/    Pi（npm の @earendil-works/pi-coding-agent、MIT）。
- web/    pi-web のフォーク（Mokkori-Tom/pi-web）の Windows 版（MIT、LICENSE と NOTICE を同梱）。画面から端末を開く機能は Windows では使えない。
- defaults/  設定の初期値（models.json、settings.json、サブエージェント拡張 extensions/subagent と作業役 agents/worker.md、圧縮で消えた原文を引き直す extensions/recall.ts）。使う設定は Pi の既定の %USERPROFILE%\.pi\agent にあり（どのフォルダでも読む AGENTS.md もここ）、無いものだけここから写す。
- mingit/  MinGit（Git for Windows の最小版）。Pi が使う bash（usr/bin/bash.exe は sh.exe の写し）。MSYS2 が無い PC で起動スクリプトを走らせる bash にもなる。
  起動スクリプトは MinGit を PATH の先頭に置くのを node.exe に渡す分だけにしている（MSYS2 から使っても、2 つの msys ランタイムが混ざらないように）。

## 注意
- pi-web は認証が無い。待ち受けは 127.0.0.1 だけで、ほかの PC から使えるようにはしないこと（足すフラグで -addr を変えない）。
