---
name: cascade-merge
description: "stacked branches を master/main から順にカスケード merge して最新化する。現在のブランチが属するチェーンを GitHub PR の base branch 関係から自動検出し、順番に merge + push する。"
disable-model-invocation: true
allowed-tools:
  - Bash
  - AskUserQuestion
  - mcp__github__list_pull_requests
  - mcp__github__get_pull_request
---

# Cascade Merge

stacked branches を master/main からカスケード merge して最新化する。

## 手順

### 1. リポジトリ情報取得

以下を Bash で取得する:

- `git remote get-url origin` から owner/repo を特定（`git@github.com:owner/repo.git` or `https://github.com/owner/repo.git` 形式をパース）
- `git branch --show-current` で現在のブランチを取得
- デフォルトブランチを特定: `git symbolic-ref refs/remotes/origin/HEAD | sed 's@^refs/remotes/origin/@@'`

### 2. チェーン検出

GitHub API でオープン PR 一覧を取得し、base branch の関係からチェーンを構築する。

1. `mcp__github__list_pull_requests` で全オープン PR を取得（state: "open"）
2. 各 PR の `head.ref`（head branch）→ `base.ref`（base branch）のマッピングを作成
3. 現在のブランチから base 方向に辿って root（master/main）まで遡る
4. root から head 方向に辿って末端まで展開（分岐がある場合は AskUserQuestion でどのチェーンか選択させる）
5. チェーン全体を順序付きリストとして構築: `default_branch → branch1 → branch2 → ... → branchN`

**注意**: 現在のブランチがチェーンの途中にある場合もある。必ず root から末端まで全体を検出すること。

### 3. ユーザー確認

検出したチェーンを表示し、AskUserQuestion で実行確認を取る。以下のような形式で表示:

```
検出したブランチチェーン:
  master
  <- branch1 (PR #123)
  <- branch2 (PR #456)
  <- branch3 (PR #789)

master の最新を branch1 -> branch2 -> branch3 の順に merge + push します。
```

### 4. カスケード merge 実行

Bash で以下を順番に実行する:

```bash
git fetch origin
git checkout <default_branch> && git pull origin <default_branch>
```

その後、チェーンの各ブランチに対して順番に:

```bash
git checkout <branchN>
git pull origin <branchN>
git merge <branchN-1>  # 最初のブランチは default_branch を merge
```

- merge が成功したら `git push origin <branchN>`
- **コンフリクト発生時**: `git merge --abort` せず停止する。ユーザーに状況を伝え、手動解決を依頼する。解決後に残りのブランチの merge を続行するか AskUserQuestion で確認する。

### 5. 完了報告

全ブランチの merge 結果をサマリ表示する:
- 成功したブランチ一覧
- コンフリクトが発生したブランチ（あれば）
- 最後に元のブランチに `git checkout` で戻る
