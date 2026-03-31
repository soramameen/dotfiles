---
name: setup-hooks
description: Claude Code のhooksをベストプラクティスに沿って設定する。hookの新規追加・修正時に使う
context: fork
---

# Setup Hooks

Claude Code の hooks をベストプラクティスに沿って設定する。

## 手順

1. ユーザーに以下を確認する（まとめて質問）:
   - 何を自動化したいか
   - グローバル設定（`~/.claude/settings.json`）かプロジェクト設定（`.claude/settings.json`）か

2. 要件に合った hook イベント・matcher を選定する

3. 複数ステップの処理はスクリプトファイルに分離する:
   - グローバル: `~/.claude/hooks/<name>.sh`
   - プロジェクト: `"$CLAUDE_PROJECT_DIR"/.claude/hooks/<name>.sh`

4. スクリプトを作成し `chmod +x` する

5. `settings.json` に hook を追加する

6. 動作確認方法をユーザーに案内する

## ベストプラクティス

- シェル変数は必ず引用符で囲む（`"$VAR"`）
- `|| true` でエラーを握りつぶさない
- pre-commit 相当の処理は `PreToolUse` + `Bash` matcher で `git commit` を検知
- 長時間処理は `async: true` を検討（ただし pre-commit は sync）
- `spec/` の有無など、プロジェクト条件を確認してからコマンド実行する
- exit code: 0=続行、2=ブロック（Claude にフィードバック）、その他=非ブロッキングエラー

## 現在の設定

`!cat ~/.claude/settings.json`
