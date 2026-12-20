---
name: gsheet
description: Google Sheets (spreadsheet) のセルをファイル経由で読み書きする CLI。スクリプトで作った値や、何十行・何百行にもなる値を spreadsheet に書くときは、connector ではなく gsheet の @file を使う。理由: connector は値を Agent が本文に書き起こすので、量に比例して token と誤記が増える。数セルの手編集や、読むだけなら Google Sheets connector でよい。connector が無い環境 (Codex など) では常に gsheet。
---

# gsheet

`gsheet` は本人の OAuth で Sheets REST API を直接叩く CLI。Agent の種類を問わず使える。
Claude の Google Sheets connector とは、値を誰が運ぶかで使い分ける。

- 値をファイルで渡したいときは `gsheet` を使う。`gsheet set <id> <range> @<file>` で、ファイルの中身は Agent の本文を通らない
    - 例: Excel や CSV を写す。スクリプトで作った表を書く。シートを丸ごと入れ替える
    - 理由: connector は全セルの値を Agent が本文に書き起こす。量に比例して token が増え、書き写しの誤りも混ざる
- 数セル〜十数行の手編集と、読むだけの作業は connector でよい。理由: 準備が要らず、通信も 1 往復で済む
- connector が無い環境では、常に `gsheet` を使う
- どちらも、編集履歴はログインした本人の名前で残る

## 認証

- 「設定が無い」と出たら作業を止める。ユーザに `~/.config/gsheet/config.json` を置いてもらう
    - 進め方は、次の文書の段 3 に従う
        - https://github.com/yano3nora/skills/blob/main/INSTALL.md
    - 値を作る側の手順は、この skill と同じ場所にある `README.md` の「管理者向け」にある
    - client ID や client secret を探し回らない、作らない、書かない
- 「ログインしていない」「token の更新に失敗した」と出たら作業を止め、次の順でログインする
    1. `gsheet login < /dev/null` を実行する。出力の認可の URL を、そのままユーザに示す
        - `< /dev/null` を付ける。理由: stdin が開いた Agent では、コマンドが入力を待って終わらない
    2. ユーザに、ブラウザで許可してもらう。ブラウザは `http://127.0.0.1:8085/?state=...&code=...` の開けないページに移る。これで正しい
    3. ユーザに、そのアドレスバーの URL を丸ごと貼ってもらう
    4. `gsheet login '<貼られた URL>'` を実行する。1 の実行から 10 分以内に行う
    - 貼られた URL を、ファイル、commit、issue、ほかのコマンドに書かない。理由: 認可コードを含む
    - terminal を使えるユーザは、自分で `gsheet login` を実行して、URL を端末に貼ってもよい
- 403 は「ユーザ本人がその spreadsheet を編集できない」が最有力。ブラウザで開いて編集できるかをユーザに確認する

## 使い方

`gsheet --help` を読んでから使う。出力は Sheets API の compact JSON そのまま。

```bash
gsheet meta   <url|id>                       # sheet 名と行列数
gsheet get    <url|id> 'Sheet1!A1:C10'       # 値を取得
gsheet set    <url|id> 'Sheet1!B5' '[["Completed"]]'
gsheet set    <url|id> 'Sheet1!A2' @values.json
gsheet append <url|id> 'Sheet1!A:C' '[["a","b","c"]]'
gsheet api    POST spreadsheets/<id>:batchUpdate @requests.json
gsheet export <url|id> ./book.xlsx           # spreadsheet を xlsx で保存
```

## 手順

1. 書き込み前に `meta` と `get` で対象の sheet 名と range を確かめる
2. 大きな値は、スクリプトで JSON ファイルに書き、`@<file>` で渡す。値を本文に書かない
3. 書いた後に `get` で読み直し、元のデータと突き合わせる。読み直しの出力が大きいときは、保存されたファイルをスクリプトで比べる
4. 初回や大きな変更は、ユーザに spreadsheet のバックアップを取ることを提案する

## 注意

- Claude Code では `gsheet …` を単一コマンドとして Bash tool で呼ぶ。`cd` / パイプ / `&&` / リダイレクトで包まない
    - 理由: sandbox は `googleapis.com` への通信を拒否する。settings.json の `excludedCommands: ["gsheet *"]` はコマンド文字列全体が `gsheet …` のときだけ一致する
    - 出力の JSON はそのまま読む。jq で整形しない
    - values / body は 3 つ目の引数か `@<file>` で渡す。`<<<` や `<` の stdin は使わない
    - `dangerouslyDisableSandbox` は使わない
- 数式は `=SUM(A1:A3)` の文字列で渡す。`set` と `append` は `USER_ENTERED` で評価する
    - `USER_ENTERED` は `+1` を数値の 1 に、`=` で始まる文を数式に変える
    - 文字をそのまま残したいときは、`api` で `valueInputOption=RAW` を付けて書く

        ```bash
        gsheet api PUT 'spreadsheets/<id>/values/Sheet1%21A1?valueInputOption=RAW' @body.json   # body.json は {"values":[[...]]}
        ```

- `set` は values の形だけ書く。range より小さい values を送っても、残りのセルは消えない
- 消すときは `""` を送る。`null` は既存値を保持する
- range を単一セルで渡すと、そこを左上として values の形に書く。`A1` に `[["a","b"]]` を送ると B1 も更新される
- 行や列の削除、書式の変更、sheet の追加と削除は、`api` で batchUpdate を呼ぶ
- xlsx を入力にするツールへ渡すときは、`export` でファイルに落とす。成功すると、保存先の path だけを出す
    - 既にあるファイルは上書きする。失敗したときは、保存先を変えない
- Windows の Codex は PowerShell で `gsheet.cmd` を呼ぶ
    - JSON はファイルに UTF-8 で書き、`'@<file>'` で渡す。理由: 引数の JSON は PowerShell → cmd → bash で引用符が壊れる。先頭の `@` は PowerShell の splatting なので引用符で囲む
    - `<sheet>` は URL ではなく ID を渡す。引数に `&` を入れない。理由: cmd が `&` をコマンド区切りと解釈する
    - 日本語をコマンド引数に入れない。range の sheet 名だけは可
- 通信は 60 秒で打ち切り、`curl: (28)` で終了する。自動 retry はしない
    - 打ち切り後に再実行するときは、先に `get` か `meta` で結果を確認する。打ち切り後もサーバ側で処理が続くことがある
    - 結果を確認できない `append` / `api` の POST は再実行しない。ユーザに判断を委ねる
- 同じ spreadsheet への呼び出しは並列にしない
- ファイル名からの検索は Google Drive connector に任せる。`gsheet` は URL か ID だけを受ける
