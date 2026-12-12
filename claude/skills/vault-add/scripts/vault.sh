#!/usr/bin/env bash
# 知見 vault の準備と公開をする。push の形を固定し、確認なしで実行してよいコマンドをこのスクリプトだけに限る
# 使い方:
#   vault.sh start                                       最新にして、場所・規約・索引・ノートの一覧を出す
#   vault.sh publish <タイトル> <本文> <ノート名>...     確かめてから、ノートと索引をコミットして push する
set -uo pipefail
export LC_ALL=C.UTF-8

max_chars=3000

die() {
    echo "ERROR: $*" >&2
    exit 1
}

case "$(uname -s)" in
    MINGW* | MSYS*) profile=$(cygpath -u "$USERPROFILE") ;;
    *) profile=$(wslpath -u "$(cmd.exe /c 'echo %USERPROFILE%' 2>/dev/null | tr -d '\r')") ;;
esac
vault="$profile/Documents/knowledge-vault"
cd "$vault" 2>/dev/null || die "vault が見つからない: $vault"
[ "$(git.exe branch --show-current | tr -d '\r')" = main ] || die "vault のブランチが main ではない"

start() {
    git.exe pull --quiet --ff-only || die "vault を最新にできない"
    echo "場所: $vault"
    git.exe status --short
    echo "===== README.md"
    cat README.md
    echo "===== INDEX.md"
    cat INDEX.md
    echo "===== knowledge/"
    ls knowledge
}

check_note() {
    local file=$1 name
    name=$(basename "$file" .md)
    [ -f "$file" ] || die "ノートがない: $file"
    grep -q "^updated: $(date +%F)" "$file" || die "updated が今日の日付ではない: $file"
    grep -qF "[[$name]]" INDEX.md || die "INDEX.md に載っていない: $name"
}

check_content() {
    local file=$1 chars user
    chars=$(wc -m <"$file")
    [ "$chars" -le "$max_chars" ] || die "$file が $chars 字で、上限の $max_chars 字を超えている"
    for user in "$(basename "$profile")" "$(id -un)"; do
        ! grep -niF "$user" "$file" || die "ユーザー名が書かれている: $file"
    done
}

publish() {
    [ $# -ge 3 ] || die "使い方: vault.sh publish <タイトル> <本文> <ノート名>..."
    local title=$1 body=$2 name files=(INDEX.md)
    shift 2

    git.exe diff --cached --quiet || die "先にステージされている変更がある"
    for name in "$@"; do
        [[ $name != */* ]] || die "ノート名だけを渡す: $name"
        check_note "knowledge/$name.md"
        files+=("knowledge/$name.md")
    done
    for name in "${files[@]}"; do
        check_content "$name"
    done

    git.exe add -- "${files[@]}" || die "ステージできない"
    # 変更がないのは、コミットまで済んで push に失敗したあとの再実行
    if ! git.exe diff --cached --quiet; then
        git.exe commit --quiet -m "$title" -m "$body" || die "コミットできない"
    fi
    git.exe push --quiet origin main || die "push できない。コミットは済んでいるので、原因を直してから同じコマンドで再実行する"
    git.exe log -1 --stat --format='%h %s'
    git.exe status --short --branch
}

case "${1:-}" in
    start) start ;;
    publish) shift; publish "$@" ;;
    *) die "使い方: vault.sh start | publish <タイトル> <本文> <ノート名>..." ;;
esac
