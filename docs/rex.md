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
コマンドパレットの Install Rex for Agents（`rex skill setup` と同じ）で入れ、そのあとでフックを書き換えた。

| もの | 置き場所 | 管理のしかた |
|---|---|---|
| rex スキル（Claude Code 用） | `.claude/skills/rex/SKILL.md` | 公式のスタブをそのままコミットしている |
| rex スキル（Codex と opencode 用） | `~/.agents/skills/rex` | home-manager（`modules/codex.nix`）が `.claude/skills/rex` へのリンクを張る |
| SessionStart フック | `.claude/settings.json`、`.codex/hooks.json` | 公式の行を `.claude/hooks/rex-session-start.sh` の呼び出しに置き換えた |

スタブは `rex __internal skill` を実行させるだけで、ガイドの本文は Rex 本体が毎回出す。
Rex を更新すれば、エージェントに渡るガイドも新しくなる。
スタブ自体の版（`metadata` の `rex-stub`）が上がったときは、`just skills-upstream` が差分を示す。

公式のフックは `2>/dev/null || true` で失敗をすべて隠す。
2026-11-26 までは `rex` が PATH になく、フックが一度も動いていないのに気づけなかった。
`rex-session-start.sh` は何もしない場合を条件で分けている。

- Rex の外（`REX_BIN_DIR` がない）：何もせずに終わる。Rex のない Linux も、フックを入れる 2 つのファイルを共有しているので、ここに当たる。
- herdr の中（`HERDR_ENV=1`）：何もせずに終わる。ペインを持っているのは herdr で、Rex が知らせる位置は、herdr が動いているペインを指してしまうからである。
- それ以外：`$REX_BIN_DIR/rex __internal session-start` を実行し、失敗すればフックの失敗として表に出す。

動いているかは、新しく始めた Claude Code のセッションに「You're running in a Rex terminal.」の案内が入っているかで確かめる。
フックの行が公式の文字列と違うので、`rex skill status` は `missing` と表示する。
この表示は想定どおりなので、`rex skill setup` を実行し直さない。
実行すると、公式のフックがもう一つ足される。
Codex は、変わったフックを各ホストで一度 `/hooks` から承認するまで実行しない。

Rex のサーバーが再起動すると、フックが知らせた会話を使って Claude Code が同じ会話で戻る（まだ試していない）。
Claude Code の信頼ルールは Rex に組み込まれている。
init.lua の `resume.trust.claude.dir` は再開するディレクトリを絞る設定なので、足していない。

## Rex で並列作業をするとき

複数のエージェントを Rex の中で並べて動かす手順は `niwashi` スキルにあり、Rex での操作は `.claude/skills/niwashi/references/rex.md` に書いてある。
Rex がエージェントの状態（作業中、承認待ち、待機中）を知るのは、エージェント自身が OSC 7501 で報告したときだけである。
Claude Code はこの報告をする。
Codex の実行ファイルにも報告の処理が入っているが、実際の動作はまだ確かめていない。
opencode と agy は報告しないので、Rex では並列作業の対象にしていない。

## ほかのマシンの Rex に接続するとき

相手の Linux に Rex のサーバーを入れる。
`rex hosts add <host> ssh://<host>` と `rex server install --label <host> ssh://<host>` を実行し、`rex hosts check` で応答を確かめる。
sudo は要らない。
今のところ対応しているのは Linux だけである。
