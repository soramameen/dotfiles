---
name: rename-planner
description: "コードベース全体でシンボル/メソッド/association等のrename計画を立てる。全出現箇所を網羅的にgrepし、パターン分類して漏れのないrenameプランを生成する。プランにはコミット単位の実行ステップ(修正→テスト→format→review→commit)を含む。rename系タスクの着手時に使用する。"
argument-hint: "<old_name> <new_name> [search_path]"
context: fork
---

# Rename Planner

コードベース全体で rename 対象を網羅的に洗い出し、コミット単位の実行プランを生成する。

## 入力

- `$ARGS[0]`: 旧名 (例: `gmo_pg_merchant`)
- `$ARGS[1]`: 新名 (例: `current_gmo_pg_merchant`)
- `$ARGS[2]`: 検索パス (省略時: カレントディレクトリ)

## Phase 1: 全出現箇所の網羅的収集

**最重要**: パターンを仮定せず、まず旧名の全出現を洗い出す。

以下を並行で実行:
- `app/` 配下の全出現 (`.rb`, `.yml`, `.yaml`, `.graphql`, `.ts`, `.tsx`)
- `spec/` 配下の全出現
- `config/` 配下の全出現

検索は **旧名そのもの** で行い、部分一致も含める。除外すべきパターンは後で分類時に除外する。

## Phase 2: 出現パターンの分類

全出現箇所を以下のカテゴリに分類する:

### rename が必要なパターン
| カテゴリ | 例 | 説明 |
|---------|-----|------|
| **getter呼び出し** | `object.old_name` | メソッド呼び出し |
| **setter呼び出し** | `create(:factory, old_name: ...)` | キーワード引数によるsetter |
| **シンボル参照** | `:old_name` (preload, joins, includes等) | eager load, joins等 |
| **delegate** | `delegate :old_name` | 委譲 |
| **association定義** | `has_one :old_name` | 定義そのもの |
| **属性参照** | `attr_reader :old_name`, ivar `@old_name` | PORO等 |

### rename が **不要** なパターン（要根拠）
| カテゴリ | 例 | 理由 |
|---------|-----|------|
| **別モデルのbelongs_to** | `belongs_to :old_name` | モデル名は変わらない |
| **ファクトリ名** | `create(:old_name)` | ファクトリ名≠association名 |
| **ローカル変数名** | `let(:old_name)`, `old_name = ...` | 変数名は任意 |
| **文字列定数** | `"scope.old_name.write"` | 外部API互換性 |
| **自動生成ファイル** | `.ts`, bundled yaml | 再生成で対応 |
| **コメント内** | `# old_nameは...` | 必要に応じて更新 |
| **外部APIキー名** | OpenAPI/GraphQL field名 | 互換性維持 |

## Phase 3: ファイル単位の全件確認

**rename対象ファイルは、対象行だけでなくファイル全体を旧名でgrep**する。
同一ファイル内の別の箇所に見落としがないことを確認する。

## Phase 4: コミット単位の実行プランを出力

rename対象をレイヤー別にグルーピングし、各ステップごとに **修正 → テスト実行 → format → review → commit** のサイクルを回す計画を立てる。

### コミット分割の原則

| 順序 | コミット単位 | 理由 |
|------|------------|------|
| 1 | **spec/factory** | テスト側を先に更新。定義変更前なので一時的に失敗を許容 |
| 2 | **定義変更** (association, delegate等) | Step 1のテストがここで通るようになる |
| 3 | **モデル層** | ビジネスロジックの参照を更新 |
| 4 | **コントローラー/サービス/フォーム** | アプリケーション層 |
| 5 | **GraphQL/シリアライザー** | API層（外部キー名の維持に注意） |
| 6 | **ジョブ/バッチ** | バックグラウンド処理 |
| 7 | **最終検証 + 自動生成ファイル** | 網羅grep + `st generate` 等 |

※レイヤーに該当するファイルが少ない場合はコミットを統合してよい。

### 各ステップの実行フロー

各コミット単位で以下を実行する:

```
1. 修正: 対象ファイルを編集
2. テスト: 修正したファイルに対応するspecを実行
   - bin/rspec <対応するspecファイル>
3. format: rubocop等でコードフォーマット
   - bundle exec rubocop <修正ファイル> --autocorrect
4. review: 変更内容の確認
   - git diff で変更内容を確認
   - rename不要リストに含まれるパターンを誤って変更していないか確認
5. commit: 適切なメッセージでコミット
```

### 出力フォーマット

```markdown
## Rename Plan: old_name → new_name

### 統計
- 全出現: N箇所 (M ファイル)
- rename必要: X箇所 (Y ファイル)
- rename不要: Z箇所 (確認済み)

### Step 1: spec/factory の rename
**対象ファイル:**
| # | ファイル | 行 | パターン | 変更内容 |
|---|---------|-----|---------|---------|
| 1 | spec/factories/foo.rb | 10 | setter | `old_name { ... }` → `new_name { ... }` |

**テスト:** (定義変更前のため一時的に失敗を許容)
**format:** `bundle exec rubocop <files> --autocorrect`
**commit:** `spec/factory: rename old_name to new_name`

### Step 2: 定義変更
**対象ファイル:**
| # | ファイル | 行 | パターン | 変更内容 |
|---|---------|-----|---------|---------|
| 1 | app/models/foo.rb | 42 | association | `has_one :old_name` → `has_one :new_name` |

**テスト:** `bin/rspec spec/models/foo_spec.rb`
**format:** `bundle exec rubocop <files> --autocorrect`
**commit:** `models: rename has_one old_name to new_name`

### Step N: ...
(以下同様にレイヤーごとに記述)

### Final Step: 最終検証
**検証コマンド:**
\`\`\`bash
grep -rn 'old_name' app/ spec/ config/ --include='*.rb' --include='*.yml'
\`\`\`
**突合:** 上記の結果が「rename不要」リストと完全に一致することを確認
**自動生成:** `st generate` 等があれば実行
**commit:** (変更があれば) `regenerate: auto-generated files`

### rename不要 (確認済み)
| ファイル | 行 | 理由 |
|---------|-----|------|
| path/to/file.rb | 5 | belongs_to (モデル名は不変) |
```

## メインエージェントへの指示

このスキルは `context: fork` で実行される。プランを受け取ったメインエージェントは以下を行うこと:

1. **TaskCreate で各ステップをタスク登録する** — プランの各 Step をタスクとして登録し、実行中に進捗を追跡する
2. **各タスクの実行時に TaskUpdate で状態を更新する** — `in_progress` → `completed`
3. **セッションをまたぐ場合は TaskList で未完了タスクを確認する**

```
例:
TaskCreate: "Step 1: spec/factory の rename (5ファイル)"
TaskCreate: "Step 2: association定義変更"
TaskCreate: "Step 3: モデル層の rename (7ファイル)"
...
TaskCreate: "Final: 最終検証 (網羅grep + 突合)"
```

これにより、途中で中断しても未完了ステップを正確に把握できる。

## 重要な原則

1. **全件収集 → 除外方式**: 「必要なものを探す」ではなく「全件出して不要を除外する」
2. **setter を忘れない**: `has_one`/`has_many` は getter だけでなく setter (`name=`) も生成する。`create(:factory, name: ...)` はsetterを使う
3. **同一ファイル内の他の参照**: 1行見つけたらファイル全体を確認する
4. **最終検証は必須**: rename完了後の網羅grepをプランに含める
5. **各ステップでテスト**: コミット単位でテストを回し、早期に問題を検出する
