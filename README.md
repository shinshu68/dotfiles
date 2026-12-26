# dotfiles
shinshu68's dotfiles

WSL2 の Ubuntu 24.04 とその Windows 側の環境、Apple Silicon の macOS 向けです。Windows 側は winget configure、WSL 側と macOS は ansible でセットアップします。

## Install
Windows の PC では Windows 側 → WSL 側の順に、Mac では macOS の手順だけを実行します。どれも何度実行しても、終わっている手順は飛ばします。

### 1. Windows 側
PowerShell で実行します。

```powershell
iex ((New-Object System.Net.WebClient).DownloadString('https://shinshu68.github.io/dotfiles/install.ps1'))
```

install.ps1 は次の順に実行します。

1. 私用の PC かどうかを聞く (初回だけ。答えは `%USERPROFILE%\.dotfiles-windows.json` に保存します)
2. `windows/base.dsc.yaml` を winget configure で適用する (開発者モードの有効化と、会社・私用の両方で使うアプリのインストール。UAC の確認が1回出ます)
3. 私用の PC なら `windows/personal.dsc.yaml` も適用する
4. PowerShell 7 の MSI 版を GitHub の Releases からインストールする (UAC の確認が出ます。入れたあとは Microsoft Update で更新されます)
5. [Cica](https://github.com/miiton/Cica) フォントをユーザー用フォントとしてインストールする
6. 私用の PC なら [ImeCenterView](https://github.com/shinshu68/ImeCenterView) をビルドして、スタートアップに登録し、起動する
7. 私用の PC なら Claude Code を公式のインストーラーで入れ、`%USERPROFILE%\.local\bin` をユーザーの PATH に足す (Orca などのアプリから呼ぶため。入れたあとは Claude Code が自分で更新します)
8. Ubuntu が入っていなければ、WSL と Ubuntu-24.04 をインストールする
9. 次にやることを表示する

WSL を新しく入れたときは、必要なら Windows を再起動し、スタートメニューから Ubuntu 24.04 を起動して Linux のユーザーを作ってから、WSL 側の手順に進みます。

事前に必要なのは、Windows で winget が使えること (Microsoft Store の「アプリ インストーラー」) だけです。

### 2. WSL 側
Ubuntu で実行します。

```shell
bash -c "$(curl -fsSL https://shinshu68.github.io/dotfiles/install)"
```

install スクリプトは次の順に実行します。

1. apt のミラーを jaist にする
2. ansible をインストールする
3. このリポジトリを `~/dotfiles` に clone する
4. ansible の playbook を実行する (途中で sudo のパスワードを聞かれます)

### macOS
ターミナルで実行します。WSL 側と同じ install スクリプトが、OS を見分けて動きます。

```shell
bash -c "$(curl -fsSL https://shinshu68.github.io/dotfiles/install)"
```

install スクリプトは次の順に実行します。

1. [Homebrew](https://brew.sh/) をインストールする (Mac のパスワードを聞かれます。Xcode Command Line Tools がなければ一緒に入ります)
2. ansible をインストールする
3. このリポジトリを `~/dotfiles` に clone する
4. ansible の playbook を実行する

Homebrew で入れるパッケージは `mac/Brewfile` に書きます。

## Windows 側に入れるアプリ
| ファイル | 入れる PC |
|---|---|
| `windows/base.dsc.yaml` | 会社・私用の両方 |
| `windows/personal.dsc.yaml` | 私用の PC だけ |

アプリを増やすときは、どちらかのファイルに `Microsoft.WinGet.DSC/WinGetPackage` のリソースを追加して install.ps1 を再実行します。パッケージの ID は `winget search <名前>` で調べます。

私用の PC かどうかの答えを変えたいときは、保存したファイルを消してから install.ps1 を再実行します。

```powershell
Remove-Item $env:USERPROFILE\.dotfiles-windows.json
```

### PowerShell 7
winget で入るのは Microsoft Store 形式 (MSIX) だけで、Codex の sandbox では使えず、Codex が Windows PowerShell 5.1 で動いてしまいます。そのため、install.ps1 が MSI 版を入れます。MSI 版があるのは 7.6 系までです。

### ImeCenterView
winget にない自作アプリなので、install.ps1 がソースからビルドします。

| 場所 | 内容 |
|---|---|
| `%LOCALAPPDATA%\dotfiles\src\ImeCenterView` | ビルド用の clone (main ブランチ) |
| `%LOCALAPPDATA%\Programs\ImeCenterView` | ビルドした exe の配置先 |

install.ps1 を再実行すると最新のソースを取得し、新しいコミットがあるときだけビルドし直して起動し直します。スタートアップの登録は、次のコマンドで解除できます。

```powershell
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name 'ImeCenterView'
```

## Claude Code と Codex への指示
両方に効かせる指示と、それぞれ専用の指示を分けて管理しています。

| ファイル | 内容 | 読む側 |
|---|---|---|
| `agents/common.md` | 共通の指示 | Claude Code・Codex |
| `claude/CLAUDE.md` | Claude Code 専用の指示。先頭で `agents/common.md` を `@` で取り込む (`~/.claude/CLAUDE.md` からリンク) | Claude Code |
| `codex/codex.md` | Codex 専用の指示 | Codex |

Codex はファイルの取り込みができないので、`codex/generate-agents-md.sh` が `agents/common.md` と `codex/codex.md` をつなげた `codex/AGENTS.generated.md` (コミットしない) を作り、`~/.codex/AGENTS.md` からリンクします。作り直しは claude ロールの実行時と、`hooks/` の git フック (コミット・マージ・リベース・チェックアウトの後) で行うので、コミット前の編集は Codex に反映されません。すぐ反映したいときはスクリプトを直接実行します。

```shell
~/dotfiles/codex/generate-agents-md.sh
```

## ansible のロール
| ロール | 内容 |
|---|---|
| homebrew | `mac/Brewfile` に書いたパッケージのインストール (macOS のときだけ) |
| apt | 基本的なパッケージのインストール (Ubuntu のときだけ) |
| fish | fish と fisher のインストール、fish の設定ファイルのリンク、fisher プラグインのインストール (プラグインの一覧は `config/fish/fish_plugins`) |
| bash | bash の設定ファイルのリンク、`~/.bashrc` への読み込み処理の追記 (プロンプトは `config/bash/prompt.bash`) |
| zsh | zsh と Starship の設定ファイルのリンク (zsh とプラグインは apt・homebrew ロールで、Starship は mise ロールで入れる) |
| mise | mise の設定ファイルのリンク、Python・Node.js・Go・uv・Starship・npm パッケージのインストール (一覧は `config/mise/config.toml`) |
| pip | pip パッケージのインストール (mise の Python に入れる) |
| claude | Claude Code のインストール、`~/.claude` への設定ファイルのリンク、Codex 用の `~/.codex/AGENTS.md` の生成とリンク (WSL のときは Windows 側にもリンク) |
| vscode | VS Code への settings.json のリンクと拡張機能のインストール。WSL では Windows 側の VS Code に、スペルチェック辞書と一緒にリンクする。macOS ではその Mac の VS Code に入れる (VS Code が入っていなければ、拡張機能のインストールは飛ばす) |
| windows_terminal | Windows Terminal の設定ファイルへの、足りないアクションとキーの割り当ての追加 (WSL のときだけ。ファイル全体は管理しない) |
| link | cspell / nvim / git の設定ファイルのリンク |

入れるパッケージやバージョン、リンクする設定ファイルは `ansible/group_vars/all.yml` で管理しています。mise で入れるツールのバージョンだけは `config/mise/config.toml` に書きます。

### ロールを個別に実行する
ロール名をタグとして指定します。

```shell
~/dotfiles/ansible/run.sh --tags fish
```

`bin/` の `ansible-tag` コマンドでも実行できます。

```shell
ansible-tag fish
```

## 手動でやること
### ログインシェルを fish にする
```shell
chsh -s /usr/bin/fish
```

macOS では、Homebrew の fish を `/etc/shells` に足してから変えます。

```shell
echo /opt/homebrew/bin/fish | sudo tee -a /etc/shells
```

```shell
chsh -s /opt/homebrew/bin/fish
```

### SSH の設定
WSL と Windows のそれぞれで鍵を作ります。WSL では Ubuntu で実行します。

```shell
ssh-keygen -t ed25519
```

Windows では PowerShell で実行します (Windows に標準で入っている OpenSSH を使います)。鍵は `%USERPROFILE%\.ssh` にでき、Git for Windows もこの鍵を使います。

```powershell
ssh-keygen -t ed25519
```

macOS では、fish は ssh-agent を起動せず、OS が起動した ssh-agent を使います。鍵を作ったあと、`~/.ssh/config` に次を書くと、初めて鍵を使うときに聞かれたパスフレーズがキーチェーンに保存され、以後は聞かれません。

```text
Host *
  UseKeychain yes
  AddKeysToAgent yes
```

### Git のユーザーを設定する
共通の設定 (`~/.config/git/config`) には名前とメールアドレスを入れていないので、環境ごとに `~/.gitconfig` へ設定します。`~/.gitconfig` は管理外のローカルファイルで、ansible が空のファイルを作ります。`--global` で書き込む設定は、`~/.gitconfig` があればそちらに入り、このリポジトリのファイルは書き換わりません。

```shell
git config --global user.name "名前"
```

```shell
git config --global user.email "メールアドレス"
```

会社の PC では、会社用の名前とメールアドレスを設定します。

### GitHub CLI にログインする
Claude Code の pr スキルと `contributions` コマンドが gh を使います。

```shell
gh auth login
```

Git の操作に使うプロトコルは SSH を選びます。途中で SSH 公開鍵をアップロードするか聞かれるので、上で作った鍵をアップロードして GitHub に登録します。HTTPS を選んで Git の認証に gh を使う設定にした場合、credential helper は `~/.gitconfig` に書き込まれます。

install スクリプトは鍵がなくても動くように HTTPS で clone するので、鍵を登録したらリモートを SSH に切り替えます。

```shell
git -C ~/dotfiles remote set-url origin git@github.com:shinshu68/dotfiles.git
```

Windows 側の gh (install.ps1 で入れたもの) は WSL とは別にログインが必要なので、PowerShell でも `gh auth login` を実行します。WSL と同じくプロトコルは SSH を選び、Windows で作った鍵をアップロードします。鍵のタイトルは、WSL の鍵と見分けがつくように PC 名と `windows` などを含めておきます。

### Claude Code にログインする
`claude` を起動すると、初回はログインの手順が表示されます。Windows 側の VS Code の Claude Code 拡張は、拡張の画面からログインします。

Windows の Claude Code (私用の PC で install.ps1 が入れたもの) は、VS Code の拡張と同じ `%USERPROFILE%\.claude\.credentials.json` を使うので、拡張でログインしていればログインは要りません。

### ChatGPT・Codex にログインする
私用の PC では、ChatGPT のデスクトップアプリ (Codex を含む) を起動して ChatGPT のアカウントでログインします。VS Code の Codex 拡張 (`openai.chatgpt`) は、拡張の画面から同じアカウントでログインします。

WSL の Codex CLI (mise ロールで入れたもの) は、VS Code の WSL のウィンドウで拡張にログインしていれば、同じ `~/.codex/auth.json` を使うのでログインは要りません。ログインしていなければ Ubuntu で実行します。

```shell
codex login
```

Windows の Codex CLI (私用の PC で install.ps1 が入れたもの) は、デスクトップアプリと同じ `%USERPROFILE%\.codex\auth.json` を使うので、アプリでログインしていればログインは要りません。

### Orca の Agent 状態フックをオフにする
私用の PC では、Orca を起動したら、設定の「Agent」にある「Agent 状態フック」をオフにします。

オンのままだと、Orca が `%USERPROFILE%\.claude\settings.json` に Orca を呼ぶフックを書き込みます。このファイルは dotfiles の `claude/settings.json` へのリンクなので、WSL の Claude Code にも Windows のパスのフックが入ってしまいます。

## ansible を使わずに bash のプロンプトを入れる
dotfiles を入れない bash の環境でも、`config/bash/prompt.bash` だけを手でコピーして使えます。bash 4.4 以降と git があれば動きます。

`~/.config/bash` に置きます (bash ロールと同じ場所です)。

```bash
mkdir -p ~/.config/bash
```

```bash
curl -fsSL https://shinshu68.github.io/dotfiles/config/bash/prompt.bash -o ~/.config/bash/prompt.bash
```

`~/.bashrc` の末尾に、次の1行を追記します。bash ロールが追記するものと同じ内容です。

```bash
[ -f ~/.config/bash/prompt.bash ] && . ~/.config/bash/prompt.bash
```

追記したら、新しいターミナルを開くか、`~/.bashrc` を読み込み直します。

```bash
. ~/.bashrc
```

パスの短縮や所要時間を表示するしきい値は、読み込む行より前で `PROMPT_SHORTEN_PATH` (`0` で短縮しない) と `PROMPT_DURATION_MIN` (秒、`0` で表示しない) を設定すると変えられます。

## Docker で確認する
playbook の変更は、`ansible/` にある Docker 環境で確認できます。作業中のリポジトリをコンテナにマウントして実行します。

```shell
cd ~/dotfiles/ansible
docker compose run --rm ansible
```

コンテナの中で playbook を実行します。sudo のパスワードは聞かれません。

```shell
./ansible/run.sh
```

何も入っていない状態から install スクリプトを試すときは、`vanilla` のコンテナを使います。

```shell
docker compose run --rm vanilla
```

install や ansible などの変更を push すると、GitHub Actions (`.github/workflows/ubuntu.yml`) でも `vanilla` のコンテナで install スクリプトを2回実行し、リンク・fish・zsh を確かめます。Windows 側にリンクする処理は、WSL の中でしか動かないので確かめられません。

## macOS 向けの変更を確認する
macOS は Docker で動かせないので、GitHub Actions (`.github/workflows/macos.yml`) で確認します。install や ansible などの変更を push すると、macOS のランナーで install スクリプトを2回実行し、リンク・fish・zsh・VS Code の拡張機能を確かめます。

ランナーには Homebrew が最初から入っているので、Homebrew のインストールだけは確かめられません。

## Windows 側の変更を確認する
install.ps1 は、clone したリポジトリから実行すると、GitHub Pages ではなく手元の `windows/` のファイルを使います。ブランチの変更は、WSL のリポジトリを指定して PowerShell で試せます。

```powershell
powershell -ExecutionPolicy Bypass -File \\wsl.localhost\Ubuntu\home\shinshu\dotfiles\install.ps1
```

`-ExecutionPolicy Bypass` は、WSL 上のスクリプトがネットワーク上のファイルとして扱われ、実行ポリシーで止められるのを避けるために付けています。パスの `Ubuntu` はディストリビューション名なので、環境に合わせて変えます。

YAML の書式だけなら、Windows を変更しない `winget configure validate` で確かめられます。

```powershell
winget configure validate --file \\wsl.localhost\Ubuntu\home\shinshu\dotfiles\windows\base.dsc.yaml
```
