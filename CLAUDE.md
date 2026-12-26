# dotfiles

WSL2 と Windows の設定ファイル、Claude Code・Codex への指示とスキルを管理するリポジトリ。

## 指示ファイルの分担
- agents/common.md は Claude Code と Codex で共通の指示。claude/CLAUDE.md (グローバルの ~/.claude/CLAUDE.md) から取り込まれ、Codex の AGENTS.md にも取り込まれる (codex/generate-agents-md.sh が agents/common.md と codex/codex.md をつなげて作る)
- Claude Code だけに効かせる指示は claude/CLAUDE.md に、Codex だけに効かせる指示は codex/codex.md に書く
- 特定の場面でしか使わない決まりは、常時読み込まれる指示ファイルではなく、その場面で読まれるスキルに書く

## スキルの編集
- スキルのファイル (SKILL.md など) が300行程度を超えそうになったら、references/ などへのファイル分割を検討する。公式の推奨は500行以下だが、メンテしやすさを優先して300行を目安にする
- スキルの description に別のスキルを書くときは、`/` を付けず名前だけで書く。`/スキル名` が入っていると、そのスキルがプロンプトの予測候補に混入することがあるため。スキル自身の `/スキル名` は書いてよい
- Claude Code だけで使うスキルは、frontmatter に `metadata` の `local-only: "true"` を書き、`skill-push` の対象から外す
