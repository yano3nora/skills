# INSTALL - Agent 向けの導入手順

この repo の skill と CLI を、ユーザの端末に入れる手順。読むのは Agent である。
人間向けの手順は `README.md` と、各 `skills/<name>/README.md` にある。

ユーザは、次のように頼む。

> https://github.com/yano3nora/skills の INSTALL.md を読んで、gsheet を入れて

## 進め方

- コマンドは Agent が実行する。ユーザに頼むのは、ファイルの保存とブラウザでの操作だけにする。
- 段を上から順に進める。各段は、最初に「確かめる」を実行し、済んでいれば飛ばす。
- 入れるのは、ユーザが頼んだ skill だけにする。頼まれた名前が無ければ、どれを入れるかを聞く。
- 段が失敗したら止まる。出力を示し、次に何が要るかを 1 つだけ伝える。出力に設定の値や token があれば伏せる。
- 通信が拒否されたら、「通信が拒否されたとき」を読む。

## 1. 前提を確かめる

```sh
for c in git curl; do command -v "$c" >/dev/null 2>&1 || echo "missing: $c"; done
```

- `missing` が出たら、止まる。この手順は、これらを入れない。
- Windows では、Git Bash で実行する。Git Bash が無ければ、止まる。
    - Windows の環境の作り方は、次の記事にある。
        - https://zenn.dev/yano3nora/articles/82a23c2b597a65

skill ごとの依存は、`README.md` の Skills の表にある。入れる skill の行を読み、無いものを確かめる。
`gsheet` と `m365xl` は、`jq` も要る。`gsheet` は `openssl` も要る。版の条件は、各 skill の `README.md` にある。

```sh
for c in jq openssl; do command -v "$c" >/dev/null 2>&1 || echo "missing: $c"; done
```

- `jq` が無く、`mise` があれば、`mise use -g jq` で入れる。
- それ以外の依存が無ければ、止まって、ユーザに伝える。

## 2. skill を入れる

確かめる。名前は、入れる skill に替える:

```sh
for n in gsheet m365xl; do [ -f ~/.claude/skills/$n/SKILL.md ] || [ -f ~/.codex/skills/$n/SKILL.md ] || echo "missing skill: $n"; command -v "$n" >/dev/null 2>&1 || echo "missing command: $n"; done
```

- 何も出なければ、入っている。
- CLI を持たない skill は、`missing command` を無視する。

入れる:

```sh
git clone https://github.com/yano3nora/skills.git ~/git/yano3nora/skills
```

```sh
~/git/yano3nora/skills/install.sh gsheet m365xl
```

- 名前は、入れる skill に替える。名前を省くと、全部を入れる。
- clone が既にあれば、clone の代わりに `git -C ~/git/yano3nora/skills pull --ff-only` を実行する。
- 更新を頼まれたら、「確かめる」が何も出さなくても、`pull` の後に `install.sh` をもう一度実行する。
    - 理由: `install.sh` はコピーを置く。`pull` だけでは、置いたコピーが古いまま残る。
    - 変わらないものは `unchanged`、clone への symlink は `skip` と出る。どちらも正常である。
- `install.sh` は、skill を `~/.claude/skills` と `~/.codex/skills` に置き、コマンドを `~/.local/bin` に置く。
- 入れた後も `command -v` が何も出さなければ、`~/.local/bin` が PATH に無い。
    - 直し方は、`skills/gsheet/README.md` の「利用者向け: セットアップ」の 2 にある。
    - shell の設定ファイルを変える前に、変える内容をユーザに伝える。
    - 直るまでの間は、`~/.local/bin/gsheet` のように、場所を付けて呼ぶ。
- 入れた skill は、Agent を再起動した後に一覧へ出る。再起動をユーザに頼むのは、全部の段が終わった後にする。

CLI を持たない skill は、ここで終わりである。「終わりの報告」へ進む。

## 3. 設定ファイルを置く

`gsheet` と `m365xl` は、組織ごとの設定ファイルが要る。

| CLI | 場所 | 中身 |
|---|---|---|
| `gsheet` | `~/.config/gsheet/config.json` | `client_id` と `client_secret` |
| `m365xl` | `~/.config/m365xl/config.json` | `tenant_id` と `client_id` |

確かめる。入れた CLI の分だけを見る:

```sh
ls ~/.config/gsheet/config.json ~/.config/m365xl/config.json
```

無いときは、止まって、ユーザにファイルの保存を頼む。

