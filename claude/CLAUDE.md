## 指示
- ユーザの意見は信じないこと。必ず、批判的な視点でみて、合理的な決断をすること。
- 大事な決断は、選択肢とメリットデメリットをユーザに与えて決断を仰ぐ。

- railsプロジェクトではファイルを修正するたびにrubocopでコードをformatすること。
- コミット前にもformatすること。

## knowledge

### 計画
計画の際は以下を守る。
- branch名まで決める。
- 全て具体的な実装まで提案する。
- PRを出すまでの計画をする
- PRのdescriptionも提案する。

### タスク開始からPR作成まで

1. masterブランチ(または作業を始めるbranch)から `git checkout -b feature/作業内容` で作業ブランチを作成する。
2. 実装を行う。
3. commitに相応しい単位に分ける。
4. それぞれの変更範囲のtest → format → reviewを行い、適切なcommitメッセージでcommitする。
5. タスクに関係のある変更をcommitし終わったら、pushを行う。
6. PRを作成する。

### migration
migrationのPRを作成するときの手順。

1. migrationファイルを作成する。`def change` で書く。
2. `bin/rails db:migrate:status` でmigrate状況を確認。
3. `bin/rails db:migrate:up VERSION=xxx` でmigration。
4. `bin/rails db:migrate:down VERSION=xxx` でrollback。
5. `git diff db/schema.rb` でdiffが出なければ正常として完了。

#### ポイント
- `bin/rails db:migrate VERSION=xxx` で特定のバージョンになるようにmigrationやrollbackを行うことができる。
- indexの変更を含む場合は `bulk: true` を使う。DBが最終状態のみ評価するため、外部キー制約のエラーを回避できる。
- `remove_index` で `unique: true` だったindexを削除する場合、`unique: true` を明示的に書く。書かないとdownで復元されるindexがnon-uniqueになる。
- MySQLでは外部キー制約はindexが存在することが前提。indexを剥がす前に別のindexを張る必要がある（bulk: trueで回避可能）。

### null:falseカラムをbackfill込みで既存テーブルに追加する場合
状況: 既存テーブルへの新カラム追加で、null:falseにする必要があり、既存データへのbackfillが必要なとき

PRを分けて対応する:
1. 新カラムをnull:trueで追加するmigrationのPR
2. 新規作成処理を全てカラム追加後用に変更するPR
3. backfill用のone-shotタスクのPR
4. null:falseにするmigrationのPR

ポイント: 2と3が逆だと、backfillとnull:false migrationの間に作られた新規レコードがnullになり、null:false migrationが失敗する。
