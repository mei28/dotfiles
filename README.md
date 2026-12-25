# Dotfiles

## アーキテクチャ

三層構造でホストごとの構成を管理:

```
modules/   → 個々の設定 (tmux, bash, git, fzf ...)
profiles/  → 機能グループ (base, development, macos)
hosts/     → 端末ごとの定義 (何を使うかを宣言)
```

### ホスト一覧

| OS | profiles | darwin |
|-----|----------|--------|
| macOS (babalab-mac, sbi-mac) | base + development + macos | あり (brew含む) |
| Linux (mei-ubuntu, qia-aws, sbi-superpod) | base + development | なし |

### 編集ガイド

**パッケージを特定のホストだけに追加したい:**
→ `hosts/<host>.nix` の `home.packages` に追加

```nix
# .config/nix/home-manager/hosts/babalab-mac.nix
home.packages = with pkgs; [
  claude-code
  marp-cli
  # ← ここに追加
];
```

**全ホスト共通のツールを追加したい:**
→ `profiles/base.nix` (CLI基本) or `profiles/development.nix` (開発ツール) に追加

**macOS 固有の symlink や環境変数を追加したい:**
→ `profiles/macos.nix` に追加

**特定ホストで module を除外したい:**
→ そのホストの `hosts/<host>.nix` の `imports` から該当 profile を外す

```nix
# 例: development を入れないホスト
imports = [
  ../profiles/base.nix
  # ../profiles/development.nix  ← コメントアウト
];
```

**Homebrew cask/brew を変更したい:**
→ `nix-darwin/config/homebrew.nix` (共通) を編集。ホスト固有にしたい場合は `nix-darwin/hosts/<host>.nix` に直接書く

**新しい module を作りたい (例: 新ツールの設定):**
→ `modules/<tool>.nix` を作成し、使いたい profile か host の `imports` に追加

### ホストの追加方法

1. `hosts/<new-host>.nix` を作成:

```nix
{ inputs, lib, pkgs, system, ... }:
let
  runtimeUser = builtins.getEnv "USER";
  username = if runtimeUser != "" then runtimeUser else "user";
  homeRoot = if pkgs.stdenv.isDarwin then "/Users" else "/home";
in
{
  imports = [
    ../profiles/base.nix
    ../profiles/development.nix
    # ../profiles/macos.nix  # macOS の場合は追加
  ];

  home.username = username;
  home.homeDirectory = lib.mkDefault "${homeRoot}/${username}";
  home.stateVersion = "25.05";

  # ホスト固有のパッケージ
  home.packages = with pkgs; [];
}
```

2. `flake.nix` に追記:

```nix
homeConfigurations.new-host = home-manager.lib.homeManagerConfiguration {
  pkgs = pkgs;
  extraSpecialArgs = { inherit inputs system; };
  modules = [ ./.config/nix/home-manager/hosts/new-host.nix ];
};
```

3. macOS の場合は `nix-darwin/hosts/<new-host>.nix` も作成し `darwinConfigurations` に追記

4. `justfile` の `info` レシピにホスト情報を追加

5. 適用:

```bash
git add .config/nix/home-manager/hosts/new-host.nix
just build new-host    # ビルド確認
just update new-host   # 適用
```

---

## セットアップ

### macOS

```bash
git clone https://github.com/mei28/dotfiles.git
cd dotfiles
```

