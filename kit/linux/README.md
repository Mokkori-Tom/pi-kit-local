# pi-kit-local（Linux）

## 最初に一度だけ
1. この pi-kit-local フォルダを好きな場所（例 ~/pi-kit-local）に置く。
2. agent/models.json の 2 か所を直す。
   - "baseUrl": "http://SERVER:PORT/v1" → 同じ PC の llama-server なら "http://127.0.0.1:8080/v1"
   - "contextWindow": 32768 → llama-server の -c を -np で割った値（-np 1 なら -c と同じ）
   画像を読ませるなら llama-server に --mmproj を付ける（"input": ["text", "image"] は入れてある。
   --mmproj なしで画像を送るとエラーになるので、画像を使わないなら "input" を消す）。

## 使い方（作業したいフォルダから）
- ブラウザで使う:  ~/pi-kit-local/piweb.sh   → http://127.0.0.1:9999（xdg-open があれば開く）。止めるときは Ctrl+C。
- 端末で使う:      ~/pi-kit-local/pi.sh
- 1 回だけ依頼:    ~/pi-kit-local/pi.sh -p "依頼"   （続きは  pi.sh -c -p "続きの依頼"）
- 会話の記録は agent/sessions。ブラウザと端末で同じ会話を行き来できる。

## 中身
- bin/    Pi（公式の Linux x64 版、MIT）
- web/    pi-web（khangkontum/pi-web に Windows 対応の変更を当てたもの、MIT、LICENSE と NOTICE を同梱）
- agent/  設定（models.json、settings.json）と会話の記録（sessions/）。各自のホームには何も書かない。

## 注意
- pi-web は認証が無い。待ち受けは 127.0.0.1 だけで、ほかの PC から使えるようにはしないこと。
