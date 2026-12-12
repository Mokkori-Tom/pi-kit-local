# pi.sh と piweb.sh が読み込む。設定の置き場は Pi の既定（%USERPROFILE%\.pi\agent、PI_CODING_AGENT_DIR があればそれ）のまま使う。
# Pi の資料（ヘルプ）はどこも ~/.pi/agent で書いてあるので、場所を変えるとヘルプを読んだエージェントの動きがずれる。
# 置き場に無い設定ファイルだけ、一式の defaults/ から写す（あるものは上書きしない）。
# node.exe の ~ は USERPROFILE なので、bash の HOME（MinGit と MSYS2 で違う）ではなく USERPROFILE から作る。
mkdir -p "${PI_CODING_AGENT_DIR:-$USERPROFILE/.pi/agent}"
AGENT=$(cd "${PI_CODING_AGENT_DIR:-$USERPROFILE/.pi/agent}" && pwd)
AGENT_W=$(cd "$AGENT" && pwd -W)             # C:/Users/... の形（pi-web.exe に渡す分）
if [ -d "$KIT/agent" ]; then   # 旧版（一式の agent/ を置き場にしていた）からの引っ越し。写したら名前を変えて二度は写さない
  cp -Rn "$KIT/agent/." "$AGENT/" 2>/dev/null
  mv "$KIT/agent" "$KIT/agent.migrated" && echo "pi-kit: 設定と会話の記録を $AGENT_W に移した（元は agent.migrated）" >&2
fi
# 下のフォルダ（extensions/subagent、agents）も含め、無いファイルだけ写す
(cd "$KIT/defaults" && find . -type f) | while read -r f; do
  [ -e "$AGENT/$f" ] || { mkdir -p "$(dirname "$AGENT/$f")" && cp "$KIT/defaults/$f" "$AGENT/$f"; }
done
