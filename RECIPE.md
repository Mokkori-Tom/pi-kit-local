# 一式の作り方（エージェント向けのレシピ）

このレシピを読んだエージェントが一式を作ります。版や手順の細部は書きません。**その時点の最新**を取ってきて、下の「制約」を守り、「合格条件」を満たしてください。
作る場所は Linux か WSL。成果物は `build/` に置きます（git には入れない）。

## 材料（取得元と選び方）

| 材料 | 取得元 | 選び方 |
|---|---|---|
| Pi | npm `@earendil-works/pi-coding-agent`、GitHub [earendil-works/pi](https://github.com/earendil-works/pi) のリリース | 最新の安定版。Linux 版はリリースの `pi-linux-x64.tar.gz` |
| Node.js（Windows 版だけ） | https://nodejs.org/dist/ | 22 系の最新、`win-x64.zip` |
| MinGit（Windows 版だけ） | GitHub [git-for-windows/git](https://github.com/git-for-windows/git) のリリース | 最新の `MinGit-*-64-bit.zip`（busybox 版ではないもの） |
| pi-web | GitHub [Mokkori-Tom/pi-web](https://github.com/Mokkori-Tom/pi-web) | 最新のリリースタグ（`v*-mk.N`）。main の先頭は使わない |
| 起動スクリプト・設定 | このリポジトリの `kit/` | そのまま |

## 制約（守ること。理由つき）

- **Windows では Bun 製の `pi.exe` を使わない。** Bun は Windows 10 1809 以降の ConPTY を要求し、1607 では起動しない。Node.js で Pi の `cli.js` を動かす。
- **Node.js は 22 系。** Pi が `>=22.19` を要求し、1607 で動作を確かめたのが 22 系。上げるなら 1607 で起動を確かめてから。
- **Windows 版の Pi は npm で Windows 向けに入れる**（`--os=win32 --cpu=x64 --omit=dev --ignore-scripts`）。インストール時のスクリプトは走らせない。Windows x64 以外のネイティブ部品（`@earendil-works/pi-tui/native` の darwin・linux・win32-arm64）は消してよい。
- **MinGit を同梱し、`usr/bin/sh.exe` の写しを `usr/bin/bash.exe` として置く。** Pi は `bash.exe` を探すが、MinGit には `sh.exe`（中身は bash）しかない。
- **pi-web はフォークを使う。** 本家は Linux と macOS 版しか無く、Windows 対応・Termux 対応・スマホ表示の修正はフォークにある。画面を埋め込むので `web/` で `npm ci` と `vite build` をしてから、`go test ./...` を通し、`GOARCH=amd64`、`GOOS` を windows か linux にして `./cmd/pi-web` をビルドする。リリースに付いている実行ファイルを `checksums.txt` で照合して使ってもよい。`LICENSE` と `NOTICE` を同梱する。
- **`kit/` の起動スクリプトは書き換えない。** フォルダの形は起動スクリプトが前提にしている（下の「できあがりの形」）。合わないときは起動スクリプトではなく、置き方を合わせる。
- **`kit/defaults/` はフォルダごと `defaults/` に入れる。** 設定は Pi の既定の `~/.pi/agent` に置き、無いファイルだけ起動時に写す（`agent-dir.sh`）。置き場をずらすと、ヘルプを読んだエージェントが別の場所の設定を直してしまう。
- **subagent 拡張は Pi の同梱例に合わせる。** `kit/defaults/extensions/subagent/` は Pi 同梱の `examples/extensions/subagent` の写しで、ツールの説明文に agent 名の一覧を足したところだけが違う（元の説明だと、モデルが scope の "user" を agent 名と取り違えて毎回 1 度失敗した）。Pi の版を上げて例が変わっていたら、新しい例に写し直し、この 1 か所を足し直す。
- **`settings.json` の既定モデルは `"defaultProvider": "local"` と `"defaultModel": "coder"` に分けて書く。** `"defaultModel": "local/coder"` は効かず、ほかのモデルがあるとそちらが選ばれる。

## できあがりの形

Windows（`pi-kit-local-windows.zip`）:

```
pi-kit-local/
  pi.cmd piweb.cmd pi.sh piweb.sh agent-dir.sh README.md   ← kit/windows/
  defaults/                                               ← kit/defaults/
  node/node.exe node/LICENSE
  app/node_modules/@earendil-works/pi-coding-agent/dist/bundle/cli.js ほか
  mingit/                                                  ← MinGit を展開、usr/bin/bash.exe を足す
  web/pi-web.exe web/LICENSE web/NOTICE web/SOURCE.txt
```

Linux（`pi-kit-local-linux.tar.gz`）:

```
pi-kit-local/
  pi.sh piweb.sh agent-dir.sh README.md                    ← kit/linux/
  defaults/                                               ← kit/defaults/
  bin/pi ほか                                              ← pi-linux-x64.tar.gz を展開した pi/ フォルダ
  web/pi-web web/LICENSE web/NOTICE web/SOURCE.txt
```

## 合格条件（全部確かめてから渡す）

1. 取ってきたものを公式のチェックサムで確かめた（Pi は `SHA256SUMS`、Node.js は `SHASUMS256.txt`、MinGit はリリースに載っている SHA-256。npm の部品は npm の integrity）。
2. `web/SOURCE.txt` に、使った材料の版・タグ・コミットを全部書いた（Pi、Node.js、MinGit、pi-web のタグとコミット、このリポジトリのコミット）。
3. Linux 版: 空の置き場（`PI_CODING_AGENT_DIR` に空のフォルダ）で `pi.sh -p --no-session --mode json "hi"` を走らせ、
   置き場に `defaults/` の中身（`extensions/subagent/`・`extensions/recall.ts`・`agents/worker.md` を含む）が写り、ツールに `subagent` と `recall` が出る（接続先が無くてモデルの呼び出しが失敗するのは構わない）。
   同じ一式で `PIWEB_ARGS="-stt-url http://127.0.0.1:8125" piweb.sh -addr 127.0.0.1:<空きポート>` を起動し、そのポートの `/api/settings` が `"transcribe":true` を返す（引数と環境変数が pi-web に渡る）。
4. Windows 版: 「できあがりの形」のファイルがそろい、`mingit/usr/bin/bash.exe`・`find.exe`・`cp.exe` がある。実機での起動は人が確かめる。
5. 圧縮したファイルの SHA-256 を `.sha256` として横に置いた。

## pi-web だけ新しくする（Windows の zip を作り直す）

1. 新しいリリースの `pi-web_windows_amd64.exe` を `checksums.txt` で照合し、空のフォルダに `pi-kit-local/web/pi-web.exe` として置く。`LICENSE`・`NOTICE` は同じタグのもの、`SOURCE.txt` は今の zip から取り出して pi-web の行（タグとコミット）を直し、同じ `web/` に置く。
2. 今の zip を新しい名前で写し、そのフォルダで `zip -X <写した zip の絶対パス> pi-kit-local/web/*`（同じ名前のものが置き換わる）。
3. `unzip -t` と、中の `pi-web.exe` の SHA-256 を確かめ、`.sha256` を作り直す。

## MSYS2 が入っている PC（任意。一式は変えない）

Pi の bash を同梱の MinGit ではなく MSYS2 にするには、その PC の `%USERPROFILE%\.pi\agent\settings.json` に足す:

```json
"shellPath": "C:\\msys64\\usr\\bin\\bash.exe"
```

- Pi はこれを最優先する（Program Files の Git や PATH より先）。パスが無いと起動時にエラーになる。
- `kit/defaults/settings.json` には入れない。MSYS2 の無い PC で Pi が起動しなくなる。
- 未確認: `pi.sh` は node.exe に渡す PATH の先頭に MinGit を置くので、bash が MSYS2 でも `ls` などは MinGit のものが動く（msys ランタイムが 2 つ混ざる）。困ったら起動スクリプト側で直す。
