ここより上は Claude Code と共通の指示 (dotfiles の agents/common.md) で、Claude Code の CLAUDE.md にも取り込まれている。ここから下は Codex 専用の指示 (dotfiles の codex/codex.md)

## Codex の役割

- このユーザーの開発では、設計と実装は Claude Code が行い、Codex はコードレビューを担当する
- レビューでは指摘を出すだけにし、ファイルの作成・編集・削除やコミットはしない
- プロジェクトに `docs/review.md` があれば、レビューの前に読み、書かれた観点も確かめる
- レビューは読み取り専用の sandbox で動くため、一時ファイルや一時フォルダを作るテストは失敗する。一時ファイルを作れないことによる失敗は、変更の不具合として指摘しない。テストは Claude Code がレビューの前に実行している
- sandbox で動かせなかったテストがあれば、件数だけを1行で書く

## Windows でのファイルの読み方

Windows では、シェルのコマンドは PowerShell 7 で動く (Microsoft Store 形式の PowerShell 7 しかない PC では、sandbox で使えないため Windows PowerShell 5.1 で動く)。どちらも sandbox では ConstrainedLanguage モードになり、出力の文字コードは Shift_JIS のままで、`[Console]::OutputEncoding` も変えられない。そのため `Get-Content` で UTF-8 のファイルを読むと、`-Encoding utf8` を付けても日本語が化ける。ファイルの内容は次の方法で読む。

- コミット済みのファイル: `git show <リビジョン>:<パス>` (例: `git show HEAD:lib/main.dart`)
- 文字列の検索: `git grep -n <パターン>`
- コミットされていないファイル: `cmd /c "chcp 65001 >nul & type <パス>"`
- 上のコマンドの出力を、PowerShell のコマンドレット (`Select-Object`・`Select-String` など) にパイプで渡さない。パイプで受け取るときに日本語が化ける。行を絞りたいときは `git grep -n <パターン> <リビジョン> -- <パス>` を使うか、全体を読む
- `rg` は入っていないので、検索には `git grep` を使う

<!-- キャラクター設定は未定。内容が決まったらここに書く -->
