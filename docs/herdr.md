# herdr 運用ガイド

herdr はコーディングエージェント向けの端末マルチプレクサーである。
workspace、tab、pane で端末を分け、pane で動くエージェントの状態（idle、working、blocked、done、unknown）を検出する。
このガイドはこの dotfiles での入れ方と設定、エージェント連携、トラブルシュートを扱う。
CLI の使い方は herdr が配っているスキル（`.claude/skills/herdr/SKILL.md`）にあり、並列作業の手順は `niwashi` スキルにある。
内容は herdr 0.9.5 を前提にしている。

## 構成

- 本体は flake input の `herdr`（`github:herdrdev/herdr/v0.9.5`）で、各ホストの設定（`hosts/babalab-mac.nix` など）が入れる。
- 設定は `.config/herdr/config.toml` と `.config/herdr/bin/` だけをリンクする（`profiles/base.nix`）。`~/.config/herdr/sessions/` にはセッションのソケットとログが置かれるので、リンクの対象から外してある。
- `.config/herdr/bin/` には補助スクリプトを置く。`herdr-ssh-badge` は SSH のバッジを出し、`close-tab-confirm.sh` は tab を閉じる前に確認の popup を出す。
- 通知音は `just herdr-sounds` が macOS 標準のサウンドから作る。音がないときは `just update` も作る。
- `.claude/skills/herdr/SKILL.md` は上流の `skills/herdr/SKILL.md` と同じものである。`herdr --skill` でも同じ本文を出せる。版を上げたら差し替える。

## 初回のセットアップ

| 手順 | コマンド | 備考 |
|---|---|---|
| 1. nix の適用 | `just build <host>` → `just update <host>` | herdr の本体と設定のリンクが入る |
| 2. エージェント連携 | `herdr integration install claude`（codex、opencode も同じ） | エージェントの状態を herdr に知らせるフックを入れる |
| 3. 確認 | `herdr status`、`herdr integration status` | server が running で、連携が current であること |

連携のフックはエージェントごとに次の場所に入る。
どれも herdr が生成したファイルで、入れ直すと上書きされる。

- Claude Code：`.claude/hooks/herdr-agent-state.sh` と、`.claude/settings.json` の SessionStart
- Codex：`~/.codex/herdr-agent-state.sh` と、`.codex/hooks.json` の SessionStart
- opencode：`.config/opencode/plugins/herdr-agent-state.js`

`.claude/settings.json` と `.codex/hooks.json` は全ホストで共有している。
入れ直したときに、そのホストの絶対パス（`/Users/<user>/...`）が書き込まれたら、`$HOME` を使う形に直してからコミットする。
別のホストのパスが残っていると、そのフックは毎回失敗する。
0.9.5 からは、Codex のターンのフックを herdr が入れなくなった。
版を上げたら `herdr integration install codex` を実行し直す。

`herdr integration install codex` は Clawd on Desk を入れている Mac で実行する。
dotfiles の `.codex/hooks.json` へのリンクになっているのは、Clawd を入れているホスト（`modules/clawd.nix` を読み込むホスト）の `~/.codex/hooks.json` だけだからである。
ほかのホストでは、home-manager がこのファイルから Clawd の行を除いた複製を作るので、herdr の書き込みは dotfiles に届かない。

## ID と環境変数

ID は動いている herdr のセッションの中だけで通じる識別子である。
workspace が `w1`、tab が `w1:t1`、pane が `w1:p2` の形になる。
決め打ちせず、必要になった時点で `herdr workspace list`、`herdr pane list`、`herdr agent list` か、作成したときの JSON から読む。
エージェントを指すのに使えて、エージェントが動いているあいだ変わらないのは、`herdr agent start <name>` で付けた名前である。

herdr は、自分が管理する pane に次の環境変数を入れる。
自分の位置は `herdr pane list` から探さず、これらから取る。

| 変数 | 内容 |
|---|---|
| `HERDR_ENV` | herdr の中なら `1` |
| `HERDR_WORKSPACE_ID`、`HERDR_TAB_ID`、`HERDR_PANE_ID` | 自分の workspace、tab、pane |
| `HERDR_SESSION` | セッション名（既定は `main`） |
| `HERDR_SOCKET_PATH` | CLI が話す unix socket |

herdr を Rex の中で起動すると、pane には Rex の変数（`REX_BLOCK`、`REX_BIN_DIR`）も引き継がれる。
そのとき `niwashi` と `codex-implement` は herdr を使い、Rex のフックも動かない（`docs/rex.md`）。

## トラブルシュート

- `herdr` のコマンドが応答しない：`herdr status` で、server が running か、client と server の版が一致しているかを見る。版を上げた直後に client だけが新しくなると、`protocol_mismatch` になる。server を止めて起動し直すと揃う。server を止めると、その中の pane もすべて終わる。
- `herdr wait` が `unknown command` になる：0.9.3 で廃止された。状態の変化を待つなら `herdr agent wait <name> --until <state>` か `herdr pane wait-output` を使う。いまの状態を知りたいなら `herdr agent list` を読み直す。
- worktree の親の workspace を閉じられない：0.9.0 から、worktree の workspace を抱える親を閉じるには `workspace close --group` の明示が要る。bonsai の運用で閉じるのは子の workspace だけなので、ふだんは関係しない。
- エージェントが `herdr agent list` に出ない：連携のフックが入っていない。`herdr integration status` を見て、`herdr integration install <agent>` を実行する。
- エージェントの名前で送った指示が、別のセッションに届いた：名前は herdr のインスタンス全体で解決される。`herdr agent list` で重なりを確かめ、リポジトリー名を前に付けて付け直す。
- 指示が途中で切れて送信された：送った文に改行が入っている。改行はエージェントの TUI に送信として届く。`niwashi` が指示をファイルに書き、端末には一行だけを送るのはこのためである。
- workspace を閉じても worktree が残る：worktree の持ち主は bonsai なので、`bonsai remove <branch>` で消す。`herdr worktree remove` は使わない（`docs/bonsai.md`）。
- 最後の pane を閉じるときに確認が二回出る：0.9.4 から、herdr 自身が workspace の最後の pane を閉じる前に確認する（`ui.confirm_close`）。`close-tab-confirm.sh` の確認と重なる場合は、片方を外す。
