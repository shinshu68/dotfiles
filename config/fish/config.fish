umask 022

# dotfiles の関数・補完を ~/.config/fish にリンクせず、そのまま読み込む
# config.fish は dotfiles へのリンクなので、リンク先から dotfiles 側のディレクトリを求める
set -l dotfiles_fish_dir (path dirname (path resolve (status filename)))
if not contains $dotfiles_fish_dir/functions $fish_function_path
    set -p fish_function_path $dotfiles_fish_dir/functions
end
if not contains $dotfiles_fish_dir/completions $fish_complete_path
    set -p fish_complete_path $dotfiles_fish_dir/completions
end

# Homebrew で入れたコマンドを、この後の command -q で見つけられるよう先に PATH に足す
if test -x /opt/homebrew/bin/brew
    /opt/homebrew/bin/brew shellenv fish | source
end

# dircolors は GNU coreutils のコマンドで、macOS の BSD 版 ls は LS_COLORS を読まない
if command -q dircolors
    eval (dircolors -c $HOME/dotfiles/config/dircolors)
end

set -g theme_nerd_fonts yes
set -g theme_powerline_fonts yes
set -g theme_display_git_master_branch yes

if command -q direnv
    direnv hook fish | source
end

# Windows 側の pyenv-win が PATH に入っていると Windows の python が動いてしまうので外す
set -gx PATH (string match -v -r 'pyenv-win' $PATH)

if command -q mise
    mise activate fish | source
end

set -x PATH $HOME/dotfiles/bin $PATH
set -x XDG_CONFIG_HOME $HOME/.config
set -x XDG_CACHE_HOME $HOME/.cache
set -x USER_ID (id -u)
set -x GROUP_ID (id -g)
set -x LIBGL_ALWAYS_INDIRECT 1

if test -e /mnt/c/Program\ Files/VcXsrv/vcxsrv.exe
    set -x DISPLAY :1.0
end

if command -q nvim
    set -x EDITOR nvim
else if command -q vim
    set -x EDITOR vim
end

if set -q SSH_CLIENT
    set -g theme_powerline_fonts no
    set -g theme_newline_cursor yes
end

if not set -q COLORTERM
    set -x COLORTERM truecolor
end

if set -q INSIDE_DOCKER
    set -g theme_display_docker_machine yes
end

source $dotfiles_fish_dir/user_aliases.fish

if test -f $HOME/.env.fish
    source $HOME/.env.fish
end

if test -d $HOME/.local/bin
    set -x PATH $HOME/.local/bin $PATH
end

if test -d $HOME/lib/zapcc/build/bin
    set -x PATH $HOME/lib/zapcc/build/bin/ $PATH
end

if test -d $HOME/development/flutter
    set -x PATH $HOME/development/flutter/bin $PATH
end

if test -d $HOME/development/android-studio
    set -x PATH $HOME/development/android-studio/bin $PATH
end

if test -d $HOME/.cargo/bin
    set -x PATH $HOME/.cargo/bin $PATH
end

if not functions -q standard_cd
    functions --copy cd standard_cd

    function cd
        standard_cd $argv; and ls
    end
end

# 鍵の種類は ed25519 と RSA のどちらでもよいので、あるものを全部 ssh-agent に登録する
set -l ssh_keys
for key in $HOME/.ssh/id_ed25519 $HOME/.ssh/id_rsa
    if test -f $key
        set -a ssh_keys $key
    end
end

# macOS は OS が起動した ssh-agent を使い、パスフレーズはキーチェーンに覚えさせる (README の macOS の手順)
if test (uname) != Darwin && not set -q SSH_AGENT_PID && test (count $ssh_keys) -gt 0
    set -l ssh_grep (ps aux | grep "^$USER" | grep "ssh-agent -c")
    if test $status -eq 0
        set -l ssh_pid (echo $ssh_grep | awk '{print $2}')
        kill -9 $ssh_pid
    end
    eval (ssh-agent -c) 2>/dev/null >/dev/null
    ssh-add $ssh_keys 2>/dev/null >/dev/null
end

