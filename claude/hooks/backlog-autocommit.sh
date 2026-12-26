#!/usr/bin/env bash
# Stop のフック。バックログ (~/.claude/backlog-data) に変更があれば、元に戻せるように自動でコミットする
# 使い方: backlog-autocommit.sh [バックログのフォルダ (WSL 側のパス。主にテスト用)]
set -u

# Windows の git は WSL 側のフォルダを所有者の不一致で拒むため、WSL の中で実行し直す
case "$(uname -s)" in
    MINGW* | MSYS*)
        command -v wsl.exe >/dev/null || exit 0
        export MSYS_NO_PATHCONV=1
        exec wsl.exe -e bash -s -- "$@" <"${BASH_SOURCE[0]}"
        ;;
esac

warn() {
    printf '{"systemMessage": "バックログの自動コミット: %s"}\n' "$1"
    exit 0
}

dir="${1:-$HOME/.claude/backlog-data}"
[ -d "$dir" ] || exit 0
cd "$dir" || warn "フォルダを開けない"
# 親のフォルダのリポジトリにコミットしないよう、直下の .git を確かめる
[ -d .git ] || warn "git 管理になっていない。ansible の claude ロールを実行する"

# 複数のセッションが同時に終わったときに、index.lock の取り合いで失敗しないようにする (macOS には flock がない)
if command -v flock >/dev/null; then
    exec 9>.git/autocommit.lock
    flock -w 5 9 || warn "ほかのコミットが終わらない"
fi

git add -A 2>/dev/null || warn "ステージできない"
git diff --cached --quiet && exit 0

files=$(git -c core.quotePath=false diff --cached --name-only | paste -sd ' ' -)
git commit --quiet -m "$(date '+%Y-%m-%d %H:%M') $files" >/dev/null 2>&1 || warn "コミットできない"
exit 0
