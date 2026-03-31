#!/bin/bash
FILE=$(jq -r '.tool_input.file_path')

[[ "$FILE" == *.rb ]] || exit 0

rubocop -a "$FILE"
