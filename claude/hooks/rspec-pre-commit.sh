#!/bin/bash
INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command')

# git commit コマンドのみ対象
echo "$COMMAND" | grep -qE '(^|&&\s*)git commit' || exit 0

# spec/ ディレクトリがなければスキップ
[[ -d "spec" ]] || exit 0

# ステージされた .rb ファイルを取得
STAGED_FILES=$(git diff --staged --name-only --diff-filter=ACM | grep '\.rb$')

[[ -n "$STAGED_FILES" ]] || exit 0

# 対応する spec ファイルを推定
SPEC_FILES=()
while IFS= read -r FILE; do
  # spec ファイル自身はそのまま追加
  if [[ "$FILE" == *_spec.rb ]]; then
    [[ -f "$FILE" ]] && SPEC_FILES+=("$FILE")
    continue
  fi

  # app/xxx/yyy.rb -> spec/xxx/yyy_spec.rb
  # lib/xxx/yyy.rb -> spec/lib/xxx/yyy_spec.rb
  SPEC_PATH=$(echo "$FILE" | sed 's|^app/|spec/|; s|\.rb$|_spec.rb|')
  [[ -f "$SPEC_PATH" ]] && SPEC_FILES+=("$SPEC_PATH")
done <<< "$STAGED_FILES"

# 対応する spec がなければスキップ
if [ ${#SPEC_FILES[@]} -eq 0 ]; then
  exit 0
fi

echo "Running RSpec for changed files: ${SPEC_FILES[*]}" >&2
bundle exec rspec "${SPEC_FILES[@]}"

if [ $? -ne 0 ]; then
  echo "RSpec failed. Fix failing tests before committing." >&2
  exit 2
fi
