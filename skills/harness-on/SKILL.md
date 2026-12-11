---
name: harness-on
description: repo の文書の置き場所を、root の AGENTS.md と SPEC.md、GitHub の issue と PR にそろえる。新しい repo に雛形を置くときと、docs/ に TASK・ADR・BACKLOG・SPEC の文書が残る repo を移行するときに使う。「harness-on して」「この repo を新しい流儀に移行して」と言われたら、ファイルを変える前に読む。
---

# harness-on

repo を次の状態にする。

| 置く物 | 置き場所 |
|---|---|
| 技術的なアーキテクチャと、作業の進め方 | root の `AGENTS.md`。`CLAUDE.md` は `@AGENTS.md` の 1 行だけにする |
| アプリケーションのドメイン。業務やゲームのルール、用語、状態、画面 | root の `SPEC.md` |
| 計画と設計の決定 | GitHub issue。決定を含む issue には `ADR` label |
| 作業の結果と、リリース後に閉じる項目 | PR 本文 |
| issue と PR の形式 | `.github/ISSUE_TEMPLATE/` と `.github/pull_request_template.md` |

新しい repo と既存の repo で、手順は同じにする。
新しい repo は、移す物が無いだけである。足りない物を置いて終わる。

雛形は、この skill の `templates/` にある。

## 1. 調べる

この手順では、何も書き換えない。

- root の `AGENTS.md`、`CLAUDE.md`、`SPEC.md` の有無と中身。
- `docs/` の中身。`TASK-*`、`ADR-*`、`SPEC-*`、`BACKLOG.md` と、それ以外に分ける。
- `.github/` の issue と PR の template。
- repo の owner、公開範囲、`ADR` label の有無。

```sh
gh repo view --json nameWithOwner,visibility,viewerPermission
gh label list --search ADR
```

- 検証の入口。lint、型検査、テスト、ビルド、手元で動かす方法。`AGENTS.md` の Testing に書く。
- 古い文書を参照している箇所。README、コード、CI、文書サイトを検索する。
    - `docs/` を読み書きする script も探す。例: 雛形から製品の repo を作る script。
    - 見つけた ADR の番号が、この repo の物か、別の repo の物かを分ける。

## 2. 計画を示して合意を取る

次の表を示す。合意の前に、ファイルも issue も変えない。

- ファイルごとの扱い。置く、移す、消す、残すのどれか。
- TASK の文書。完了か進行中かを判定して示す。判定できないものは、ユーザーに聞く。
    - Todo と testcases のチェックだけで判定しない。理由: チェックの付け忘れがある。merge 済みの PR と git の履歴でも確かめる。
    - 完了した文書も、最後まで読む。notes の節に、保留にした作業や、後で要る調査メモが残ることがある。
    - 見つけたら一覧にして、issue にするか捨てるかをユーザーに聞く。
- ADR の文書の一覧。状態を添える。決定済み、検討中、置き換えられて無効のどれか。
- BACKLOG の項目の一覧。項目ごとに、issue にするか捨てるかをユーザーが決める。決まっていない項目がある間は、BACKLOG を消さない。
- 既存の template と雛形の差。既存の節を残すか、雛形に替えるかを聞く。
    - 検証の項目の節と、リリース後の項目の節は必ず置く。節の名前は `Testcase` と `Release` にする。理由: `wrapup` と `qa-report` がこの名前で探す。
- 既存の `AGENTS.md`、`CLAUDE.md`、`SPEC.md` から消える規則と文。1 行ずつ示す。
- 公開 repo では、文書の本文を issue に出してよいかを聞く。社名、製品名、機密と思われる内容があれば示す。

次の物は動かさない。

- `docs/` にある、TASK・ADR・SPEC・BACKLOG 以外の文書と画像。例: 製品の説明書、文書サイトの原稿。
- repo の管理設定。例: branch protection。必要なら提案だけを出す。

## 3. 適用する

branch を切り、次の順で進める。理由: issue の番号が決まらないと、文書から link できない。

1. `ADR` label が無ければ作る。
2. ADR の文書を、1 件ずつ issue にする。
    - 本文は書き換えない。先頭に、元のファイル名と決定した日を足す。
    - 相対パスの link と画像は、issue からは開けない。残すファイルへの link は、repo の URL に直す。
    - 作る前に、同じ題の issue を検索する。あれば、それを使う。理由: 途中で止まった後のやり直しで、二重に作らない。
    - 題に、元の番号を残す。例: `ADR-0002: ...`。理由: コードのコメントが元の番号で参照している。
    - `ADR` label を付ける。決定済みと無効の issue は close する。検討中の issue は open のままにする。
    - 無効な決定は、置き換えた issue の番号をコメントに書く。
3. 進行中の TASK の文書を issue にする。節の名前は `templates/.github/ISSUE_TEMPLATE/task.md` に合わせる。
4. ユーザーが選んだ BACKLOG の項目を issue にする。
5. `SPEC.md` を作る。
    - 無ければ `templates/SPEC.md` を写す。あれば、既存の内容を残し、足りない節だけを足す。
    - `SPEC-*` などの仕様の文書から、ドメインの内容を移す。実装の案と懸念は移さず、要るものだけ issue にする。
    - 枠組みやテンプレートが持つ汎用のモデルと、技術的な規則は `AGENTS.md` に残す。
    - ドメインの内容がまだ無い repo では、雛形のまま置く。
    - アプリケーションのドメインが無い repo では、`SPEC.md` を置かない。例: 設定の集まり、小さい道具。その旨を `AGENTS.md` に 1 行で書く。
    - 決定への link は並べない。決定は `ADR` label で検索する。
6. `AGENTS.md` を直す。
    - 無ければ `templates/AGENTS.md` を写し、TODO を repo の内容で埋める。
    - あれば、Testing と Documentation の節に雛形の内容を取り込む。repo 固有の規則は残す。ほかの節は変えない。
    - 消すのは、手順 2 で合意した規則と文だけにする。
    - `SPEC.md` へ移した内容は、`AGENTS.md` から消す。
7. `CLAUDE.md` が無ければ `templates/CLAUDE.md` を写す。
    - あれば、中身を `AGENTS.md` へ移し、`@AGENTS.md` の 1 行にする。Claude Code だけに要る指示は、その下に残す。
8. `.github/` の template を、合意した形で置く。
9. 移し終えた `TASK-*`、`ADR-*`、`SPEC-*`、`BACKLOG.md` と、その雛形を `git rm` で消す。
10. 手順 1 で見つけた参照を直す。

- issue を作るたびに、元のファイルと issue の番号を表に控える。この表は PR 本文に載せる。
    - 表は、作業の間、移行の issue のコメントに書いておく。移行の issue が無ければ `kickoff` で作る。
- 完了した TASK の文書は、issue にせず消す。履歴は git に残る。

## 4. 確かめる

- 消した文書への参照が残っていない。`docs/TASK`、`docs/ADR`、`docs/SPEC`、`BACKLOG` を検索する。
- ADR の件数が合う。

```sh
gh issue list --label ADR --state all
```

- repo の lint、テスト、ビルドが通る。文書サイトがあれば、そのビルドも通す。
- `AGENTS.md` の Testing に書いたコマンドを、実際に 1 回ずつ実行する。

## 5. 終える

- 報告と PR は `wrapup` に従う。PR 本文に、元のファイルと issue の対応表を載せる。
- 人間が決める点を、提案として 1 行ずつ書く。例: main の branch protection、古い issue template の整理。
