# gsheet

Google Sheets のセルを読み書きする CLI。
Sheets REST API を `curl` で直接叩く。認可は本人の OAuth で、`gsheet login` でログインする。
Agent 向けの使い方は `SKILL.md`。このファイルは人間向けのセットアップ手順。

## 利用者向け: セットアップ

前提: repo の `install.sh` を流し済み。`jq` が mise で入っている。`openssl` が使える。

1. `~/.config/gsheet/config.json` を書く。値は「管理者向け: OAuth クライアントを作る」で作ったもの

    ```json
    {
      "client_id": "<client ID>.apps.googleusercontent.com",
      "client_secret": "<client secret>"
    }
    ```

    - Windows は `%USERPROFILE%\.config\gsheet\config.json`。git bash の `~` は `%USERPROFILE%` に解決される
    - 組織の client ID は公開 repo に書かない。理由: 組織を特定できる

2. `~/.local/bin` を PATH に通す。`install.sh` はここにコマンドを置く
    - macOS: `echo "$PATH" | tr ':' '\n' | grep -x "$HOME/.local/bin"` で何も出なければ、`~/.zshrc` に次を足して shell を開き直す

        ```sh
        export PATH="$HOME/.local/bin:$PATH"
        ```

    - Windows: ユーザー環境変数 PATH に `%USERPROFILE%\.local\bin` と mise の shims を足す。PowerShell で次を流し、git bash と PowerShell を開き直す。理由: PowerShell から `gsheet.cmd` を呼ぶ経路は `.bashrc` を読まないので、shims が PATH に無いと `jq` が見つからない

        ```powershell
        [Environment]::SetEnvironmentVariable('Path', "$env:USERPROFILE\.local\bin;$env:LOCALAPPDATA\mise\shims;" + [Environment]::GetEnvironmentVariable('Path','User'), 'User')
        ```

3. terminal でログインする

    ```sh
    gsheet login
    ```

    - 表示された URL をブラウザで開き、Google アカウントで許可する。macOS は自動で開く
    - 許可すると、ブラウザは `http://127.0.0.1:8085/?state=...&code=...` の開けないページに移る。これで正しい
    - そのアドレスバーの URL を丸ごとコピーし、terminal に貼って Enter を押す
    - 同意画面が出たら、アプリ名を確かめる。設定したものと違えば中止する
    - 「Google はこのアプリを確認していません」と出たら、アプリ名を確かめてから「詳細」→「(アプリ名) に移動」で進む。審査に出していない本番のアプリで出る
    - token は `~/.config/gsheet/token.json` に保存される。このファイルは秘密。共有しない
    - ログアウトは `token.json` を消す
    - terminal を開けない環境では、Agent に「gsheet にログインして」と頼む。Agent が URL を示すので、ブラウザで許可し、移った先の URL を Agent に渡す

4. macOS の Claude Code で sandbox を使っている場合だけ: `~/.claude/settings.json` に除外を足す。理由: sandbox は `googleapis.com` への通信を拒否する

    ```json
    {
      "sandbox": {
        "excludedCommands": ["gsheet *"]
      }
    }
    ```

5. 動作確認。自分が編集できる spreadsheet で試す

    ```sh
    gsheet meta https://docs.google.com/spreadsheets/d/<id>/edit
    ```

    Windows は PowerShell からも確認する。Codex はこの経路で呼ぶ

    ```powershell
    gsheet meta <id>
    ```

## 利用者向け: 使い方

```sh
gsheet --help
gsheet meta   <url|id>                       # sheet 名と行列数
gsheet get    <url|id> 'Sheet1!A1:C10'       # 値を取得
gsheet set    <url|id> 'Sheet1!B5' '[["Completed"]]'
gsheet set    <url|id> 'Sheet1!A2' @values.json
gsheet append <url|id> 'Sheet1!A:C' '[["a","b","c"]]'
gsheet export <url|id> ./book.xlsx           # spreadsheet を xlsx で保存
```

