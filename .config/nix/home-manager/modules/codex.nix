{ pkgs, config, ... }:
{
  # OpenAI Codex CLI（実装/レビュー担当）。Claude Code と併用する。
  # 運用ガイド: dotfiles/docs/claude-codex.md
  home.packages = [
    pkgs.codex
  ];

  # config.toml は symlink しない。codex が trust_level / UI フラグを実行時に書き込むため、
  # repo を汚さないよう codex 所有のままにする（~/.claude.json を管理しないのと同じ理由）。
  # 設定は codex 自身の TOML 安全なコマンドで行う（`codex mcp add` 等、justfile 参照）。
  home.file = {
    # AGENTS.md は Claude Code と共有（単一の真実）。codex はこのファイルに書き込まない。
    ".codex/AGENTS.md".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.claude/AGENTS.md";
    # profile-v2 ファイルは codex が書き込まないため、symlink で安全に管理できる。
    ".codex/shared.config.toml".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.codex/shared.config.toml";
    # Codex のカスタムプロンプト（slash commands）
    ".codex/prompts".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.codex/prompts";
    # RunCat Neo custom metrics: Stop hook writes ~/.codex/runcat-usage.json each turn.
    # Upstream sample, kept verbatim: RunCatNeo docs/samples/codex/
    ".codex/runcat-hook.py".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.codex/runcat-hook.py";
    # Hook trust state lives in Codex's own store, not here, so this file stays symlinkable.
    ".codex/hooks.json".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.codex/hooks.json";
    # Rex's skill for Codex and opencode, which both read ~/.agents/skills. "rex skill setup"
    # writes the same stub here as in ~/.claude/skills/rex, so this links to the tracked copy.
    # See docs/rex.md.
    ".agents/skills/rex".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.claude/skills/rex";
  };
}
