---
name: commit
description: git diffで差分確認・レビューし、フォーマット後に適切な単位でコミットする
allowed-tools: Bash(git *), Bash(bundle exec rubocop *), Bash(yarn *), Bash(npx *), Read, Glob, Grep
---

# commit - 差分レビュー & コミットスキル

git diff で差分を確認・レビューし、フォーマッタを実行した上で、適切な単位でコミットする。

## 実行手順

### Step 1: 差分の確認

1. `git diff` (unstaged) と `git diff --cached` (staged) を実行
2. 差分がなければ「コミット対象の変更がありません」と報告して終了
3. 変更ファイル一覧を把握する

### Step 2: 差分のレビュー

変更内容を確認し、以下の観点でレビューする:

- **セキュリティ問題**: 秘密情報のハードコード、インジェクション脆弱性等
- **明らかなバグ**: typo、ロジックエラー、未使用import等
- **不要な変更**: デバッグコード (binding.pry, console.log, debugger)、不要なコメント

**問題がある場合**:
- 問題点をユーザーに報告する
- コミットせずに終了する（ユーザーが修正してから再度 `/commit` を呼ぶ）

**問題がない場合**: Step 3 へ進む

### Step 3: フォーマット

プロジェクト種別を判定し、**変更ファイルのみ**に対してフォーマッタを実行する:

1. **Railsプロジェクト** (Gemfile に `rails` がある):
   - `bundle exec rubocop -a <変更ファイル>` を実行
2. **Node.jsプロジェクト** (package.json がある):
   - package.json の scripts から format/lint:fix コマンドを確認して実行
   - 見つからなければ prettier, eslint --fix を試行
3. **その他**: プロジェクトのフォーマッタ設定 (.editorconfig, Makefile 等) を確認して適切に実行

フォーマッタの変更があれば差分に含める。

### Step 4: コミット単位の判断と実行

1. 変更ファイルを論理的なまとまりでグルーピングする:
   - 同一機能に関する変更はまとめる
   - 独立した変更（リファクタ、バグ修正、新機能等）は分割する
2. 各グループに対して:
   - `git add <対象ファイル>`
   - Conventional Commits 形式でコミットメッセージを生成
   - `git commit -m "<type>: <description>"` を実行
3. コミット結果をユーザーに報告する

### コミットメッセージの形式

Conventional Commits に従う:

```
<type>: <簡潔な説明（日本語可）>
```

type: feat, fix, refactor, style, docs, test, chore, perf, ci