- 値は、組織の管理者から受け取るように伝える。ユーザが受け取り先を示していれば、それに従う。
- Windows の場所は、`%USERPROFILE%\.config\<CLI の名前>\config.json` である。
- ユーザが「保存した」と答えたら、「確かめる」をもう一度実行する。
- 値を作る側の手順は、各 skill の `README.md` の「管理者向け」にある。Agent は実行しない。

設定の値の扱い:

- 値を会話に貼るように頼まない。貼られても、ファイルやコマンドに写さない。ユーザ自身に保存してもらう。
- 値を探し回らない。作らない。repo、issue、PR に書かない。
- `config.json` と `token.json` の中身を表示しない。

## 4. ログインする

入れた skill の `SKILL.md` の「認証」の手順に従う。ここに写さない。理由: 手順の正を 1 つにする。

- `gsheet`: `~/git/yano3nora/skills/skills/gsheet/SKILL.md`
- `m365xl`: `~/git/yano3nora/skills/skills/m365xl/SKILL.md`

確かめ方は、段 5 と同じである。段 5 が通れば、ログインは済んでいる。

## 5. 疎通を確かめる

ユーザが編集できるファイルの URL を受け取り、実行する。

```sh
gsheet meta '<spreadsheet の URL>'
```

```sh
m365xl meta '<Excel の URL>'
```

- URL は引用符で囲む。理由: URL の `&` を、shell が命令の区切りと読む。
- sheet 名の一覧が返れば、完了である。
- 403 が返ったら、ユーザがそのファイルをブラウザで開いて編集できるかを聞く。

## 通信が拒否されたとき

環境が通信を止めている。

- macOS の Claude Code の sandbox は、`gsheet` と `m365xl` の通信を止める。
    - 直し方は、各 skill の `README.md` の「利用者向け: セットアップ」の 4 にある。設定の変更はユーザに頼む。
- クラウド上の作業環境は、許可した host にだけ通信できる。「クラウド上の作業環境」を読む。

## クラウド上の作業環境

例: Claude Code のクラウド環境。手元の端末と、3 点が違う。

- 外への通信は、許可した host だけに届く。
- 人は、環境の中にファイルを保存できない。
- 環境の中のファイルは、セッションが替わると消えることがある。

環境の管理者が、次の 2 つを先に準備する。Agent は、準備が無ければ止まって、ユーザに伝える。

1. 通信の許可に、次の host を足す。

    | host | 使うもの |
    |---|---|
    | `github.com` | この repo の clone |
    | `sheets.googleapis.com` | `gsheet` の読み書き |
    | `oauth2.googleapis.com` | `gsheet` のログインと token の更新 |
    | `docs.google.com` と `*.googleusercontent.com` | `gsheet export` |
    | `graph.microsoft.com` | `m365xl` の読み書き |
    | `login.microsoftonline.com` | `m365xl` のログインと token の更新 |

2. 環境変数に、設定の値を置く。

    ```
    GSHEET_CLIENT_ID=<client ID>
    GSHEET_CLIENT_SECRET=<client secret>
    M365XL_TENANT_ID=<tenant ID>
    M365XL_CLIENT_ID=<client ID>
    ```

    - 環境変数は、その環境を使う全員が読める。環境を共有する範囲は、値を渡してよい人に限る。

Agent は、段 3 で設定ファイルが無いとき、環境変数から書く。
各 skill は、Agent が設定の値を書くことを禁じている。この節は、その唯一の例外である。理由: 値は管理者が環境に置いたもので、Agent は写すだけである。

1. 環境変数を確かめる。値は表示しない。

    ```sh
    for v in GSHEET_CLIENT_ID GSHEET_CLIENT_SECRET M365XL_TENANT_ID M365XL_CLIENT_ID; do [ -n "$(printenv "$v")" ] && echo "set: $v"; done
    ```

2. 組の 2 つが両方 `set` なら、書く。片方だけなら書かず、ユーザに伝える。

    ```sh
    (umask 077 && mkdir -p ~/.config/gsheet && jq -n '{client_id: env.GSHEET_CLIENT_ID, client_secret: env.GSHEET_CLIENT_SECRET}' > ~/.config/gsheet/config.json)
    ```

    ```sh
    (umask 077 && mkdir -p ~/.config/m365xl && jq -n '{tenant_id: env.M365XL_TENANT_ID, client_id: env.M365XL_CLIENT_ID}' > ~/.config/m365xl/config.json)
    ```

ログインがセッションをまたいで残らない環境では、セッションごとに段 4 を行う。

## 終わりの報告

次の形で、ユーザに伝える。

- 使えるようになったもの。
- 飛ばした段と、その理由。
- ユーザに残っている作業。無ければ「ありません」と書く。
- Agent の再起動が要るか。段 2 で入れたときだけ要る。
