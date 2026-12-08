{
  config,
  lib,
  ...
}:
let
  launchAtLogin = app: {
    enable = true;
    config = {
      ProgramArguments = [
        "/usr/bin/open"
        "-g"
        "-a"
        app
      ];
      RunAtLoad = true;
    };
  };
in
{
  # dotfiles へ生 symlink を貼る (mkOutOfStoreSymlink: store コピーせず編集即反映)
  # ホーム直下
  home.file.".hammerspoon".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.hammerspoon";
  home.file.".rye".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.rye";
  home.file.".wezterm.lua".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/wezterm/wezterm.lua";
  # Rex starts each pane's shell through /usr/bin/login, which prints "Last login: ..." unless
  # this file exists. WezTerm starts the shell directly, so the line never showed there.
  home.file.".hushlogin".text = "";

  # ~/.config 配下 (home-manager 未管理のアプリ)
  xdg.configFile."aerospace".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/aerospace";
  xdg.configFile."wezterm".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/wezterm";
  xdg.configFile."karabiner".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/karabiner";
  # ghostty と cmux は使っていないので外している
  # xdg.configFile."ghostty".source =
  #   config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/ghostty";
  # xdg.configFile."cmux".source =
  #   config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/cmux";
  xdg.configFile."raycast".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/raycast";

  # Apps that read links routed through /nix/store start from launchd, not Login Items.
  # A Login Item can launch before the encrypted Nix Store volume mounts, and then
  # Hammerspoon finds no init.lua and Clawd on Desk replaces ~/.codex/hooks.json with
  # its own copy. HM agents wait for /nix/store first (waitForNixStore, on by default).
  launchd.agents.hammerspoon = launchAtLogin "Hammerspoon";
  launchd.agents.clawd-on-desk = launchAtLogin "Clawd on Desk";

  # 環境変数は development.nix が定義する。mac ホストは両方 import するため、
  # ここに同じ定義を置くと重複になる。
}
