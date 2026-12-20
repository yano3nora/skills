# skills

Claude Code と Codex で共用する [Agent Skills](https://agentskills.io) 置き場。
macOS と Windows (git bash) の両方で使う。

Agent は、導入を頼まれたら [INSTALL.md](INSTALL.md) を読む。`install.sh` だけを流して終わらない。

## Skills

| skill | 内容 | 依存 |
|---|---|---|
| `chrome-connect` | chrome-devtools CLI をユーザの Chrome 本体へ接続する | Chrome 144 以上, `mise` または `chrome-devtools` CLI |
| `cmd-me` | ユーザーにコマンドを 1 手順ずつ渡し、結果を確かめて進める | macOS は `pbcopy`、Windows は `clip` |
| `gsheet` | Google Sheets のセルを読み書きする | `curl`, `jq`, `openssl`, Google Cloud の OAuth クライアント |
| `harness-on` | repo の文書の置き場所を、AGENTS.md・SPEC.md・issue・PR にそろえる | `gh` |
| `issue-it` | 作業中に見つけた別件を issue にして、元の作業へ戻る | `gh` |
| `kickoff` | 目標と検証ラインを決め、設計の合意を得て issue を作る | `gh` |
| `m365xl` | SharePoint / OneDrive 上の Excel をセル範囲だけ読み書きする | `curl`, `jq`, Entra のアプリ登録 |
| `qa-report` | 画面で動かして確かめ、スクショ付きの報告を PR のコメントか PDF にする | `gh`, Chrome, `pdftoppm`, `chrome-connect` |
| `show-me` | 図や擬似コードで今の話題を視覚化する | なし |
| `why-me` | 変更案を価値・必要性・実装の順に問い詰める | なし |
| `wrapup` | 検証し、決まった形で報告し、PR を作る | `gh`, `codex` |

## Getting Started

前提: git、mise 経由の `jq`。Windows は git bash で流す。

```sh
git clone https://github.com/yano3nora/skills.git ~/git/yano3nora/skills
cd ~/git/yano3nora/skills
./install.sh            # 全部入れる。./install.sh gsheet のように絞れる
```

Agent に入れさせるときは、次のように頼む。Agent は [INSTALL.md](INSTALL.md) の手順で、依存の確認からログインまでを進める。

> https://github.com/yano3nora/skills の INSTALL.md を読んで、gsheet を入れて

`install.sh` は配布用の経路で、コピーで入れる。
clone を直したらすぐ反映したい人は、clone から symlink を張る。
作者は個人の dotfiles でこの構成を使っている。

`install.sh` がやること:

- 置き先がこの clone を指す symlink なら、skip して警告する。理由: symlink の構成をコピーで上書きしない
- `skills/<name>/` を `~/.claude/skills/<name>` と `~/.codex/skills/<name>` へコピーする
- `skills/<name>/scripts/*` を `~/.local/bin/` へコピーする
- 既存の skill は削除して置き換える。理由: `.bak` を残すと Agent の skill 一覧に乗る
- `~/.local/bin/` の既存ファイルは `.bak.YYYYMMDDHHMMSS` に退避する
- どちらも中身が同じなら触らない

入れた後は Claude Code / Codex を再起動する。skill ごとの追加設定は各 `skills/<name>/README.md` を読む。

- `m365xl`: Entra のアプリ登録、設定ファイル、ログインが要る。手順は [README.md](skills/m365xl/README.md)
- `chrome-connect`: Chrome 側で remote debugging を ON にする。手順は Agent が [SKILL.md](skills/chrome-connect/SKILL.md) の「前提」に沿って案内する
- `gsheet`: OAuth クライアントの作成、設定ファイル、ログインが要る。手順は [README.md](skills/gsheet/README.md)

## Update

```sh
cd ~/git/yano3nora/skills
git pull
./install.sh
```

## Layout

```
.
├── AGENTS.md            # Agent が、この repo で作業するときに読む
├── INSTALL.md           # Agent が読む導入手順
├── install.sh
└── skills/
    └── <name>/
        ├── SKILL.md        # Agent が読む
        ├── README.md       # 人間が読む (必要な skill だけ)
        └── scripts/        # ~/.local/bin に入るコマンド (必要な skill だけ)
```

- `SKILL.md` は Agent 向け、`README.md` は人間向け。混ぜない
- `scripts/` のコマンドは bash 3.2 で書く。理由: macOS の `/bin/bash` と git bash の両方で動かす
- PowerShell から呼ぶコマンドには `<name>.cmd` の入口を添える。理由: Windows の Codex は PowerShell でコマンドを実行する
- 社内の文脈 (特定の spreadsheet の運用ルールなど) はこの repo に書かない。社内 repo に別の skill として置き、この repo を参照する
