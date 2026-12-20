---
name: m365xl
description: SharePoint / OneDrive 上の Excel (.xlsx) を、ファイル全体を置き換えずにセル範囲だけ読み書きする CLI。「この SharePoint の Excel のここを直して / 値を入れて / 行を足して」と言われたら使う。Microsoft 365 connector の download → 編集 → upload は使わない。ローカルの .xlsx ファイルの編集には使わない。
---

# m365xl

`m365xl` は Microsoft Graph の workbook API でセル範囲だけを読み書きする CLI。Agent の種類を問わず使える。

- SharePoint / OneDrive 上の Excel の部分修正は、常に `m365xl` を使う
    - 理由: ファイル全体の置き換えは、同時編集中の他人の変更と、図形・ピボット・書式を壊す
- ファイルを開いている人がいても、共同編集として書ける。相手がファイルをロックしているときは `accessConflict` で拒否される。そのときはユーザに伝える
- 書いた値は、開いている人の画面に再読み込みなしで出る
    - ユーザが「画面に出ない」と言ったら、`get` で値を確認し、ページの再読み込みを頼む。理由: 長く開いたままのタブは接続が切れていて、変更を受け取らない
- 編集履歴はログインしたユーザの名前で残る
- ファイル名からの検索は Microsoft 365 connector に任せる。`m365xl` は URL か ref だけを受ける
- URL は共有リンクか、ブラウザのアドレスバーの `Doc.aspx?sourcedoc=...` 形式を受ける

## 認証

- 「設定が無い」と出たら作業を止める。ユーザに `~/.config/m365xl/config.json` を置いてもらう
    - 進め方は、次の文書の段 3 に従う
        - https://github.com/yano3nora/skills/blob/main/INSTALL.md
    - 値を作る側の手順は、この skill と同じ場所にある `README.md` の「管理者向け」にある
    - tenant ID や client ID を探し回らない、作らない、書かない
- 「ログインしていない」「token の更新に失敗した」と出たら作業を止め、次の順でログインする
    1. `m365xl login` を実行する。すぐ終わる。出力の URL とコードを、そのままユーザに示す
        - 前のログインが途中で残っていると、1 でも最長 60 秒待つ。「ログインした」と出れば、そこで完了
    2. ユーザに、ブラウザで URL を開き、コードを入力して許可してもらう
    3. ユーザが「済んだ」と答えたら、もう一度 `m365xl login` を実行する。「ログインした」と出れば完了
    - 3 が「まだ許可されていない」と返したら、ユーザに確かめてから、3 をやり直す
    - コードの期限は 15 分。切れた後の `m365xl login` は、新しいコードを出す
    - 管理者のアカウントを使うユーザには、1 の前に伝える。「組織の代理として同意する」にチェックを付けない
    - terminal を使えるユーザは、自分で `m365xl login` を実行してもよい。terminal では、許可が済むまで待つ
- 403 は「ユーザ本人がそのファイルを編集できない」が最有力。ブラウザで開いて編集できるかをユーザに確認する
    - 共有リンクでしか権限が無いファイルは、`meta` から 403 になる。理由: URL を ref に解決した後は、リンクの権限が届かない

## 使い方

`m365xl --help` を読んでから使う。出力は compact JSON。

```bash
m365xl meta <url|ref>                          # ref と、sheet 名・使用範囲の一覧
m365xl get  <ref> 'Sheet1!A1:C10'              # 値と数式
m365xl get  <ref> 'Sheet1'                     # 使用範囲の全体
m365xl set  <ref> 'Sheet1!B5' '[["Completed"]]'
m365xl api  POST "<ref>/workbook/worksheets/Sheet1/range(address='5:5')/insert" '{"shift":"Down"}'
```

## 手順

1. `meta` に URL を渡し、`ref` と sheet 名と使用範囲を得る。以降は `ref` を使う。理由: URL の解決の往復が減る
2. `get` で書き込む範囲の現在値を読む。`formulas` があるセルは数式なので、値で上書きしない
3. `set` で書く。書いた後に `get` で結果を確認する
4. 初回や大きな変更は、ユーザにコピーしたファイルで試すことを提案する