Nix:

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
```

初回適用:

```bash
just bootstrap babalab-mac       # Home Manager
just bootstrap-darwin babalab-mac  # nix-darwin
just herdr-sounds                # herdr の通知音を macOS 標準サウンドから生成
```

Raycast の Script Commands は、Raycast の設定 (Extensions → Script Commands → Add Directories) で `~/.config/raycast-scripts` を一度登録する。この登録は dotfiles では管理していないので、ここだけ手で行う。

### Linux デスクトップ (mei-ubuntu)

```bash
git clone https://github.com/mei28/dotfiles.git ~/dotfiles
cd ~/dotfiles
./setup.sh                 # ~/.config -> ~/dotfiles/.config
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
just bootstrap mei-ubuntu  # Home Manager
```

wezterm は home-manager 管理外。APT repo から入れる
(<https://wezterm.org/install/linux.html#using-the-apt-repo>):

```bash
curl -fsSL https://apt.fury.io/wez/gpg.key | sudo gpg --yes --dearmor -o /usr/share/keyrings/wezterm-fury.gpg
echo 'deb [signed-by=/usr/share/keyrings/wezterm-fury.gpg] https://apt.fury.io/wez/ * *' | sudo tee /etc/apt/sources.list.d/wezterm.list
sudo chmod 644 /usr/share/keyrings/wezterm-fury.gpg
sudo apt update
sudo apt install wezterm-nightly   # stable の wezterm とは排他
```

### リモート (EC2/Linux)

ワンコマンド (ホスト名を引数で指定):

```bash
curl -sSL https://raw.githubusercontent.com/mei28/dotfiles/main/remote-bootstrap.sh | bash -s -- qia-aws
```

手動:

```bash
git clone https://github.com/mei28/dotfiles.git ~/dotfiles
cd ~/dotfiles
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
just bootstrap qia-aws  # ホスト名を指定
```

### HPC (sbi-superpod)

Nix/sudo が使えない共有マシン向け。nix 生成ファイルをローカルで収集し、rsync で転送する方式。

```bash
# 1. ローカル: nix 生成ファイルを収集 (tmux.conf, gitconfig)
./remote/hpc-setup.sh collect

# 2. ローカル: dotfiles をリモートに転送
./remote/hpc-setup.sh sync <superpod-host>

# 3. リモート: symlink 配置 + bashrc hook
cd ~/dotfiles
./remote/hpc-setup.sh install
source ~/.bashrc
```

配置されるもの: nvim, tmux.conf, gitconfig, bashrc hook, TPM。
ローカルで nix 設定を変更した場合のみ `collect` + `sync` を再実行。

詳細: [remote/README.md](remote/README.md)

---

## Just Commands

### ホスト操作 (引数にホスト名を指定)

```bash
just update babalab-mac        # Home Manager 適用 (macOS では herdr の通知音が無ければ生成)
just update-darwin babalab-mac # nix-darwin 適用 (macOS のみ)
just update-all babalab-mac    # flake 更新 + home + darwin
just build babalab-mac         # 適用せずビルド確認
just eval babalab-mac          # 構文/参照の高速チェック
just bootstrap babalab-mac     # 初回セットアップ
just bootstrap-darwin babalab-mac  # nix-darwin 初回セットアップ
```

### 共通

```bash
just update-flake         # flake.lock 更新
just gc                   # ガベージコレクション
just delete-old-profiles  # 古い世代を削除
just info                 # ホスト一覧と設定情報
```

### 検証

```bash
just check                # flake 構文チェック
just fmt                  # Nix ファイルのフォーマット
just lint-shell           # shellcheck
```

---

## ディレクトリ構成

```
.config/nix/
├── home-manager/
│   ├── hosts/          # 端末ごとの定義
│   │   ├── babalab-mac.nix
│   │   ├── sbi-mac.nix
│   │   ├── mei-ubuntu.nix
│   │   ├── qia-aws.nix
│   │   └── sbi-superpod.nix
│   ├── profiles/       # 機能グループ
│   │   ├── base.nix         # CLI 基本 (全ホスト共通)
│   │   ├── development.nix  # 開発ツール (LSP, 言語ランタイム)
│   │   └── macos.nix        # macOS 固有 (symlink, env vars)
│   ├── modules/        # 個々のツール設定
│   │   ├── bash.nix
│   │   ├── git.nix
│   │   ├── tmux.nix
│   │   └── ...
│   └── options.nix     # 共有オプション (git user 等)
└── nix-darwin/
    ├── default.nix     # macOS システム共通設定
    ├── hosts/          # 端末ごとの darwin 設定
    │   ├── babalab-mac.nix
    │   └── sbi-mac.nix
    └── config/         # 個別設定 (fonts, homebrew, system...)
