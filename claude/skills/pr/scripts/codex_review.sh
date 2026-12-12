#!/usr/bin/env bash
# codex review を、リポジトリに書き込めない sandbox で動かす
# 使い方: codex_review.sh <effort> [codex review の引数...]  (引数に - を渡すと、指示文を標準入力から読む)
set -uo pipefail

effort=$1
shift
opts=(-c "model_reasoning_effort=$effort" -c approval_policy=never)

case "$(uname -s)" in
    MINGW* | MSYS*)
        # sandbox_mode=read-only にしない: 一時フォルダに書けないと PowerShell が ConstrainedLanguage モードになり、
        # 出力を UTF-8 にできず日本語が化ける (https://github.com/openai/codex/issues/23044)
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        win_tmp=$(cygpath -m "$tmp")
        opts+=(
            -c "permissions.review={extends=\":read-only\", filesystem={\"$win_tmp\"=\"write\"}}"
            -c 'default_permissions="review"'
            -c "shell_environment_policy.set.TEMP=\"$win_tmp\""
            -c "shell_environment_policy.set.TMP=\"$win_tmp\""
        )
        # Git Bash が引数の中のパスを書き換えるのを止める
        export MSYS_NO_PATHCONV=1
        ;;
    *)
        opts+=(-c sandbox_mode=read-only)
        ;;
esac

codex review "${opts[@]}" "$@"
