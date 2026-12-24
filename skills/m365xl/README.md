# m365xl

SharePoint / OneDrive 上の Excel を、セル範囲だけ読み書きする CLI。
Microsoft Graph の workbook API を `curl` で直接叩く。ファイル全体の download / upload はしない。
Agent 向けの使い方は `SKILL.md`。このファイルは人間向けのセットアップ手順。

## 利用者向け: セットアップ

前提: repo の `install.sh` を流し済み。`jq` が mise で入っている。

1. `~/.config/m365xl/config.json` を書く。値の選び方は 2 つある
    - Windows は `%USERPROFILE%\.config\m365xl\config.json`。git bash の `~` は `%USERPROFILE%` に解決される
    - 個人で試す方法: Microsoft 公式の「Microsoft Graph Command Line Tools」の client ID を借りる。アプリ登録は要らない

        ```json
        {
          "tenant_id": "organizations",
          "client_id": "14d82eec-204b-4c2f-b7e8-296a70dab67e"
        }
        ```

    - 組織で使う方法: 管理者が登録したアプリの値を使う。組織での利用はこちらを既定にする。手順は「管理者向け: アプリを登録する」

        ```json
        {
          "tenant_id": "<tenant ID>",
          "client_id": "<client ID>"
        }
        ```

    - 自組織の tenant ID と client ID は公開 repo に書かない。理由: 組織を特定できる
    - 借りる方法は、組織が認めた場合だけ使う。欠点は 4 つ
        - `organizations` は自組織に固定しない。どの組織の職場アカウントでもログインできる
        - 監査ログが公式アプリの名前で残り、`m365xl` の操作と見分けられない
        - 同意が公式アプリに付く。同じアプリを使う Graph PowerShell にも同じ権限が開く
        - Microsoft がこの client ID の第三者利用を止めると、ログインできなくなる

2. `~/.local/bin` を PATH に通す。`install.sh` はここにコマンドを置く
    - macOS: `echo "$PATH" | tr ':' '\n' | grep -x "$HOME/.local/bin"` で何も出なければ、`~/.zshrc` に次を足して shell を開き直す

        ```sh
        export PATH="$HOME/.local/bin:$PATH"
        ```

    - Windows: ユーザー環境変数 PATH に `%USERPROFILE%\.local\bin` と mise の shims を足す。PowerShell で次を流し、git bash と PowerShell を開き直す。理由: PowerShell から `m365xl.cmd` を呼ぶ経路は `.bashrc` を読まないので、shims が PATH に無いと `jq` が見つからない

        ```powershell
        [Environment]::SetEnvironmentVariable('Path', "$env:USERPROFILE\.local\bin;$env:LOCALAPPDATA\mise\shims;" + [Environment]::GetEnvironmentVariable('Path','User'), 'User')
        ```

3. terminal でログインする。表示された URL をブラウザで開き、コードを入力する

    ```sh
    m365xl login
    ```

    - 同意画面が出たら、アプリ名を確かめる。設定したものと違えば中止する。同意が済んでいる組織では、画面は出ない
    - 管理者のアカウントには「組織の代理として同意する」が出る。チェックを付けない
        - 付けると、組織の全員がこのアプリを同意画面なしで使える
        - 各自が触れるファイルの範囲は変わらない。ただし、誰が使い始めたかを同意で気づけなくなる
    - 普段使いの一般アカウントでログインする。理由: token が届く範囲は、本人が触れる全ファイルになる

    - token は `~/.config/m365xl/token.json` に保存される。このファイルは秘密。共有しない
    - 再ログインが要るのは、90 日使わなかったときと、管理者が失効させたとき
    - ログアウトは `token.json` を消す
    - terminal を開けない環境では、Agent に「m365xl にログインして」と頼む。Agent が URL とコードを示すので、ブラウザで入力し、済んだと Agent に伝える

4. macOS の Claude Code で sandbox を使っている場合だけ: `~/.claude/settings.json` に除外を足す。理由: sandbox は Microsoft への通信を拒否する

    ```json
    {
      "sandbox": {
        "excludedCommands": ["m365xl *"]
      }
    }
    ```

5. 動作確認。自分が編集できる Excel の URL で試す。共有リンクか、アドレスバーの `Doc.aspx?sourcedoc=...` 形式を受ける

    ```sh
    m365xl meta 'https://<tenant>.sharepoint.com/...'
    ```

    Windows は PowerShell からも確認する。Codex はこの経路で呼ぶ。引数は JSON 配列のファイルで渡す。
    エディタで `args.json` に `["meta", "https://<tenant>.sharepoint.com/..."]` と書いてから呼ぶ

    ```powershell
    m365xl '@args.json'
    ```

## 利用者向け: 使い方

