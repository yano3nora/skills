# AGENTS - Development Guide
## Overview
- TODO: この repo は何をするものか
- TODO: 主要な技術スタック / 実行環境
- TODO: 関連 repo / 移植元 / 参照実装があれば書く
- アプリケーションのドメイン (ルール、用語、状態、画面) の正は `SPEC.md`。ドメインに関わる判断の前に読む。「要確認」の項目を推測で確定しない

### 🎯 Role & Objective
あなたはエキスパートソフトウェアエンジニアとして、この repo の設計・実装・テストを行うこと。

### 🚨 CRITICAL: Architecture
- **TODO: 最重要な設計原則**: なぜ重要かを書く
- **TODO: 依存境界**: どの層が何に依存してよいかを書く
- **TODO: 状態管理の原則**: global state / singleton / cache などの扱いを書く
- **TODO: 失敗モード**: 前提にすべき失敗や edge case を書く
- **TODO: YAGNI / 過剰設計禁止**: 広げてはいけない方向を書く

### 📂 Code Organization Constraints
- **`TODO/`**: TODO
- **`TODO/`**: TODO
- **`TODO/`**: TODO
- **型 / 境界**: TODO

### 🛠️ Workflow & Development Rules
- **Secrets**: 企業名・製品名・機密情報などがあった場合、コード上に残らないように汎用・一般名称に差し替えること。
- **Commit**: `git commit` は基本的には人間判断で行うため、指示されたとき以外はコミットせず人間に判断を委ねること。
- **Push / Publish**: `npm publish` や main への push など、外部へ公開・配布する操作は Agent が実行しない。人間が判断して実行する。PR を作るための branch の push と PR 作成は、指示されたら行ってよい。
- **Workflow**: 実装作業は `kickoff` skill で始め、`wrapup` skill で終える。作業中に見つけた別件は `issue-it` skill で issue にする。画面での確認と記録は `qa-report` skill で行う。
    - 設計の判断が無い小さい変更は、issue を省いてよい。`wrapup` は省かない。
    - skill が無い環境では、https://github.com/yano3nora/skills の `install.sh` で入れる。
- **Testing**: 作業の完了を報告する前に、次の 3 段を実行する。実行しなかった段は、理由を付けて未検証と報告する。
    - 静的解析: TODO: lint、型検査、format のコマンド
    - ビルドと単体テスト: TODO: コマンド。不具合の修正では、修正前に失敗するテストを足す
    - 動的確認: TODO: 手元で動かす方法。CLI のコマンドか、開発サーバの URL
- **Documentation**:
    - 正本は、コード、テストなどの決定的なハーネス、最小のコメントとする。
    - アプリケーションのドメインは `SPEC.md` に書ききる。ルールを変えたら同じ PR で直す。
    - 技術的なアーキテクチャと作業の進め方は、このファイルに書く。
    - 計画と設計の決定は GitHub issue に書く。決定を含む issue には `ADR` label を付ける。
    - 大きな変更の前に、`ADR` label の issue を close 済みも含めて検索する。
    - 作業の結果と、リリース後に閉じる項目は PR 本文に書く。PR を作らない作業の結果は、issue のコメントに書く。
    - 未着手の作業は、すぐ issue にする。`docs/` に TASK・ADR・BACKLOG の文書を作らない。
- **Versioning / Release**: TODO
