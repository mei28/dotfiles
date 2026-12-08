# Claude Code × Codex 連携ガイド

既定では Claude Code が調査・計画・実装・レビューをすべて担う。
本書は、ユーザーが明示的に Codex へ委譲すると決めたときの手順をまとめる。
Antigravity CLI も同じ枠組みで使える（詳細は `docs/antigravity.md`）。
利用上限に近づいたときの切り替えもユーザーが判断し、手動で行う。
全ツールは共有の開発標準（`.claude/AGENTS.md`）で一貫して動く。

## 役割分担

| フェーズ | 既定 | 明示指示時 |
|---|---|---|
| 調査 / 計画 / 評価 | Claude Code（Plan mode, Explore/Plan） | — |
| 実装 | Claude Code | Codex（`codex exec` / TUI）、Antigravity |
| レビュー | Claude Code | Codex / Antigravity を追加の視点として |
| 引き継ぎ | `.tmp/progress.md`（`handoff` skill） | 同じノートを三ツール共通で使う |

```
        ┌────────────────────┐  Claude→Codex (codex exec / TUI)  ┌────────────────────┐
        │   Claude Code       │ ════════════════════════════════▶ │      Codex CLI      │
        │  既定で全工程       │                                   │  委譲時のみ         │
        │  Plan / Explore     │ ◀════════════════════════════════ │  exec / review / TUI│
        └─────────┬──────────┘  Codex→Claude (mcp_servers.claude) └─────────┬──────────┘
                  └──────────────── .tmp/progress.md ─────────────────────┘
                          （上限フォールバック時の橋渡し。Antigravity も同じノートで再開可）
```

## 構成の考え方

- Codex 本体: nix（`modules/codex.nix` の `pkgs.codex`）で管理する。
  更新は `nix flake update` から `just update <host>` で適用する。
- 共有 `AGENTS.md` / prompts: nix（`modules/codex.nix`）が `~/.codex/AGENTS.md` と `~/.codex/prompts` を symlink する。
  これらは codex が書き込まないため symlink で管理できる。
- 共有 profile v2: `.codex/shared.config.toml` を `~/.codex/shared.config.toml` へ symlink する。
  この profile は `codex -p shared` で有効化する。
  codex は profile ファイルへ書き込まないため、dotfiles の宣言的な既定値を置ける。
- base `~/.codex/config.toml`: symlink しない。
  codex が `trust_level` / `nux` / `model` / `mcp_servers` / `tui` などを実行時に書き込むため、codex 所有の runtime 状態として残す。
  `shared` を通常の既定にしたい場合は、TUI settings で active profile に `shared` を一度選ぶ。
  その永続化は base config 側に codex が書き込む。

## 初回セットアップ（各 mac ホストで一度）

nix が自動でやること: `~/.codex/{AGENTS.md,prompts,shared.config.toml}` の symlink、Claude の `@AGENTS.md` import 用ファイル配置。

手動でやること:

| 手順 | コマンド | 備考 |
|---|---|---|
| 1. nix 適用 | `just build babalab-mac` → `just update babalab-mac` | AGENTS.md / prompts / shared profile の symlink を作る |
| 2. Codex ログイン | `codex login`（確認 `codex login status`） | ChatGPT サインイン。対話必須 |
| 3. MCP 登録 | `just setup-ai-mcp`（確認 `codex mcp list`） | Codex から Claude を呼べるよう冪等登録 |
| 4.（任意）profile 既定化 | `codex -p shared` → TUI settings | active profile に `shared` を一度選ぶと `-p shared` を省略できる |
| 5. Claude 再起動 | なし | `@AGENTS.md` import を再読込する |

`.codex/config.toml.example` は base config の役割を説明する参照資料であり、codex には読み込まれない。
宣言的な既定値は `.codex/shared.config.toml` に置く。

## 承認と進捗の可視化（2レーン）

| レーン | 用途 | 起動 | 承認 | 進捗 |
|---|---|---|---|---|
| 監督 | 人間が操作を見て承認する作業 | `codex -p shared -a on-request` | TUI only | status_line ライブ |
| 信頼済み自動実行 | 承認済み計画を非対話で実装する作業 | `codex exec -p shared -c approval_policy=never --json ...` | 承認待ちを作らない | background + Monitor で `--json` を見る |

