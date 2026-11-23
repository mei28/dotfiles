default: help

# List all available tasks
help:
  @echo "Available tasks:"
  just --list


# Shell setting: Use bash and enable strict error checking
set shell := ["bash", "-eu", "-o", "pipefail", "-c"]

# Define variables
dotfilesDir := env_var_or_default("DOTFILES_DIR", env_var("HOME") + "/dotfiles")

# ========================================
# Host-based Configuration
# ========================================
# Hosts: babalab-mac, sbi-mac, mei-ubuntu, qia-aws, sbi-superpod

# Update flake.lock
update-flake:
  @echo "Updating flake..."
  nix flake update

# Apply Home Manager configuration for a host
update host: && _herdr-sounds-if-missing
  @echo "Updating Home Manager config for {{host}}..."
  home-manager switch --flake .#{{host}} --impure

# Bootstrap Home Manager (first-time setup)
bootstrap host:
  @echo "Bootstrapping Home Manager config for {{host}}..."
  nix run home-manager/master -- switch --flake .#{{host}} --impure

# Build Home Manager configuration without activating (for verification)
build host:
  @echo "Building Home Manager config for {{host}}..."
  home-manager build --flake .#{{host}} --impure

# Apply nix-darwin configuration for a host
update-darwin host:
  @echo "Updating nix-darwin config for {{host}}..."
  sudo darwin-rebuild switch --flake .#{{host}} --impure

# Bootstrap nix-darwin (first-time setup)
bootstrap-darwin host:
  @echo "Bootstrapping nix-darwin config for {{host}}..."
  sudo nix run nix-darwin -- switch --flake .#{{host}} --impure

# Run garbage collection
gc:
  @echo "Garbage collecting..."
  nix store gc

# delete old Nix profiles and generations
delete-old-profiles:
  @echo "Deleting old Nix profiles and generations..."
  nix-collect-garbage -d


# ========================================
# AI Tooling (Claude Code / Codex)
# ========================================
# 運用ガイド: docs/claude-codex.md

# 逆向き（Claude→Codex）は CLI で呼ぶ。codex-cli 0.159.1 に mcp-server サブコマンドがないため MCP 登録はしない。
# Codex から Claude Code を MCP で呼べるよう登録（冪等, 各ホストで一度）。状態ファイルに書くため symlink 不可。
setup-ai-mcp:
  @env -C "$HOME" codex mcp get claude >/dev/null 2>&1 || \
    env -C "$HOME" codex mcp add claude -- claude mcp serve
  @echo "AI MCP wired. Verify: codex mcp list"

# Kaggle 用の Claude Code plugin（NVIDIA nvidia-kaggle）を登録・導入（冪等, 各ホストで一度）。有効化は settings.json の enabledPlugins。
setup-claude-plugins:
  @claude plugin marketplace list 2>/dev/null | grep -q "nvidia-kaggle" || \
    claude plugin marketplace add https://github.com/NVIDIA/nvidia-kaggle.git
  @claude plugin list 2>/dev/null | grep -q "nvidia-kaggle@nvidia-kaggle" || \
    claude plugin install nvidia-kaggle@nvidia-kaggle --scope user
  @echo "Claude plugins installed. Verify: claude plugin list"


# ========================================
# Herdr
# ========================================
# Mirrors herdr's config_dir(): $XDG_CONFIG_HOME/herdr, else ~/.config/herdr.
herdrSoundsDir := env_var_or_default("XDG_CONFIG_HOME", env_var("HOME") + "/.config") + "/herdr/sounds"
herdrDoneSound := herdrSoundsDir + "/glass.mp3"
herdrRequestSound := herdrSoundsDir + "/submarine.mp3"

# Generated, not committed: this repo is public and the sounds are Apple's.
# Convert the macOS system sounds that config.toml's [ui.sound] points at.
herdr-sounds:
  mkdir -p "{{herdrSoundsDir}}"
  ffmpeg -y -loglevel error -i /System/Library/Sounds/Glass.aiff -codec:a libmp3lame -q:a 2 "{{herdrDoneSound}}"
  ffmpeg -y -loglevel error -i /System/Library/Sounds/Submarine.aiff -codec:a libmp3lame -q:a 2 "{{herdrRequestSound}}"
  @echo "herdr sounds ready. Verify: herdr config check"

# Run after `update` so a new Mac gets the sounds without a separate step.
# Skipped on Linux: there is no /System/Library/Sounds to convert from.
_herdr-sounds-if-missing:
  @if [ "$(uname -s)" = Darwin ] && { [ ! -f "{{herdrDoneSound}}" ] || [ ! -f "{{herdrRequestSound}}" ]; }; then "{{just_executable()}}" --justfile "{{justfile()}}" herdr-sounds; fi


# ========================================
# Japanese prose lint (japanese-tech-writing skill)
# ========================================
# Tools (textlint + presets, suiko, pandoc) are installed separately; see
# .claude/skills/japanese-tech-writing/references/lint.md
jtwDir := dotfilesDir + "/.claude/skills/japanese-tech-writing"

# Lint Japanese prose for AI smell (textlint + suiko). Findings do not fail the recipe.
ja-lint +files:
  cd "{{invocation_directory()}}" && "{{jtwDir}}/scripts/lint.sh" {{files}}


# ========================================
# Validation & Testing
# ========================================

# Check flake syntax and build all outputs
# --impure が要る: profile が builtins.getEnv "USER" で username を解決するため
check:
  @echo "Checking flake..."
  nix flake check --impure

# Format all Nix files
# nixfmt は引数なしだと stdin を読むので、対象を明示的に渡す必要がある
fmt:
  @echo "Formatting Nix files..."
  nix fmt -- $(git ls-files '*.nix')

# Lint shell scripts (requires shellcheck)
lint-shell:
  @echo "Linting shell scripts..."
  shellcheck --severity=warning $(git ls-files '*.sh')

# Test remote setup in Docker (Ubuntu)
test-docker-ubuntu:
  @echo "Testing remote setup in Docker (Ubuntu)..."
  docker build -f test/Dockerfile.ubuntu -t dotfiles-test-ubuntu .
  docker run --rm -it dotfiles-test-ubuntu

# Test remote setup in Docker (Amazon Linux)
test-docker-amazon:
  @echo "Testing remote setup in Docker (Amazon Linux)..."
  docker build -f test/Dockerfile.amazonlinux -t dotfiles-test-amazon .
  docker run --rm -it dotfiles-test-amazon

# Run all tests
test-all: check lint-shell test-docker-ubuntu test-docker-amazon

# ========================================
# Utility
# ========================================

# Show current configuration info
info:
  @echo "=== Dotfiles Configuration Info ==="
  @echo "Runtime USER: $USER"
  @echo "Dotfiles Dir: {{dotfilesDir}}"
  @echo "System: $(uname -s)"
  @echo "Architecture: $(uname -m)"
  @echo ""
  @echo "Available hosts:"
  @echo "  babalab-mac   - Personal Mac (base + development + macos + darwin)"
  @echo "  sbi-mac       - Work Mac (base + development + macos + darwin)"
  @echo "  mei-ubuntu    - Personal Ubuntu (base + development)"
  @echo "  qia-aws       - AWS remote (base + development)"
  @echo "  sbi-superpod  - Superpod remote (base + development)"

# Clean up build artifacts
clean:
  @echo "Cleaning build artifacts..."
  rm -rf result result-*
  @echo "Done"