```

---

## 含まれるツール

### 共通 (base)
- CLI: gh, bat, just, fd, ripgrep, dust, delta, tldr, csvlens, miniserve, serie
- ファイル管理: yazi, trash-cli, tree, wget, curl, zip, unzip
- エディタ/セッション: neovim, tmux, tmux-mem-cpu-load
- shell: bash, fzf, zoxide, fastfetch。macOS の login shell は nix-darwin 側で nix bash に揃える
- VCS: git, gitui, jujutsu

### 開発環境 (development)
- LSP: pyright, gopls, rust-analyzer, efm-langserver, harper
- ランタイム: Python (uv), Node.js (nodejs_24, bun, pnpm, ni, deno), Rust (cargo, rustc), Go, Lua (luajit, luarocks)
- ビルド/フォーマッタ: cargo-generate, llvm, sqlite, postgresql, nixfmt, ruff
- 自作ツール: cliperge, sgh, portsage, bonsai

### macOS (macos profile + darwin)
- symlink: hammerspoon, aerospace, wezterm, karabiner, raycast, raycast-scripts, rex (rex-tools.nix を import するホストだけ)
- Raycast Script Commands: `.config/raycast-scripts/` (Paco のショートカットを Raycast の検索から呼ぶ)
- Homebrew cask: aerospace, hammerspoon, wezterm@nightly, raycast, marta, azookey, thaw, poppo (babalab-mac だけ)
- フォント: nerd-fonts.hack, nerd-fonts.symbols-only

---

## AI ツール構成

Claude Code / Codex / Antigravity の設定をこの repo で管理する。
開発標準は 1 ファイルに集約し、各ツールへ symlink で配る。

| 役割 | 既定 | 明示指示時 |
|------|------|------------|
| 調査・計画・実装・レビュー | Claude Code | — |
| 実装の委譲 | — | Codex, Antigravity |
| レビュー (別視点)・大規模コンテキスト解析 | — | Codex, Antigravity |

既定は Claude Code 単独で完結させる。Codex / Antigravity はユーザーがそのツールを指名した
ときだけ使い、Claude が自発的に提案・切替することはない。

### 開発標準の単一の真実

`.claude/AGENTS.md` が全ツール共通の規約 (ハードルール、コーディング規約、Git 運用) を持つ。
ルートに `AGENTS.md` は置かず、この 1 ファイルを各ツールの読み込み先へ配る:

```
.claude/AGENTS.md ─┬→ ~/.claude/AGENTS.md  (.claude ごと symlink / profiles/base.nix)
                   └→ ~/.codex/AGENTS.md   (modules/codex.nix)