Claude から Codex へは CLI と TUI だけで委譲する。
MCP サーバー（`codex mcp-server`）の登録は 2026-10 に撤去した。
codex-cli 0.159.1 にこのサブコマンドがなく、起動に失敗し続けていたためである。
撤去前から、Codex のバグ [#18268](https://github.com/openai/codex/issues/18268) で人間承認が Denied に倒れ、最終応答だけを受け取る用途に限っていた。
人間承認が要る作業は監督レーンで扱う。
自動実行レーンでは `approval_policy=never` を明示し、承認待ちで止まらないようにする。

Claude が監督レーンに作業を振る場合は、ユーザーが別ペインへ貼り付けられる起動コマンドを提示する。
起動したら、Codex に `.tmp/progress.md` を読んで続けるよう頼む。
Claude へ戻す前には、Codex に `.tmp/progress.md` の Done / Next / Open を更新させる。

```bash
codex -p shared -a on-request
# 起動後: 「.tmp/progress.md を読んで続けて」と頼む
# Claude へ戻す前: 「.tmp/progress.md を更新して」と頼む
```

### herdr や Rex の中での監督レーン

herdr か Rex の中で Claude Code が動いているときは、`codex-implement` スキルが監督レーンを自動で開く。
隣にペインを開いて Codex を起動し、計画を書いたファイルを読ませ、状態を見守って、承認待ちになったら利用者に知らせる。
環境ごとのコマンドは `niwashi` スキルの参照ファイル（`.claude/skills/niwashi/references/{herdr,rex}.md`）にあり、並列作業と共有している。
Rex がエージェントの状態を知るのは、エージェントが OSC 7501 で報告したときだけである。
Codex 0.171.0 はこの報告をするので、Rex でも見守れる（2026-12-08 に確かめた）。

Codex 0.171.0 は、`.codex/prompts` のカスタム prompt を読み込まない（2026-12-08 に確かめた）。
`/` の一覧にも `/presets` にも出てこず、`/resume` は組み込みの「保存した会話の再開」だけを指す。
そのため監督レーンでは計画をファイルで渡し、終わったら Claude 側で `git diff` を読んで `.tmp/progress.md` を更新する。

## Claude → Codex（Claude 主導で実装/レビューを委譲）

Claude Code セッション内から Codex に作業を渡す。
Claude のトークンも消費する点に注意する。
純粋なフォールバックでは、下記「フォールバック運用」のように別ペインで Codex を直接起動する。

### スキルで委譲

- `/codex-implement [計画ファイル]`: 承認済みの計画を Codex に実装させ、`git diff` を要約する。
- `/codex-review`: 現在の変更を Codex がレビューし、APPROVED / WARNING / BLOCKED で判定する。

### 直接コマンドで委譲（手動）

```bash
# 信頼済み自動実行。Claude Code 側では run_in_background と Monitor を併用する。
codex exec -p shared -c approval_policy=never --json -o .tmp/codex-exec.jsonl "Implement the plan in .tmp/plan.md. Follow ~/.codex/AGENTS.md. Do not commit."

# 監督レーン。別ペインで起動し、TUI の承認を使う。
codex -p shared -a on-request
# 起動後: 「.tmp/progress.md を読んで続けて」と頼む

# レビュー。専用サブコマンドは read-only。
codex review --uncommitted "End with APPROVED/WARNING/BLOCKED."
#   --uncommitted: staged + unstaged + untracked
#   --base <branch>: ブランチ比較
#   --commit <sha>: 単一コミット
```

### 進捗の確認

- `codex exec --json` は Claude Code から `run_in_background` で起動し、Monitor で JSON ストリームを見る。
- `-o <file>` を付けると結果をファイルへ残せる。
  `.tmp/codex-exec.jsonl` のように `.tmp` 配下へ置く。
- 非対話実行の続きを確認する場合は `codex exec resume --last` を使う。
- TUI セッションの続きを開く場合は `codex resume --last` を使う。

## Codex → Claude（Codex 主導で調査/計画を委譲）

base `~/.codex/config.toml` に `[mcp_servers.claude]`（`claude mcp serve`）を登録済みにする。
Codex 起動時に Claude Code が MCP ツールとして見える。
Codex 主役で進めつつ、込み入った調査や計画は Claude に委譲できる。

```bash
codex -p shared        # TUI 起動。~/.codex/AGENTS.md と repo の AGENTS.md / CLAUDE.md を自動ロード
codex mcp list         # claude サーバが enabled であること
```

Codex 0.171.0 は `~/.codex/prompts/` の `resume`、`review`、`handoff` を slash command として読み込まない。
同じことを Codex に直接頼む（`.tmp/progress.md` を読んで続ける、現在の diff をレビューする、`.tmp/progress.md` を更新する）。
レビューは `codex review` サブコマンドでも行える。

## フォールバック運用（上限が近づいたら切り替え）

上限が近い側のツールでは「もう片方を駆動する」ことはできない。
駆動側のトークンを使うためだ。
真の切り替えは、別ペインでもう片方の CLI を直接起動する。
共有 `AGENTS.md` と `.tmp/progress.md` で再開する。

手順:

1. 現在のツールで引き継ぎノートを作る（Claude なら `handoff` スキル、Codex なら `.tmp/progress.md` の更新を頼む）。
2. 別ペインで反対のツールを起動し、最初に `.tmp/progress.md` を読ませる。
   - Codex で再開: `codex -p shared`。監督と承認が要る場合は `codex -p shared -a on-request`。
   - Claude で再開: `claude`。
3. 完了したら、同じ手順で元のツールに戻る。

`.tmp/progress.md` の書式:

```
# Goal:   <達成したいこと>
# Plan:   <計画ファイルへのパス、または箇条書き>
# Done:   <完了した変更（主要ファイルパス付き）>
# Next:   <次にやること（順序付き）>
# Open:   <未解決の論点 / 要判断>
# Resume: <切替先が最初に読む/実行すべきファイル・コマンド>
```

## ファイル構成

| パス | 役割 |
|---|---|
| `.claude/AGENTS.md` | 共有開発標準（単一の真実）。全 AI ツールが読む |
| `.claude/CLAUDE.md` | `@AGENTS.md` + Claude 固有のみ |
| `GEMINI.md` | Antigravity CLI のプロジェクト指示（ルートで自動読込） |
| `.claude/skills/{codex-implement,codex-review}/` | Claude から Codex へ委譲するスキル |
| `.claude/skills/{antigravity-implement,antigravity-review}/` | Claude から Antigravity CLI へ委譲するスキル |
| `.claude/skills/handoff/` | 引き継ぎノート作成スキル（三ツール共通） |
| `.codex/prompts/{resume,review,handoff}.md` | 旧 Codex の slash commands（`~/.codex/prompts` へ symlink）。0.171.0 では読み込まれない |
| `.codex/shared.config.toml` | symlink 管理する Codex profile v2。`codex -p shared` で有効化 |
| `.codex/config.toml.example` | base config の役割メモ。codex には読み込まれない |
| `~/.codex/AGENTS.md` | `.claude/AGENTS.md` への symlink（共有） |
| `~/.codex/shared.config.toml` | `.codex/shared.config.toml` への symlink（共有 profile） |
| `~/.codex/config.toml` | codex 所有。symlink しない。trust / nux / model / MCP / tui の runtime 状態 |
| `.config/nix/home-manager/modules/codex.nix` | `pkgs.codex` + `~/.codex` の symlink を管理 |
| `justfile` の `setup-ai-mcp` | Codex → Claude の MCP（`claude mcp serve`）を冪等登録 |
| `docs/antigravity.md` | Antigravity CLI 連携ガイド |

## 既存 repo への展開

repo ルートに `AGENTS.md`（プロジェクト標準）と `CLAUDE.md`（`@AGENTS.md` の1行 + repo 固有）を置くと、Codex は `AGENTS.md` を、Claude は `CLAUDE.md` を読む。
`AGENTS.md` を置いていない repo でも、`codex -p shared` なら `project_doc_fallback_filenames = ["CLAUDE.md"]` が効く。
Codex は `CLAUDE.md` を指示ファイルとして読む。

## トラブルシュート

- Codex から claude が呼べない（`codex mcp list` に出ない）
  → `$HOME` から `just setup-ai-mcp` を実行する。
  `claude mcp serve --help` を確認し、PATH に `claude` があることを確認する。
- Codex が AGENTS.md を読まない
  → `head -3 ~/.codex/AGENTS.md` が共有標準を返すか確認する。
  symlink 切れなら `just update <host>` を再適用する。
- `~/.codex/config.toml` would be clobbered（home-manager 失敗）
  → config.toml は symlink しない設計。
  `modules/codex.nix` に config.toml の symlink が残っていないか確認する。
- 昇格拒否で停止
  → 人間承認が必要なら TUI の `codex -p shared -a on-request` へ回す。
  自動実行なら `codex exec -p shared -c approval_policy=never --json ...` を使う。
- サンドボックス初期化エラー
  → 承認ではなく OS サンドボックス（Linux Landlock など）の初期化失敗として扱う。
  すでに隔離された環境では `-s danger-full-access` か `--dangerously-bypass-approvals-and-sandbox` を使う。
- Codex が `.codex/` 配下に書けない（`Operation not permitted`）
  → Codex の `workspace-write` サンドボックスは、dotfiles 内であっても `.codex/` 配下への書き込みを拒否する（自分の設定ディレクトリ名を保護するため）。
  `.codex/shared.config.toml` などを編集させるには `-s danger-full-access` で実行するか、Claude/手動で書く。
- 認証エラー
  → `codex login status` を確認する。
  期限切れなら `codex login` を実行する。