- 触れるのは、ログインした本人が編集できる spreadsheet だけ。共有の追加設定は要らない
- 編集履歴は本人の名前で残る
- 再ログインが要るのは、token を失効させたときと、6 か月使わなかったとき。同意画面がテスト中なら 7 日ごとに要る

## 管理者向け: OAuth クライアントを作る

1 つ作り、使う人全員で同じ client ID を使う。Sheets API は無料で、請求先アカウントも要らない。
作業は Google Cloud のコンソールの画面で行う。gcloud は要らない。

1. プロジェクトを作る。Sheets 専用にしておく
2. 「API とサービス」→「ライブラリ」で Google Sheets API を有効にする
3. 「Google Auth Platform」で同意画面を作る。旧称は「OAuth 同意画面」。場所は https://console.cloud.google.com/auth/overview
    - 「概要」→「開始」で、アプリ名、サポートのメール、対象、連絡先を入れる
    - 対象は、GCP の組織の有無で選ぶ
        - 組織がある: 「内部」を選ぶ。組織の外の人は使えない。ログイン時の警告も出ない
        - 組織が無い: 「外部」を選ぶ。作った後に、「対象」→「アプリを公開」で本番にする。審査には出さない
            - 理由: テスト中のままだと、refresh token が 7 日で失効し、毎週ログインが要る
            - 審査の無い本番では、ログイン時に「Google はこのアプリを確認していません」と出る。「詳細」→「(アプリ名) に移動」で進む
            - 審査の無いアプリを使えるのは 100 人まで
    - 「データアクセス」で、スコープ `https://www.googleapis.com/auth/spreadsheets` だけを足す
4. 「クライアント」→「クライアントを作成」で、種類を「デスクトップ アプリ」にする
5. 表示された client ID と client secret を、利用者に伝える
    - デスクトップ アプリの client secret は、秘密として扱われない。理由: 配布するアプリに埋め込む前提の値である
    - それでも公開 repo には書かない

失効させるときは、利用者が Google アカウントの「サードパーティ製のアプリとサービス」から外す。組織全体で止めるときは、OAuth クライアントを削除する。

## 設計メモ

- 実行時の依存は `curl`, `jq`, `openssl` だけ。理由: Windows でも SDK 無しで動かす
- `scripts/gsheet` は bash 3.2 で書く。理由: macOS の `/bin/bash` と git bash の両方で動かす
- `scripts/gsheet.cmd` は PowerShell / cmd からの入口。Windows の Codex は PowerShell でコマンドを実行する
    - `CHERE_INVOKING=1` を立てる。理由: login shell は HOME へ cd するので、相対の `@file` が読めなくなる
- ログインはループバックへのリダイレクトを使う。ただし受け口のサーバは立てず、URL を貼ってもらう
    - 理由: Google のデバイスコード方式は、Sheets のスコープを許可しない
    - 理由: Windows の git bash には nc が無く、受け口を立てるには追加の依存が要る
    - PKCE と state を付ける。理由: 認可コードの横取りと、別のログインのすり替えを防ぐ
- access token は期限の 2 分前まで cache し、それ以降は refresh token で更新する
- 一時ファイルは作った直後に登録し、終了時に消す。`$(...)` の中でも trap を張り直す。理由: bash は subshell に EXIT trap を引き継がない
- 既知の制限: `gsheet login` と、token を更新する別のコマンドが同時に走ると、token が混ざることがある。並列に呼ばない
- code、refresh token、Authorization header は、600 の一時ファイルで curl に渡す。理由: プロセス引数は他のプロセスから見える
    - 書く前に、改行、空白、引用符、バックスラッシュを弾く。理由: 値は curl 設定ファイルの引用符の中に入り、改行で別の設定行を差し込める
- values / body は stdin で curl に渡す。理由: 大きな values は引数の長さ上限を超える
- values / body は `@<file>` でも渡せる。理由: 大きな値を Agent の本文に書かずに済む。Windows では引用符が壊れるのも防ぐ
- ファイル名からの検索はやらない。Google Drive connector に任せる
