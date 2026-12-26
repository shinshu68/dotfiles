# skill-push の補完: dotfiles にあるスキル名を候補に出す
complete -c skill-push -f -a '(skill-push --list 2>/dev/null)'
complete -c skill-push -s h -l help -d '使い方とスキル一覧を表示'