```sh
m365xl --help
m365xl meta <url|ref>                          # ref と、sheet 名・使用範囲の一覧
m365xl get  <url|ref> 'Sheet1!A1:C10'          # 値と数式
m365xl set  <url|ref> 'Sheet1!B5' '[["Completed"]]'
m365xl api  GET '<ref>/workbook/tables'        # 生 API
```

- 触れるのは、ログインした本人がブラウザで編集できるファイルだけ
- 編集履歴は本人の名前で残る
- 他の人がファイルを開いていても、共同編集として書ける。相手がファイルをロックしているときは拒否される
- 書いた値は、開いている画面に再読み込みなしで出る。出ないときはページを再読み込みする。理由: 長く開いたままのタブは接続が切れている
- 扱えるのは `.xlsx` 系だけ。`.xls` と、個人用 Microsoft アカウントの OneDrive は扱えない
- Windows の PowerShell から呼ぶときは、引数を JSON 配列のファイルに書き、`m365xl '@<args.json>'` で渡す。理由: `m365xl.cmd` を通ると、cmd が引数の `&` や `%` を命令として解釈する
    - ファイルはエディタで作る。PowerShell のコマンドに JSON を埋め込まない。理由: PowerShell の引用符の規則で中身が壊れる
    - ファイルの中身の例: `["get", "<ref>", "Sheet1!A1:C3"]`

    ```powershell
    m365xl '@args.json'
    ```


## 管理者向け: アプリを登録する

権限と監査を `m365xl` だけに閉じたいときに行う。借りた client ID で足りるなら要らない。
Microsoft Entra 管理センターで 1 回だけ行う。アプリは組織で 1 つあれば足りる。secret は作らない。

1. 「アプリの登録」→「新規登録」を開く
    - 名前は任意
    - サポートされるアカウントの種類は「この組織ディレクトリのみ」
    - リダイレクト URI は空のまま
2. 「Authentication (Preview)」→「設定」タブの「パブリック クライアント フローを許可する」を「有効」にして保存する。理由: デバイスコード方式は secret を持たない
    - 古い画面では、メニューの名前は「認証」、値は「はい」である
3. 「API のアクセス許可」→「アクセス許可の追加」→「Microsoft Graph」→「委任されたアクセス許可」で次の 2 つを足す
    - `Files.ReadWrite.All`
    - `offline_access`
4. 同じ画面で「<組織名> に管理者の同意を与えます」を押す。理由: 利用者ごとの同意画面を省く
    - 既定で入っている `User.Read` は残す
    - 押した後、「状態」の列が 3 つとも「<組織名> に付与されました」になる
5. 「概要」の「ディレクトリ (テナント) ID」と「アプリケーション (クライアント) ID」を利用者に渡す
    - 「オブジェクト ID」は使わない

- 委任権限なので、アプリが触れる範囲は「ログインした本人が触れるファイル」を超えない
- 利用者を絞るときは「エンタープライズ アプリケーション」で「割り当てが必要」を有効にし、ユーザを割り当てる
- 失効は、利用者の「サインイン セッションの取り消し」か、アプリの削除で行う

## 設計メモ

- 実行時の依存は `curl` 7.76 以上と `jq` 1.7 以上だけ。理由: Windows でも SDK 無しで動かす
- `scripts/m365xl` は bash 3.2 で書く。理由: macOS の `/bin/bash` と git bash の両方で動かす
- `scripts/m365xl.cmd` は PowerShell / cmd からの入口。Windows の Codex は PowerShell でコマンドを実行する
    - この経路では、引数の全体を `@<args.json>` で渡す。理由: cmd は `.cmd` の引数を再解釈するので、外から来た値をコマンド行に置けない
- 認可は委任権限のデバイスコード方式。理由: secret を配らずに済み、編集履歴が本人の名前で残る
- scope は `Files.ReadWrite.All`。理由: `Files.ReadWrite` は本人の OneDrive だけで、SharePoint の共有ファイルに届かない
- access token は期限まで cache し、切れたら refresh token で更新する
- 秘密の値は stdin か 600 の一時ファイルで curl に渡す。理由: プロセス引数は他のプロセスから見える
    - Windows は 600 が効かない。token と一時ファイルの保護は、ユーザ profile の ACL に頼る
- URL は Graph の shares API で `drives/<driveId>/items/<itemId>` に解決する
    - アドレスバーの `Doc.aspx?sourcedoc=...` 形式も解決できる。Graph の文書には無く、実テナントで確かめた
- `set` は `formulas` プロパティで書く。理由: 定数も数式も同じ配列で書ける
- workbook の session は使わない。理由: 1 回ごとの呼び出しで足り、変更は毎回ファイルに保存される。`set` の直後の `get` も新しい値を返す
- 読み取りは `$select` で項目を絞る。理由: 既定の応答は書式や表示文字列も含み、大きな範囲で遅い
- ファイル名からの検索はやらない。claude.ai の Microsoft 365 connector に任せる