## set の規則

- 単一セルを渡すと、そこを左上として values の形に書く。`B5` に `[["a","b"]]` を送ると C5 も更新される
- `A1:B2` 形式の範囲を渡すときは、values の行数と列数を範囲に合わせる。合わないと `m365xl` が送信前に拒否する
- `A:C` や `1:3` のような列全体・行全体の範囲と、名前付き範囲は `set` が拒否する。理由: 行列数を照合できず、範囲全体を上書きし得る
- `null` のセルは変更しない。`""` のセルは消す
- 数式は `"=SUM(A1:A3)"` の文字列で渡す
- 書式は変えない。書式やセル・行の挿入と削除は `api` で Graph の workbook API を直接呼ぶ

## api の規則

- path は `https://graph.microsoft.com/v1.0/` 以下を渡す
- path の中の sheet 名は percent-encode する。`get` と `set` は自動で encode する
- 行全体の挿入: `POST <ref>/workbook/worksheets/<sheet>/range(address='5:5')/insert` に `{"shift":"Down"}`
- 行全体の削除: `POST <ref>/workbook/worksheets/<sheet>/range(address='5:5')/delete` に `{"shift":"Up"}`
- address を `A5:C5` にすると、その列のセルだけがずれる。他の列と行の対応が崩れるので、表の行には使わない
- 表への行追加: `POST <ref>/workbook/tables/<table>/rows` に `{"values":[[...]]}`

## 注意

- Claude Code では `m365xl …` を単一コマンドとして Bash tool で呼ぶ。`cd` / パイプ / `&&` / リダイレクトで包まない
    - 理由: sandbox は Microsoft への通信を拒否する。settings.json の `excludedCommands: ["m365xl *"]` はコマンド文字列全体が `m365xl …` のときだけ一致する
    - 出力の JSON はそのまま読む。jq で整形しない
    - values / body は 3 つ目の引数か `@<file>` で渡す。`<<<` や `<` の stdin は使わない
    - `dangerouslyDisableSandbox` は使わない
- 大きな values はファイルに書き、`@<file>` で渡す
- Windows の Codex は PowerShell で `m365xl.cmd` を呼ぶ。引数は必ずファイルで渡す
    - 引数を並べた JSON 配列を UTF-8 でファイルに書き、`m365xl '@<args.json>'` で呼ぶ。この形だけを使う
    - 例: ファイルの中身は `["set", "drives/<driveId>/items/<itemId>", "集計!B5", [["完了"]]]`。呼び出しは `m365xl '@C:\Users\<name>\<project>\tmp\args.json'`
    - values と body は文字列にせず、JSON のまま配列に入れる
    - ファイルは、ファイルを書く tool で作る。PowerShell のコマンドに JSON を埋め込まない。理由: PowerShell の引用符の規則で中身が壊れる
    - 呼び出しごとに新しいファイル名にする。理由: 書き込みに失敗したとき、前回の引数で実行しない
    - URL、sheet 名、日本語は、すべてファイルの中に書く。コマンド行に直接書かない
    - 理由: cmd が引数の `&` や `%` を命令として解釈する。sheet 名や URL は外から来た値なので、命令になり得る
    - ファイルの path は英数字と `\` `:` `.` `_` `-` だけにする。先頭の `@` は PowerShell の splatting なので引用符で囲む
    - macOS と git bash では、この形は要らない
- 通信は 60 秒で打ち切り、`curl: (28)` で終了する。自動 retry はしない
    - 打ち切り後に再実行するときは、先に `get` で結果を確認する。打ち切り後もサーバ側で処理が続くことがある
    - 結果を確認できない `api` の POST は再実行しない。ユーザに判断を委ねる
    - 429 / 503 / 504 は少し待ってから、同じ手順で確認して再実行する
- 同じファイルへの呼び出しは並列にしない。理由: workbook API は並列で失敗しやすい
- 扱えるのは `.xlsx` 系だけ。`.xls` と、個人用 Microsoft アカウントの OneDrive は扱えない
- `meta` は sheet の数だけ通信する。sheet が多いファイルは時間がかかる
