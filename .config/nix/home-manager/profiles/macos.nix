{
  config,
  lib,
  ...
}:
let
  launchAtLogin = import ../lib/launch-at-login.nix;
in
{
  imports = [
    ../modules/clawd.nix
  ];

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
  # Raycast loads Script Commands from here once the folder is added in its settings;
  # that step stays manual because Raycast keeps the list in its encrypted database.
  xdg.configFile."raycast-scripts".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/.config/raycast-scripts";

  # Started from launchd so that it waits for /nix/store: launched earlier, Hammerspoon
  # found no init.lua. Clawd on Desk starts the same way, from modules/clawd.nix.
  launchd.agents.hammerspoon = launchAtLogin "Hammerspoon";

  # 環境変数は development.nix が定義する。mac ホストは両方 import するため、
  # ここに同じ定義を置くと重複になる。
}