GEMINI.md          → Antigravity が repo ルートで自動読込
```

`.claude/CLAUDE.md` は `@AGENTS.md` で上記を取り込み、Claude Code 固有の指示だけを足す。
`GEMINI.md` も同様に本体を持たず、`.claude/AGENTS.md` を読ませる。

### .claude/

`profiles/base.nix` が `~/.claude` へ symlink する。
repo を編集すればそのまま全プロジェクトのセッションに反映される。

| パス | 役割 |
|------|------|
| `AGENTS.md` | 全ツール共通の開発標準 |
| `CLAUDE.md` | Claude Code 固有の指示 |
| `settings.json` | model, effortLevel, hooks, statusLine, プラグイン有効/無効 |
| `skills/` | スキル定義 (`<name>/SKILL.md`) |
| `hooks/` | セッション状態を外部ツールへ通知するフック |
| `statusline.sh` | ステータスライン本体 |
| `runcat-statusline.py` | `statusline.sh` から呼ばれ `~/.claude/runcat-usage.json` を書く |
| `output-styles/` `plugins/` | 出力スタイルとプラグイン設定 |

skills は 6 系統:

- 委譲 (明示指示時のみ): `codex-implement`, `codex-review`, `antigravity-implement`, `antigravity-review`, `handoff`
- 開発規律: `tdd`, `tidy-first`, `commit`, `grill-me` (要件を1問ずつ詰める尋問。決定と契約を `.tmp/` に書く。上流は mattpocock/skills)
- 文章: `tech-writing`, `japanese-tech-writing`, `kenq` (研究のテーマ出しから論文・発表までの決まりと、長い対話で claim や前の決定を忘れないための一覧)
- 並行作業: `niwashi` (並列の作業の owner を herdr か Rex のタブで動かす。分け方と確かめ方は pstack が決める), `herdr`, `rex` (Rex 公式のスタブ。本文は Rex 本体が出す)
- ツール固有: `marimo-notebook` (marimo ノートブックの記法とハマりどころ。上流は marimo-team/skills)
- Kaggle: `kaggle-onboard`, `kaggle-validation`, `kaggle-experiment`, `kaggle-submit`, `kaggle-retro` (手順と判断。コマンドは waggle (テンプレート repo) の justfile)

pstack (poteto のワークフロー集。上流は cursor/plugins) は skills に置かず、Claude Code のプラグインとして babalab-mac・mei-ubuntu・qia-aws だけで読み込む。
スキルは `/pstack:*` で呼ぶ。
`modules/pstack.nix` が `CLAUDE_CODE_PLUGIN_DIRS` を設定し、版もそこで固定する。
全ホストで共有する `settings.json` の enabledPlugins には入れない。

hooks は `settings.json` から呼ばれる:

- `wezterm-state.sh` — 状態 (idle/thinking/executing) を WezTerm に反映
- `herdr-agent-state.sh` — herdr にエージェント状態を通知
- `rex-session-start.sh` — Rex の中では、セッションとペインの位置をエージェントに伝える (Rex の外と herdr の中では何もしない)
- `publish-gate.py` — PreToolUse で Bash のコマンドを調べ、push・`gh pr create`・`gh pr merge` を許可の確認に回す（Claude Code の auto mode は、これらを確認なしで通す）。`sh -c '…'` や `"$(git push)"` のように引用符の中にあるコマンドは調べない
- `clawd-hook.sh` — Clawd on Desk のフックを呼ぶ。Clawd のないホストでは何もしない。Clawd がフックを入れ直すと元の直接呼び出しに戻るので、そのときは包み直す

Stop には `third_party/claude-code/claude-code-japanese-guard` の `japanese-guard.py` も登録している。
ターンの最終回答が英語主体なら、1回だけ日本語で書き直させる。
上流は minorun365/claude-code-japanese-guard (Apache-2.0) で、930f056 を無改変で置いている。

### .codex/

`modules/codex.nix` が `~/.codex/` 配下へ個別に symlink する。
`config.toml` は codex が trust_level や MCP 登録を実行時に書き換えるため symlink しない。

| パス | 役割 |
|------|------|
| `shared.config.toml` | 宣言的な共有既定値 (profile v2)。`codex -p shared` で有効化 |
| `prompts/` | 旧 slash commands (`handoff`, `resume`, `review`)。Codex 0.171.0 では読み込まれない |
| `hooks.json` `runcat-hook.py` | 使用量を書き出す Stop フック |
| `config.toml.example` | `~/.codex/config.toml` の役割メモ (codex は読まない) |

### MCP の相互登録

Claude と Codex を互いに MCP サーバとして登録する。
状態ファイルに書き込むため symlink できず、コマンドで行う。冪等なので再実行しても安全。

```bash
just setup-ai-mcp   # 各ホストで一度
claude mcp list     # 確認
codex mcp list
```

### 運用ガイド

- [docs/claude-codex.md](docs/claude-codex.md) — Claude ↔ Codex の役割分担、委譲コマンド、承認レーン、上限時のフォールバック
- [docs/antigravity.md](docs/antigravity.md) — Antigravity CLI のセットアップと三ツール運用
- [docs/niwashi.md](docs/niwashi.md) — 並列作業スキルの担当の分け方、環境の選び方、ファイルの置き場所
- [docs/herdr.md](docs/herdr.md) — herdr の構成、エージェント連携、トラブルシュート
- [docs/bonsai.md](docs/bonsai.md) — bonsai による worktree 管理とその注意点
- [docs/rex.md](docs/rex.md) — Rex の設定、エージェント連携、ほかのマシンへの接続、mei-ubuntu のサーバー

---

## トラブルシューティング

### Nix が見つからない
```bash
exec bash
```

### 設定の再適用
```bash
cd ~/dotfiles
just update <host>
```

### 完全なクリーンインストール
```bash
# <host> は flake.nix の homeConfigurations 名 (例: qia-aws)
rm -rf ~/dotfiles ~/.local/state/nix/profiles/home-manager
curl -sSL https://raw.githubusercontent.com/mei28/dotfiles/main/remote-bootstrap.sh | bash -s -- <host>
```
