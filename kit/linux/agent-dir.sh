# pi.sh と piweb.sh が読み込む。設定の置き場は Pi の既定（~/.pi/agent、PI_CODING_AGENT_DIR があればそれ）のまま使う。
# Pi の資料（ヘルプ）はどこも ~/.pi/agent で書いてあるので、場所を変えるとヘルプを読んだエージェントの動きがずれる。
# 置き場に無い設定ファイルだけ、一式の defaults/ から写す（あるものは上書きしない）。
AGENT=${PI_CODING_AGENT_DIR:-$HOME/.pi/agent}
mkdir -p "$AGENT"
if [ -d "$KIT/agent" ]; then   # 旧版（一式の agent/ を置き場にしていた）からの引っ越し。写したら名前を変えて二度は写さない
  cp -Rn "$KIT/agent/." "$AGENT/" 2>/dev/null
  mv "$KIT/agent" "$KIT/agent.migrated" && echo "pi-kit: 設定と会話の記録を $AGENT に移した（元は agent.migrated）" >&2
fi
# 下のフォルダ（extensions/subagent、agents）も含め、無いファイルだけ写す
(cd "$KIT/defaults" && find . -type f) | while read -r f; do
  [ -e "$AGENT/$f" ] || { mkdir -p "$(dirname "$AGENT/$f")" && cp "$KIT/defaults/$f" "$AGENT/$f"; }
done
