#!/usr/bin/env bash
# PreToolUse (Bash) のフック。git commit の前に、保護ブランチへの直接コミットと .env のコミットを止める
set -u

input=$(cat)
command=$(jq -r '.tool_input.command // ""' <<<"$input")
cwd=$(jq -r '.cwd // ""' <<<"$input")

grep -Eq '(^|[^[:alnum:]_-])git[[:space:]]+commit([[:space:]]|$)' <<<"$command" || exit 0
cd "$cwd" 2>/dev/null || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

deny() {
    jq -n --arg reason "$1" '{
        hookSpecificOutput: {
            hookEventName: "PreToolUse",
            permissionDecision: "deny",
            permissionDecisionReason: $reason
        }
    }'
    exit 0
}

branch=$(git symbolic-ref --short -q HEAD)
case "$branch" in
    main | master | develop)
        # develop を使わない運用のリポジトリ (dotfiles など) では main への直接コミットを許す
        if git show-ref --verify --quiet refs/heads/develop ||
            git show-ref --verify --quiet refs/remotes/origin/develop; then
            deny "$branch へ直接コミットしようとしている。develop から作業ブランチを切ってからコミットする。バックマージの衝突の解決などで意図して $branch にコミットするときは、ユーザーに手動でのコミットを頼む"
        fi
        ;;
esac

env_files=$(git diff --cached --name-only --diff-filter=d |
    grep -E '(^|/)\.env(\.[^/]+)?$' |
    grep -Ev '\.env\.(example|sample|template)$')
if [ -n "$env_files" ]; then
    deny "秘匿情報の入る .env がステージされている: $(paste -sd ' ' - <<<"$env_files")。git restore --staged で外し、.gitignore に入れる。値を空にした .env.example をコミットする"
fi

exit 0
