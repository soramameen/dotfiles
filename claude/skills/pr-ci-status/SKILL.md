---
name: pr-ci-status
description: GitHub上の自分のopen PRのCI status、コンフリクト、レビュー状況を一覧表示する。「PRの状況」「CIの確認」等で使用する。
argument-hint: "[github-username] [repo-owner/repo-name]"
allowed-tools:
  - mcp__github__search_issues
  - mcp__playwright__browser_navigate
  - mcp__playwright__browser_wait_for
  - mcp__playwright__browser_evaluate
---

# pr-ci-status - PR CI Status チェッカー

自分のopen PRのCI status、コンフリクト有無、レビュー状況をPlaywrightで取得し一覧表示する。

## 引数

- `$0`: GitHubユーザー名（省略時はユーザーに質問）
- `$1`: リポジトリ（`owner/repo` 形式、省略時は現在のリポジトリを `!git remote get-url origin` から推定）

現在のリポジトリ: `!git remote get-url origin`

## 実行手順

### Step 1: PR一覧の取得

`mcp__github__search_issues` で対象ユーザーのopen PRを取得する:

```
q: "type:pr author:<username> repo:<owner/repo> state:open"
sort: updated
order: desc
per_page: 20
```

PRが0件なら「open PRはありません」と報告して終了。

### Step 2: 各PRのCI status取得

各PRについて以下の3ステップを**順次実行**する:

1. **`browser_navigate`**: PR URLへ遷移
2. **`browser_wait_for`**: `textGone: "Loading merge status"` でCI読み込み完了を待つ
3. **`browser_evaluate`**: 以下のJSでステータスを抽出

```javascript
() => {
  const t = document.body.innerText;
  return {
    ci: t.match(/All checks have passed/) ? 'passed'
      : t.match(/Some checks were not successful/) ? 'failed'
      : t.match(/checks awaiting/) ? 'blocked'
      : t.match(/in progress/) ? 'running'
      : 'unknown',
    checks: (t.match(/(\d+ skipped, \d+ successful)/)||[])[1]
      || (t.match(/(\d+ successful checks?)/)||[])[1]
      || null,
    conflict: /has conflicts/.test(t),
    conflictFiles: (() => {
      const m = t.match(/Conflicting files[\s\S]*?([\w/.]+(?:\.[\w]+))/g);
      return m || [];
    })(),
    review: t.match(/(\d+) approving review/) ? 'approved'
      : t.match(/Changes requested/) ? 'changes_requested'
      : t.match(/Review required/) ? 'review_required'
      : t.match(/Review requested/) ? 'review_requested'
      : 'none'
  };
}
```

**注意**: GitHubにログインしていない場合は404になる。その場合はユーザーにログインを促す。

### Step 3: 結果の一覧表示

以下のMarkdownテーブル形式で出力する:

```
| # | PR | タイトル | CI | コンフリクト | レビュー |
|---|-----|---------|-----|------------|---------|
| 1 | #XXXX | タイトル | passed/failed/running/blocked | なし/あり(ファイル名) | approved/requested/required |
```

CIステータスに応じた表示:
- `passed` → そのまま表示
- `failed` → **failed** (太字で警告)
- `running` → running...
- `blocked` → blocked (conflict)
- `unknown` → ?

最後に簡潔なサマリを付ける（例: 「7件中6件CI green、#27328にコンフリクトあり」）
