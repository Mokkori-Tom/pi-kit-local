# pi-kit-local

ローカル LLM（llama.cpp など）で使う、**ゆるくて軽くて Web UI つき**のコーディングエージェント一式です。
[Pi](https://github.com/earendil-works/pi)（pi-coding-agent）と、その Web UI の [pi-web](https://github.com/khangkontum/pi-web) を、
設定ごとひとつのフォルダにまとめます。展開して起動スクリプトを実行するだけで使えます。設定は Pi の既定の場所（`~/.pi/agent`）に置くので、Pi のヘルプに書いてあるとおりに動きます。

このリポジトリにあるのは**作り方（レシピ）だけ**です。一式は [RECIPE.md](RECIPE.md) を読ませたエージェントに作らせます。

## 特徴

- **Windows 10 1607（LTSB 2016）でも動く。** Pi の単体版 `pi.exe` は Bun 製で、Bun が Windows 10 1809 以降の ConPTY を要求するため 1607 では起動しません。この一式は Node.js 22 の持ち運び版で Pi を動かすので、古い Windows でも動きます。
- **Web UI つき。** pi-web は Linux と macOS 版しか配られていないので、Windows でも動くように直したフォーク（[Mokkori-Tom/pi-web](https://github.com/Mokkori-Tom/pi-web)）の最新リリースを使います。
- **ゆるい・軽い。** Pi は道具が 4 つ（read・bash・edit・write）、承認なし、システムプロンプトは約 2,200 字。ローカル LLM でも長いプロンプトに押しつぶされません。
- **画像も読める**（llama-server に `--mmproj` を付けたとき）。
- **Windows はインストール不要。** bash は同梱の MinGit を使います。Git や Node.js を入れる必要はありません。

動作を確かめた環境：Windows 10 Enterprise 2016 LTSB（1607、ビルド 14393）、Debian 13。モデルは Ternary Bonsai 2.5 27B（llama.cpp）。

## 作り方

Linux か WSL で、このリポジトリを clone して、エージェントに「RECIPE.md のとおりに一式を作って」と頼みます。
材料（Pi・Node.js・MinGit・pi-web）はその時点の最新を取ってきて公式のチェックサムで確かめ、使った版は一式の `web/SOURCE.txt` に残ります。
できるのは `build/pi-kit-local-windows.zip`（約 136MB）と `build/pi-kit-local-linux.tar.gz` です。

## 使い方

### 最初に一度だけ：接続先を書く

一式の中の `defaults/models.json` の 2 か所を直します。初めて起動したときに `~/.pi/agent/`（Windows は `%USERPROFILE%\.pi\agent\`）へ写されます（同じ名前のファイルがあれば写しません）。起動した後に直すなら、写された先の `models.json` を直します。

```json
{"providers": {"local": {
  "baseUrl": "http://127.0.0.1:8080/v1",
  "api": "openai-completions",
  "apiKey": "${PI_KIT_API_KEY:-none}",
  "models": [{"id": "coder", "name": "local model", "contextWindow": 65536, "input": ["text", "image"]}]
}}}
```

- `baseUrl`：llama-server（や LiteLLM）の URL。`/v1` まで。
- `contextWindow`：**llama-server の `-c` を `-np` で割った値**（1 人あたりの文脈）。大きく書きすぎると、長い作業で要約が間に合わずに文脈があふれます。
- `input` の `image`：画像を読ませるなら残し、llama-server に `--mmproj` を付けます。`--mmproj` が無いなら `input` を消してください（画像を送った時点でエラーになります）。

llama-server の例（Ternary Bonsai 2.5 27B、16GB の GPU）：

```sh
llama-server -m Ternary-Bonsai-2.5-27B-Q2_0-mtp.gguf --mmproj Ternary-Bonsai-2.5-27B-mmproj-Q8_0.gguf \
  -ngl 999 -fa on -c 65536 -np 1 --jinja --host 127.0.0.1 --port 8080 \
  --reasoning-effort medium --spec-type draft-mtp --spec-draft-n-max 2
```

- Bonsai 2.5 は llama.cpp b11556 以降が要ります（古いと警告なしに出力が壊れます）。
- `--reasoning-effort medium` を付けないと、考えすぎて本文が空になることがあります。
- 思考の長いモデル（Qwen 系など）は `--reasoning-budget 4096` などで思考の長さに上限をかけると安定します。

### Windows

| やりたいこと | すること |
|---|---|
| ブラウザで使う | `piweb.cmd` をダブルクリック（作業フォルダは画面で選ぶ）、またはコマンドプロンプトで作業フォルダから `C:\tools\pi-kit-local\piweb.cmd` → http://127.0.0.1:9999 |
| 端末で使う | コマンドプロンプトで作業フォルダから `C:\tools\pi-kit-local\pi.cmd` |
| 1 回だけ依頼 | `pi.cmd -p "依頼"`（続きは `pi.cmd -c -p "..."`） |
| pi-web にフラグを足す | `piweb.cmd -stt-url http://127.0.0.1:8125` のように引数で、または環境変数 `PIWEB_ARGS`（空白区切り）で |

MSYS2 に慣れていれば、`/c/tools/pi-kit-local/piweb.sh` のように sh を直接走らせても使えます（mintty で端末として使うなら `pacman -S winpty`）。

### Linux

`~/pi-kit-local/piweb.sh`（ブラウザ）、`~/pi-kit-local/pi.sh`（端末）を作業フォルダから実行します。
`piweb.sh` の引数と環境変数 `PIWEB_ARGS` は pi-web にそのまま渡ります（例: 音声入力の `-stt-url`）。

会話の記録は `~/.pi/agent/sessions` に残り、ブラウザと端末で同じ会話を行き来できます。

## 注意

- **pi-web には認証がありません。** 待ち受けは 127.0.0.1 だけにしています（足すフラグで `-addr` を変えないでください）。ほかの PC から使えるようにしないでください（画面から作業フォルダのファイルを扱い、エージェントはコマンドを実行できます）。
- **Pi は承認なしでコマンドを実行します。** 作業フォルダの外にも手が届きます。大事なものがある PC では、作業用のユーザーや VM で使ってください。
- Windows 版の pi-web では、画面から端末を開く機能は使えません（ConPTY が要るため、1607 でも動くように外しています）。

## 仕組み

- **Windows で Node.js を使う理由：** `pi.exe`（Bun 製）は `ClosePseudoConsole` などの ConPTY の関数を直接読み込むので、1607 では起動の時点で止まります。Node.js 22 の `node.exe` と Pi の JavaScript は ConPTY を使いません。
- **pi-web のフォーク：** Unix だけの処理を OS ごとに分け（Windows では新しいプロセスグループで起動し `taskkill /T /F` で子ごと止める）、端末の機能は Windows では「使えない」と返し、`-pi-arg` で `node.exe cli.js` の形で Pi を起動できるようにしています。ほかに Termux とスマホ表示の修正も入っています。
- **起動スクリプト（Windows）：** 入口の `.cmd` は、同梱の bash で `.sh` を走らせるだけです。cmd は `.cmd` を OEM のコードページで読むので、英数字だけで書いています。パスは bash の組み込みの `pwd -W` で `C:/...` の形にして渡します（MinGit には `cygpath` がありません）。MinGit を PATH の先頭に置くのは `node.exe`・`pi-web.exe` に渡す分だけにして、MSYS2 から使ったときに 2 つの msys ランタイムが混ざらないようにしています。
- **設定は Pi の既定の場所：** `PI_CODING_AGENT_DIR` は変えず、`~/.pi/agent` を使います（以前は一式の `agent/` に向けていましたが、Pi のヘルプはどこも `~/.pi/agent` で書いてあるため、ヘルプを読んだエージェントが別の場所の AGENTS.md や設定を直してしまいました）。置き場に無い設定ファイルだけ `defaults/` から写します（`agent-dir.sh`、下のフォルダも含む）。旧版の一式の `agent/` があれば、初回の起動で中身を写して `agent.migrated` に名前を変えます。
- **サブエージェント拡張を最初から入れる：** Pi のヘルプと examples には subagent 拡張が載っていて、エージェントは「サブに任せて」と頼まれるとそれがある前提で呼び、無いと失敗します。そこで Pi 同梱の例（`examples/extensions/subagent` の `index.ts`・`agents.ts`、MIT）を `defaults/extensions/subagent/` に、作業役の定義を `defaults/agents/worker.md` に置きました。worker はモデルを指定せず（呼んだ側と同じ）、道具から subagent を外して入れ子にしません。例から変えたのは `index.ts` のツールの説明文だけで、使える agent 名を載せました（元の説明では scope の "user" を agent 名と取り違え、毎回 1 度失敗していました）。ローカルの Qwen4-35B で、手本に合わせる書き換え 16 本が単独 9〜11 本 → 16 本になりました（bash から `pi -p` を呼ぶ形でも同じ）。小さいモデル（3B）では逆に下がりました。
- **recall 拡張を最初から入れる：** 会話が圧縮されると、要約に残らなかった細部（読んだログの値・ID など）をエージェントは取り戻せず、推測で書くことがあります。`defaults/extensions/recall.ts` は、同じセッションの圧縮で消えた部分・捨てた分岐・fork 元のセッションから原文を探して読み直すツールです（ほかのセッションは見ません）。ローカルの Qwen4-35B で、圧縮後にログの ID を書く課題が拡張なし 1/5（うち 1 回は実在しない ID を捏造）→ あり 5/5 になり、手数もトークンも増えませんでした。
  引き直した各行の頭には、その記録の時刻を地域時間で付けます（例 `2026-12-18 13:05+09:00`）。過去の時刻を今と取り違えたり UTC を読み違えたりしないためです。
  タイムゾーンは環境変数 `PI_RECALL_TZ` > `settings.json` の `"recall": {"timeZone": "Asia/Tokyo"}` > システムの設定の順に決まります。IANA 名として不正なら UTC で表示して警告します。

## 版を上げるとき

作り直すだけです（レシピは常に最新を取ってきます）。Node.js を 22 系より上げるときと、Pi の subagent 拡張の例が変わったときの扱いは RECIPE.md の「制約」にあります。

## ライセンス

- このリポジトリのスクリプトと設定：MIT（[LICENSE](LICENSE)）
- 作った一式に入るもの：Pi（MIT）、pi-web（MIT、一部 Apache-2.0。`NOTICE` を同梱）、Node.js（MIT ほか、`node/LICENSE`）、MinGit（Git は GPLv2 ほか、`mingit/` 内のライセンス）。
  **作った一式を人に配るときは、それぞれのライセンスに従ってください**（特に MinGit は GPLv2 なので、配るならソースの提供が要ります）。

## 謝辞

[Pi](https://github.com/earendil-works/pi)（Earendil）、[pi-web](https://github.com/khangkontum/pi-web)（khangkontum）、[Node.js](https://nodejs.org/)、[Git for Windows](https://gitforwindows.org/) に感謝します。
