umask 022

# .zshrc は dotfiles へのリンクなので、リンク先から dotfiles 側のディレクトリを求める
zsh_config_dir=${${(%):-%x}:A:h}

# 入れ子のシェルで PATH に同じ項目が増えないようにする
typeset -U path fpath

# $+commands は PATH の全フォルダを読むので、WSL では Windows 側のフォルダの分だけ起動が遅くなる
has-command() {
  whence -p $1 >/dev/null
}

# ==================================================
# PATH・環境変数
# ==================================================
# Homebrew で入れたコマンドを、この後の判定で見つけられるよう先に PATH に足す
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv zsh)"
fi

# Windows 側の pyenv-win が PATH に入っていると Windows の python が動いてしまうので外す
path=(${path:#*pyenv-win*})

if has-command mise; then
  eval "$(mise activate zsh)"
fi

path=($HOME/.local/bin $HOME/dotfiles/bin $path)

export XDG_CONFIG_HOME=$HOME/.config
export XDG_CACHE_HOME=$HOME/.cache
export USER_ID=$(id -u)
export GROUP_ID=$(id -g)
export COLORTERM=${COLORTERM:-truecolor}

if has-command nvim; then
  export EDITOR=nvim
elif has-command vim; then
  export EDITOR=vim
fi

if has-command direnv; then
  eval "$(direnv hook zsh)"
fi

# ==================================================
# 履歴
# ==================================================
HISTFILE=$HOME/.zsh_history
HISTSIZE=100000
SAVEHIST=100000
setopt extended_history
setopt share_history
setopt hist_ignore_all_dups
setopt hist_ignore_space
setopt hist_reduce_blanks

# ==================================================
# 補完
# ==================================================
# dircolors は GNU coreutils のコマンドで、macOS の BSD 版 ls は LS_COLORS を読まない
if has-command dircolors; then
  eval "$(dircolors -b $HOME/dotfiles/config/dircolors)"
fi

fpath=($zsh_config_dir/completions $fpath)
mkdir -p $XDG_CACHE_HOME/zsh
autoload -Uz compinit
compinit -d $XDG_CACHE_HOME/zsh/zcompdump

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS}
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{244}%d%f'

# ==================================================
# 操作
# ==================================================
setopt auto_cd
setopt interactive_comments
setopt no_beep

# EDITOR が nvim だと zsh は vi のキー割り当てを選ぶので、明示する
bindkey -e

# Ctrl+W や Ctrl+左右 がパスの区切りで止まるようにする
WORDCHARS=${WORDCHARS//\/}
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# 上下キーで、入力済みの文字から始まる履歴だけをたどる
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
for key in '^[[A' '^[OA'; do bindkey $key up-line-or-beginning-search; done
for key in '^[[B' '^[OB'; do bindkey $key down-line-or-beginning-search; done
unset key

# Ctrl+D で入力候補を確定する。空の行で押したときに zsh が終了しないよう ignore_eof も要る
setopt ignore_eof
bindkey '^D' autosuggest-accept

# 貼り付けた文字列の末尾の改行を消し、2行目ができないようにする
bracketed-paste-trim() {
  local pasted
  zle .bracketed-paste pasted
  while [[ $pasted == *[$'\r\n'] ]]; do
    pasted=${pasted%?}
  done
  LBUFFER+=$pasted
}
zle -N bracketed-paste bracketed-paste-trim

# ==================================================
# エイリアス・関数
# ==================================================
if [[ $OSTYPE == darwin* ]]; then
  alias ls='ls -GF'
else
  alias ls='ls --color=auto -F'
fi
alias ll='ls -lh'
alias la='ls -lAh'
alias grep='grep --color=auto'

# ディレクトリを移動したら中身を表示する。$(cd ... && pwd) のような使い方では出力に混ざるので表示しない
list-after-cd() {
  if [[ -o interactive && -t 1 ]] && (( ZSH_SUBSHELL == 0 )); then
    ls
  fi
}

# ターミナルのタブに今のディレクトリを表示する
set-terminal-title() {
  print -Pn '\e]0;%~\a'
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd list-after-cd
add-zsh-hook precmd set-terminal-title

# 履歴を検索する
hisgre() {
  fc -l 1 | grep "$@"
}

# リポジトリのルートに移動する (サブモジュールの中では親のリポジトリ)
reporoot() {
  local root
  root=$(git rev-parse --show-superproject-working-tree 2>/dev/null)
  if [[ -z $root ]]; then
    root=$(git rev-parse --show-toplevel) || return
  fi
  cd $root
}

# ==================================================
# ssh-agent
# ==================================================
# 鍵の種類は ed25519 と RSA のどちらでもよいので、あるものを全部登録する
ssh_keys=($HOME/.ssh/id_ed25519(N) $HOME/.ssh/id_rsa(N))

# macOS は OS が起動した ssh-agent を使い、パスフレーズはキーチェーンに覚えさせる (README の macOS の手順)
if [[ $OSTYPE != darwin* ]] && (( $#ssh_keys )) && has-command ssh-agent; then
  # 引き継いだ環境変数が、もう動いていない ssh-agent を指していることがあるので、つながるかどうかで判断する
  # ssh-add -l の終了ステータスは、2 が ssh-agent につながらない、1 が登録された鍵がないことを表す
  ssh-add -l &>/dev/null
  if [[ $? == 2 || -z $SSH_AGENT_PID ]]; then
    # ソケットの場所を固定し、あとから開いたシェルでも同じ ssh-agent を使う
    export SSH_AUTH_SOCK=$HOME/.ssh/agent.sock
    unset SSH_AGENT_PID
    ssh-add -l &>/dev/null
    if [[ $? == 2 ]]; then
      rm -f $SSH_AUTH_SOCK
      eval "$(ssh-agent -s -a $SSH_AUTH_SOCK)" >/dev/null
    fi
  fi
  ssh-add -l &>/dev/null || ssh-add $ssh_keys &>/dev/null
fi
unset ssh_keys

# ==================================================
# プロンプト・プラグイン
# ==================================================
if has-command starship; then
  eval "$(starship init zsh)"
  # SSH 接続中は改行してから入力させる
  if [[ -n $SSH_CLIENT ]]; then
    PROMPT+=$'\n%# '
  fi
fi

# PC ごとの設定 (リポジトリには入れない)
if [[ -f $HOME/.env.zsh ]]; then
  source $HOME/.env.zsh
fi

# zsh-syntax-highlighting は、ほかの設定がキー操作を足し終えた最後に読み込む必要がある
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  for plugin_dir in /usr/share /opt/homebrew/share; do
    if [[ -f $plugin_dir/$plugin/$plugin.zsh ]]; then
      source $plugin_dir/$plugin/$plugin.zsh
      break
    fi
  done
done
unset plugin plugin_dir zsh_config_dir
unset -f has-command
