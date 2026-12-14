#!/bin/sh
dir=$1
dim=$2
fg=$3
line=$4

cell() {
    [ -n "$2" ] || return 0
    printf '#[fg=%s]%s #[fg=%s]%s #[fg=%s]│ ' "$dim" "$1" "$fg" "$2" "$line"
}

case $dir in
    "$HOME") path="~" ;;
    "$HOME"/*) path="~${dir#"$HOME"}" ;;
    *) path=$dir ;;
esac

title=$(playerctl metadata title 2>/dev/null | cut -c1-36)
branch=$(git -C "$dir" branch --show-current 2>/dev/null)
changes=""
if [ -n "$branch" ]; then
    n=$(git -C "$dir" status --porcelain 2>/dev/null | wc -l)
    [ "$n" -gt 0 ] && changes="±$n"
fi

cell PLAY "$title"
cell DIR "$path"
cell GIT "$branch"
cell DIFF "$changes"
