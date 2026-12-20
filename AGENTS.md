# AGENTS

Claude Code と Codex で共用する Agent Skills の置き場。
repo の構成と、skill を書くときの規則は、`README.md` の Layout にある。

## 導入を頼まれたとき

skill や CLI の導入、更新、設定、ログインを頼まれたら、`INSTALL.md` の手順で進める。
例: 「gsheet を入れて」「m365xl を使えるようにして」。

- `install.sh` だけを流して終わらない。理由: 依存、PATH、設定ファイル、ログインが残る。
- 人間向けの `README.md` の手順を、Agent が読み替えて進めない。

## この repo を変えるとき

- public の repo である。社名、製品名、組織ごとの設定の値を書かない。
- `scripts/` のコマンドは bash 3.2 で書く。変えたら `bash -n` と `shellcheck` を通す。
- 導入の手順を変えたら、`INSTALL.md` を直す。各 skill の `SKILL.md` に、同じ手順を写さない。
