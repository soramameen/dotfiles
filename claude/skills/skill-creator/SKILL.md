---
name: skill-creator
description: 新しいスキルを対話的に作成・管理するためのメタスキル。/skill-creator で呼び出し、SKILL.md とディレクトリ構成を自動生成する。
disable-model-invocation: true
argument-hint: "[skill-name] [description]"
---

# Skill Creator

新しい Claude Code スキルを作成する。

## 手順

### 1. 情報の収集

引数から取得できなかった項目をユーザーに質問する。すべてを一度に聞くこと:

- **スキル名** (英数字・ハイフン、例: `my-skill`)
- **説明** (何をするか、いつ使うか)
- **スコープ**: personal (`~/.claude/skills/`) or project (`.claude/skills/`)
- **呼び出し方法**:
  - ユーザーのみ → `disable-model-invocation: true`
  - Claude自動のみ → トリガー条件を記述
  - 両方 → トリガー条件を記述、`disable-model-invocation` は設定しない
- **`context: fork` が必要か** — スキルが独立したサブタスクとして実行されるべき場合に設定
- **許可するツール** (`allowed-tools`) — 特定のツールのみ許可する場合

引数で skill-name と description が渡されている場合はそれを使い、残りの項目のみ質問する。

### 2. ディレクトリとファイルの作成

収集した情報をもとに以下を行う:

1. スキルディレクトリを作成: `<scope>/<skill-name>/`
2. `SKILL.md` を以下の形式で作成:

```markdown
---
name: <skill-name>
description: <説明>
argument-hint: "<引数があれば記述>"
# 以下は該当する場合のみ含める
disable-model-invocation: true
context: fork
agent: <エージェント名>
model: <モデル名>
allowed-tools:
  - Tool1
  - Tool2
---

# <Skill Name>

<スキルの具体的な指示をここに記述>
<!-- 引数は $ARGUMENTS, $0, $1 で参照 -->
<!-- 動的コンテキストは `!command` で注入 -->
```

3. スキルの本文（指示内容）はユーザーと相談して決める。ユーザーが明確な指示を持っている場合はそれに従い、曖昧な場合は提案する。

### 3. 確認

作成したファイルの内容を表示し、ユーザーに確認を求める。修正があれば対応する。

## ベストプラクティス

スキル作成時に以下を踏まえて最適な SKILL.md を生成すること。

### 引数の活用

スキルが入力を受け取る場合、frontmatter に `argument-hint` を設定し、本文で引数を参照する:

- `$ARGUMENTS` — 引数全体の文字列
- `$0` (`$ARGUMENTS[0]`) — 最初の引数
- `$1`, `$2`, ... — 2番目以降の引数

```markdown
---
argument-hint: "[target] [options]"
---
# My Skill
対象: $0
オプション: $1
```

### 動的コンテキスト注入

スキル実行時にシェルコマンドの結果を埋め込める。プロジェクト状態に応じた動的な指示に使う:

```markdown
現在のブランチ: `!git branch --show-current`
変更ファイル: `!git diff --name-only`
```

### サブエージェント実行 (`context: fork`)

スキルがメインの会話コンテキストを汚さずに独立実行すべき場合に使う。`agent` で実行エージェントを指定可能:

- `Explore` — コードベース調査
- `Plan` — 計画立案
- `general-purpose` — 汎用
- カスタムエージェント名

```markdown
---
context: fork
agent: Explore
---
```

### バックグラウンド知識スキル

ユーザーが直接呼び出さず、Claudeが自動でトリガーするスキルには `user-invocable: false` を設定:

```markdown
---
user-invocable: false
description: "TypeScriptファイル編集時に自動適用されるコーディング規約"
---
```

### モデル指定

特定のモデルで実行すべきスキルには `model` を設定:

```markdown
---
model: claude-sonnet-4-6
---
```

### サポートファイル

スキルディレクトリにテンプレート、例、スクリプトなどを含められる。本文から相対パスで参照可能:

```
skills/my-skill/
├── SKILL.md
├── templates/
│   └── component.template
└── examples/
    └── usage.md
```

### セッション変数

`${CLAUDE_SESSION_ID}` でセッションIDを参照可能。一時ファイルの名前空間分離などに使う。
