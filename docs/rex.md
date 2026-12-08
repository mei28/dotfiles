# Rex 運用メモ

Rex の設定の置き場所、変更の反映のしかた、エージェント連携、ほかのマシンへの接続をまとめる。
内容は 2026-11-26 に babalab-mac で Rex for Mac 0.1.0-preview.35 を使って確かめたものである。

## 設定の置き場所

`~/.config` は dotfiles の `.config` へのリンクなので、Rex は dotfiles の中の設定を直接読む。

- `.config/rex/init.lua`：Rex が最初に読むファイル。`keys.lua`、`close.lua`、`settings.lua` を読み込むだけにしている。
- `.config/rex/keys.lua`：キーバインド。移せなかった WezTerm のキーは、理由をコメントに残してある。
- `.config/rex/close.lua`：閉じるキーと、閉じる前に確認するアクション。
- `.config/rex/settings.lua`：Mac アプリの Settings の値と、それを反映する Apply Settings アクション。
- `.config/rex/themes/kanagawa-gogh`：WezTerm に内蔵の配色 Kanagawa (Gogh) を Ghostty のテーマ形式で書き出したもの。

キーと Settings の値は WezTerm の設定に合わせている。
例外は cmd+n（新しいセッション）、ctrl+q n / p（次・前のタブ）、ctrl+q b（サイドバーの表示・非表示）、閉じるキーで、理由は keys.lua と close.lua のコメントに書いてある。
Ghostty の設定は古いので、基準にしていない。

prefix は Rex が ctrl+q、Rex の中で動かす tmux と Herdr が ctrl+b である。
Rex が ctrl+b を取ると、tmux と Herdr には ctrl+b を二回押さないと届かなくなる。
そのため、keys.lua では ctrl+b に何も割り当てない。

## 変更を反映する

Rex は init.lua の変更を監視していない。
init.lua と、そこから読み込むファイルを書き換えたら、cmd+r（Reload Config）で読み直す。

Mac アプリの Settings は init.lua からは変えられないので、settings.lua に値を書き、Apply Settings で一つずつ設定する。
Apply Settings はコマンドパレット（shift+cmd+p か ctrl+shift+p）から実行する。
CLI から `rex do apply_settings` を送ると、Settings > General の Remote Control が無効なあいだはアプリが受け付けない。

Rex はペインを開くとき、サーバーの `rex` があるディレクトリを PATH の先頭と `REX_BIN_DIR` に入れる。
ただし、ログインとシェルの起動ファイルが PATH を組み直すので、そのままでは `rex` が後ろに回るか消える。
そのため .bashrc の最後で、Rex のドキュメントの勧めどおり `REX_BIN_DIR` を PATH の先頭に戻している。
Rex の外（WezTerm など）では `REX_BIN_DIR` がないので、`rex` は PATH に入らない。
設定を確かめるときは、Rex のペインで次を実行する。

```sh
REX_CONFIG=~/.config/rex/init.lua rex config check
rex keymap --json | jq '.diagnostics'
```

CLI の keymap にはアプリの既定のキーが含まれない。
そのため keys.lua の `rex.unbind("cmd+enter")` と close.lua の `rex.unbind("alt+cmd+w")` には `nothing is bound to` という警告が出るが、アプリでは既定の割り当てが外れている。

## セッションとシェルの寿命

Rex のセッションは、閉じるまで残る。
アプリを終了してもシェルとプログラムはサーバーで動き続け、Mac を再起動するとタブ・ペイン・作業ディレクトリが戻る。
使い捨ての作業は、終わったら cmd+w で閉じる。
cmd+w はアクティブなペインを閉じ、それがタブの最後のペインならタブも閉じる（ctrl+q x も同じ）。
セッションごと片づけるときは shift+cmd+w で閉じる。
どの閉じるキーも、閉じる前にコマンドパレットで確認する。
先頭の選択肢は Close なので、Return で閉じ、Esc で取り消す。
タブを丸ごと閉じる alt+cmd+w とウィンドウを閉じるキーは外してある。
アプリは cmd+q で終了し、終了してもセッションはサーバーで動き続ける。

動いているシェルは、.bashrc の変更を読み直さない。
`just update` のあとは新しいタブかペインを開く。
`source ~/.bashrc` では home-manager の session vars が読み直されない。
hm-session-vars.sh は `__HM_SESS_VARS_SOURCED` が立っていると何もせずに戻り、動いているシェルではこの変数が立っているからである。
Rex のサーバーは launchd から起動していて、その環境にはこの変数がないので、新しく開いたシェルは session vars を読み直す。

## エージェント連携

2026-12-08 に、Rex のエージェント連携を入れ直した。
コマンドパレットの Install Rex for Agents で入れたもので、`rex skill setup` と同じものが入る。

- Claude Code と Codex の SessionStart フック（`.claude/settings.json`、`.codex/hooks.json`）
- rex スキル（`.claude/skills/rex/`、dotfiles の外の `~/.agents/skills/rex/`）

フックもスキルも `rex` を呼ぶので、.bashrc が `REX_BIN_DIR` を PATH の先頭に戻していることが前提である。
2026-11-26 にいったん外したのは、起動ファイルが PATH を組み直して `rex` が消えていたからである。
フックは `2>/dev/null || true` で失敗を隠したまま、何もしていなかった。
フックを入れる 2 つのファイルは、Rex のない Linux も含めた全ホストで共通である。
Rex の外で起動したエージェントや Rex のないホストでは、フックが `rex` を見つけられず、何もせずに終わる。

動いているかどうかは、新しく始めた Claude Code のセッションに「You're running in a Rex terminal.」の案内が入っているかで確かめる。
フックは失敗しても何も出さないので、案内の有無で見るしかない。
`rex skill status` で current と出ることも確かめる。

Rex のサーバーが再起動すると、フックが知らせた会話を使って Claude Code が同じ会話で戻る（まだ試していない）。
Claude Code の信頼ルールは Rex に組み込まれている。
init.lua の `resume.trust.claude.dir` は再開するディレクトリを絞る設定なので、足していない。

## ほかのマシンの Rex に接続するとき

相手の Linux に Rex のサーバーを入れる。
`rex hosts add <host> ssh://<host>` と `rex server install --label <host> ssh://<host>` を実行し、`rex hosts check` で応答を確かめる。
sudo は要らない。
今のところ対応しているのは Linux だけである。
