#!/usr/bin/env bash
# PostToolUse (Edit・Write・MultiEdit) のフック。新しく書いた全角の括弧 （） を Claude に知らせて直させる
set -u

input=$(cat)

count_parens() {
    grep -oF -e '（' -e '）' | wc -l
}

# Edit の new_string には変更しない前後の行も入るため、old_string との差で新しく増えた分だけを数える
added=$(jq -r '[.tool_input.content?, .tool_input.new_string?, (.tool_input.edits[]?.new_string)] | map(select(. != null)) | join("\n")' <<<"$input" | count_parens)
removed=$(jq -r '[.tool_input.old_string?, (.tool_input.edits[]?.old_string)] | map(select(. != null)) | join("\n")' <<<"$input" | count_parens)

if [ "$added" -gt "$removed" ]; then
    file=$(jq -r '.tool_input.file_path // ""' <<<"$input")
    jq -n --arg reason "全角の括弧 （） を書いた: ${file}。半角の () に直す (前後が日本語なら必要に応じて半角スペースを入れる)。引用した既存の文章や、日本語の文章を扱うテストデータのように、意図して全角を使う場合はそのままでよい" \
        '{decision: "block", reason: $reason}'
fi

exit 0
