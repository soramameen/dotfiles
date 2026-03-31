---
name: verify-migration
description: 新規migrationのup/down実行とschema差分を検証する
allowed-tools: Bash(bin/rails:*), Bash(bundle exec:*), Bash(git:*), Bash(diff:*), Bash(cat:*), Bash(cp:*), Bash(rm:*), Read, Glob, Grep
---

# Migration Up/Down 検証スキル

新規または変更されたRails migrationファイルが正しくup/downできるか、またrollback後にschemaが元に戻るかを検証する。

## 手順

### 1. 対象migrationの特定

ユーザーがVERSIONを指定した場合はそれを使う。指定がない場合は git diff から自動検出する:

```bash
git diff --name-only --diff-filter=A HEAD~1 -- db/migrate/
```

差分がない場合は master との比較も試す:

```bash
git diff --name-only --diff-filter=A master -- db/migrate/
```

対象ファイルが見つからない場合はユーザーに確認する。

### 2. schema形式の判定

`db/schema.rb` が存在すればそれを使う。なければ `db/structure.sql` を使う。

### 3. 事前状態の保存

```bash
cp db/schema.rb /tmp/schema_before_verify.rb
```

### 4. migrate up (RAILS_ENV=test)

```bash
bin/rails db:migrate RAILS_ENV=test
```

失敗した場合: エラー内容を報告し、schemaを復元して終了。

### 5. migrate down (rollback)

対象migrationの数だけrollbackする:

```bash
bin/rails db:rollback STEP=N RAILS_ENV=test
```

N = 対象migrationファイルの数

失敗した場合: downメソッド(またはchange の逆操作)に問題がある旨を報告。

### 6. schema差分検証

```bash
diff /tmp/schema_before_verify.rb db/schema.rb
```

- 差分なし → down が正しく元に戻している
- 差分あり → down が不完全。差分を表示して警告

### 7. 再migrate up (復元)

```bash
bin/rails db:migrate RAILS_ENV=test
```

### 8. クリーンアップ

```bash
rm -f /tmp/schema_before_verify.rb
```

### 9. 結果レポート

以下の形式で報告:

```
## Migration検証結果

| ステップ | 結果 |
|---------|------|
| 対象migration | (ファイル一覧) |
| migrate up | OK / NG |
| rollback (down) | OK / NG |
| schema差分 | なし / あり (詳細) |
| 再migrate up | OK / NG |
```

差分がある場合は具体的な差分内容も表示する。
