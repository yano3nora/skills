---
name: issue-it
description: 作業の途中で見つけた別件を、対象 repo の GitHub issue にして、すぐ元の作業へ戻る。「issue-it」「issue にしておいて」「あとでやる」「ついでにこれも直したい」と言われたときや、作業中に範囲外の不具合や改善点を見つけたときに使う。
---

# issue-it

別件を 1 件の issue にする。書いたら、元の作業へ戻る。
目的は、元の作業を止めないこと。だから、ユーザーへの質問を最小にする。

## 1. 対象の repo を決める

- ユーザーが repo を言ったら、それを使う。
- 言わなければ、別件のコードがある repo にする。
- どの repo か決められないときだけ、ユーザーに聞く。聞くのは 1 回にする。

## 2. 作ってよい repo かを確かめる

```sh
gh repo view <owner>/<repo> --json nameWithOwner,visibility,viewerPermission,isInOrganization
gh api user --jq .login
gh api user/orgs --paginate --jq '.[].login'
```

- owner が、ユーザーのアカウントか、ユーザーが所属する組織であること。違えば作らず、ユーザーに伝える。
- `visibility` が `PUBLIC` なら、社名、製品名、機密と思われる内容を書かない。
    - 入りそうなら、作る前にユーザーに伝え、判断を待つ。既存の issue へのコメントでも同じにする。

## 3. 重複を探す

```sh
gh issue list -R <owner>/<repo> --state open --search "<キーワード>"
```

- 同じ内容の issue があれば、新しく作らない。その issue にコメントで情報を足す。
    - 足した情報が設計の決定を含むなら、`gh issue edit <番号> -R <owner>/<repo> --add-label ADR` を実行する。

## 4. 本文を書く

読む人は、いまの会話を知らない。この issue だけで着手できるように書く。
ユーザーの 1 行に足りない情報は、いまの会話とコードから Agent が補う。

```markdown
## 何が起きているか
現状と、困ること。

## どこで見つけたか
repo、ファイル、行。見つけたときにしていた作業。

## 根拠
エラーの出力、再現手順、該当するコード。

## やりたいこと
分かっている範囲の方針。分からなければ「未調査」と書く。
```

- 推測は「推測」と書く。確かめた事実と混ぜない。
- 秘密情報、token、個人情報を書かない。出力を貼るときは、先に伏せる。

## 5. 作って戻る

```sh
gh issue create -R <owner>/<repo> --title "<題>" --body-file <ファイル>
```

- 題は、状態か要望を 1 文で書く。
- 設計の決定を含むなら、`--label ADR` を足す。label が無ければ先に作る。
- 作ったら、URL を 1 行で報告する。
- すぐ元の作業へ戻る。別件の調査や修正を始めない。
