# Rex 運用メモ

Rex の設定の置き場所、変更の反映のしかた、エージェント連携、ほかのマシンへの接続をまとめる。
内容は 2026-11-26 に babalab-mac で Rex for Mac 0.1.0-preview.35 を使って確かめたものである。

## 設定の置き場所

`~/.config` は dotfiles の `.config` へのリンクなので、Rex は dotfiles の中の設定を直接読む。

- `.config/rex/init.lua`：Rex が最初に読むファイル。`keys.lua`、`close.lua`、`settings.lua`、`diffdeck.lua`、`hiroen.lua` を読み込むだけにしている。
- `.config/rex/keys.lua`：キーバインド。移せなかった WezTerm のキーは、理由をコメントに残してある。
- `.config/rex/close.lua`：閉じるキーと、閉じる前に確認するアクション。
- `.config/rex/settings.lua`：Mac アプリの Settings の値と、それを反映する Apply Settings アクション。
- `.config/rex/hiroen.lua`：hiroen を浮かせて開く Toggle Git Overview アクションと、そのキーの ctrl+q g（「hiroen で変更と履歴を見る」の節）。
- `.config/rex/diffdeck.lua`：DiffDeck を浮かせて開く Toggle DiffDeck アクション（「DiffDeck で複数のリポジトリの変更を確かめる」の節）。
- `.config/rex/float.lua`、`git.lua`：上の 2 つが使う、プログラムを浮かせて開閉する処理と、リポジトリの最上位を求める処理。
- `.config/rex/themes/shigure-light`、`shigure-dark`：Shigure UI のパレットの 6 色をもとにした配色。Ghostty のテーマ形式で書いてある。

キーと Settings の値は WezTerm の設定に合わせている。
配色は例外で、WezTerm の Kanagawa (Gogh) をやめて、2026-12-21 に Rex だけの配色にした。
Apply Settings はライト用とダーク用を読み込んだあと Color Scheme を auto にするので、macOS の外観に合わせて切り替わる。
例外は cmd+n（新しいセッション）、ctrl+q n / p（次・前のタブ）、ctrl+q b（サイドバーの表示・非表示）、閉じるキーで、理由は keys.lua と close.lua のコメントに書いてある。
WezTerm になかったキーとして、ctrl+q g（hiroen）を足した。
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
Codex 0.171.0 もこの報告をする（2026-12-08 に確かめた）。
opencode と agy は報告しないので、Rex では並列作業の対象にしていない。

## ほかのマシンの Rex に接続するとき

`rex -S` は接続先のサーバーを選ぶだけのオプションなので、後ろにコマンドが要る。
`rex -S ssh://<user>@<host>` だけを実行すると、Rex はヘルプを表示して終わる。
SSH で接続するときのアドレスは `ssh://[USER@]HOST[:PORT]` の形で書く。
よく使うマシンはホストとして登録し、`rex -S <label> ls` のようにラベルで指定する。
登録したホストが応答するかは `rex hosts check` で確かめる。

ホストは Rex のアプリの Add Remote Host… で登録する。
アドレスの欄には `ssh://<user>@<host>` を入れる。
`ssh://` を付けずに名前だけを入れると、アプリはその名前を Rex に直接つなぐ宛先（`https://<name>:7297`）として扱い、ssh を使わない。
アプリで登録したホストは `rex hosts` の一覧にも入るので、CLI からも同じラベルで指定できる。
`rex hosts add` で登録したホストは CLI からは使えるが、アプリはそのホストに接続しなかった。
`rex hosts` に同じラベルのホストがあると、アプリは自分の登録を一覧に書き込めず、ログに 409 の conflict を残す。
いずれも 2026-12-09 に Rex.app 1.0.1-preview.2 で確かめた。

Rex は ssh を `BatchMode=yes` で動かすので、パスフレーズやパスワードを聞けない。
パスフレーズ付きの鍵は ssh-agent に入れておく。
入っていないと、Rex は `ssh authentication failed` で止まる（2026-12-09 に github 用の鍵で確かめた）。

Linux のホストで Rex が開いたペインでは、プロンプトの先頭にマゼンタの ` REX ` を出す（.bashrc の `set_prompt`）。
このペインのシェルは Rex のサーバーが起動するので `SSH_CONNECTION` が渡らず、ssh で入ったときの黄色の ` SSH ` が出ないからである。
条件は `$OSTYPE` が linux で始まり、`REX_BLOCK` があることである。
`SSH_CONNECTION` もあるときは ` REX ` を出す。

相手のマシンで、SSH 接続の PATH か `~/.local/bin` に rex があれば、`rex server install` を実行しなくても接続できる。
Rex は `ssh://` で接続したとき、相手のマシンでログインユーザーのサーバーが動いていなければ起動する。
2026-12-09 に mei-ubuntu で確かめた。
このときの mei-ubuntu の rex 1.0.1 は `nix profile` で入れたもので、`rex hosts add mei-ubuntu ssh://mei@100.84.33.5` で登録したあとの `rex hosts check` は `reachable` を返した。
このホストは同じ日に外し、アプリから `TailUbuntu` というラベルで登録し直した（アドレスは同じ）。
ssh_config の Host `TailUbuntu`（Rex のラベルと同じ名前）には `LocalForward 9096` があるので、接続のたびにポート転送を張らないよう、エンドポイントには IP を書いた。
Rex がソケットの転送に使う ssh には `ClearAllForwardings` が付かないので、別名をエンドポイントにすると ssh_config の LocalForward も張ろうとする。
9096 がほかの ssh で使われていたときは転送が失敗し、Rex は dial-stdio での接続に切り替えた（`rex -vvv` の出力で確かめた）。

rex が入っていない Linux には、手元から `rex hosts add <host> ssh://<host>` と `rex server install --label <host> ssh://<host>` を実行して入れる。
sudo は要らない。
今のところ対応しているのは Linux だけである。
この手順はホストを `rex hosts add` で登録するので、アプリはこのホストに接続しない。
アプリでも使うときは、install のあとで `rex hosts remove <host>` を実行してホストを外し、アプリで登録し直す。

Linux では、ログアウトするとログインユーザーのサーバーのソケットが消え、そのサーバーで動いているセッションがすべて終わる（Rex のドキュメントの Remote Access による）。
ログアウトしてもセッションを残すには、相手のマシンで `loginctl enable-linger` を実行し、linger（ログアウトしたあとも、そのユーザーの systemd と `/run/user/<uid>` を残す設定）を有効にする。
Rex のドキュメントの Linux のクイックスタートによると、相手のマシンで `rex server install` を実行すれば、サーバーが起動時に立ち上がり、ログアウトしても動き続ける。
この方法で linger がどう扱われるかは確かめていない。

`rex server install` が書く `rex.service` は、install を実行した rex を絶対パスで起動する。
nix で入れた rex では、そのパスが `/nix/store/…/bin/rex` になるので、rex を更新するたびに install を実行し直すことになる。
dotfiles の home-manager で管理するホストでは、install の代わりに Rex の home-manager モジュールを使う（次の節）。

## mei-ubuntu の Rex サーバー

mei-ubuntu では、rex コマンドと Rex のサーバーを home-manager で管理する。
`modules/rex.nix` が Rex の flake の home-manager モジュールを読み込み、`programs.rex` と `services.rex` を有効にしている。
`services.rex` は、ログインユーザーのサーバーを systemd のユーザーサービス `rex` として動かす。
このユニットは home-manager が書くので、rex を更新しても `just update mei-ubuntu` で新しいパスに書き換わり、`rex server install` を実行し直す必要はない。
`programs.rex` は、Rex の terminfo を `~/.terminfo` に書き、`~/.ssh/config` に ssh guard を足す。
ssh guard は、Rex のターミナルから ssh したときに、相手のマシンへ `TERM=xterm-rex` を送らないための設定である。
macOS では Rex のアプリがサーバーを動かし、モジュールも `services.rex` を受け付けないので、Mac のホストにはこのモジュールを読み込まない。

flake.lock は、Rex の stable チャンネルのリリースを固定している（2026-12-09 の時点で 1.0.1）。
rex を新しい版にするときは、`nix flake update rex` で flake.lock を更新する（ほかの入力もまとめて更新するなら `just update-flake`）。
その flake.lock を mei-ubuntu の dotfiles に取り込んでから、`just update mei-ubuntu` を実行する。
switch は、動いているサーバーを再起動しない（モジュールの既定の `X-SwitchMethod = "keep-old"`）。
再起動するとセッションがすべて終わるからである。
新しい版は、`systemctl --user restart rex` でサーバーを再起動したときから使われる。

mei-ubuntu では、2026-12-09 に linger を有効にした。
モジュールは、linger が無効なら switch のたびに警告を出す。

`nix profile` と `rex server install` で入れた Rex からこの構成に移すときは、mei-ubuntu で次の順に実行する。
ビルドを先に確かめるのは、switch が失敗したときに rex のない状態を残さないためである。

1. `just build mei-ubuntu` でビルドし、`./result/home-path/bin/rex version` で、ビルドした rex が起動することを確かめる。
2. `rex server uninstall` で、install が書いた `rex.service` と `rex.socket` を外す。サーバーが止まり、開いていたセッションは終わる。linger は有効のまま残る。
3. `nix profile list` で rex の Store paths を確かめ、`nix profile remove /nix/store/…-rex-1.0.1` のように store path を指定して外す。home-manager が入れる rex と `bin/rex` が重ならないようにするためである。
4. `just update mei-ubuntu` を実行する。
5. mei-ubuntu で `systemctl --user is-active rex` が `active` を返し、Mac から `rex hosts check TailUbuntu` が `reachable` を返すことを確かめる。

rex が `nix profile` に残ったまま手順 4 を実行すると、switch が失敗する。
このとき home-manager が入れたコマンドは、`just` と `home-manager` も含めてすべて PATH から消える。
home-manager の switch は、プロファイルから古い `home-manager-path` を外してから、新しい `home-manager-path` を入れる。
新しいほうは、`bin/rex` が `nix profile` の rex と重なるので入らない。
古いほうは外れたまま戻らない。
2026-12-09 の移行では手順 3 が済まないまま手順 4 を実行し、mei-ubuntu の `~/.nix-profile` には `nix profile` で入れた rex だけが残った。

この状態から戻すときは、手順 3 で古い rex を外してから、新しい世代の home-path にある `just` で手順 4 をやり直す。

```bash
PATH="$(readlink -f ~/.local/state/nix/profiles/home-manager/home-path)/bin:$PATH" just update mei-ubuntu
```

switch はパッケージを入れるより前に home-manager の世代を切り替える。
そのため、失敗したあとも `~/.local/state/nix/profiles/home-manager` は新しい世代を指しており、その home-path に `just` と `home-manager` がある。

## rxsh でホストのセッションを開く

`rxsh` はホストのセッションを開き、Rex のアプリの表示をそのセッションに切り替える bash の関数である。
定義は `modules/configs/rex.bash` にあり、.bashrc が読み込む。
`rxsh TailUbuntu` は TailUbuntu で `TailUbuntu` というラベルのセッションを開く。
そのセッションがなければ作り、あれば作らずにそのまま開く。
`-s <name>`（`--session <name>`）を付けると、ラベルが `<host>/<name>` のセッションを開く。
ホストを省くと、fzf で `rex hosts` のホストを選ぶ。
ホストの名前は Tab で補完できる。

rxsh は Mac の Rex のペインで実行し、`rex hosts` のホストが 1 つのときだけ動く。
アプリの表示をホストに移す操作（`client.host.switch`）は行き先を指定できないので、ホストが 2 つ以上あると、表示がどのホストに移るかを rxsh が決められないからである。
ホストが 2 つ以上あるときは、サイドバーからセッションを開く。
アプリがそのホストに接続していないときも rxsh は止まるので、先にアプリのサイドバーでそのホストを開く。
CLI からアプリを操作するので、Rex の Settings > General で Remote Control を有効にしておく。

rxsh は手元のアプリのクライアントに `client.host.switch` を送ってアプリの表示をホストに移し、そのあとでホスト側のアプリのクライアントに `session.select` を送る。
`session.select` はアプリの表示が向いているサーバーのセッションしか選べないので、この順に送る。
`session.select` が失敗しても、rxsh は失敗を検出できない。
失敗はアプリのダイアログにだけ表示され、rex コマンドは 0 を返すからである。
いずれも 2026-12-09 に Rex.app 1.0.1-preview.2 で確かめた。
同じ日に測ると、セッションを作るときは 3.8 秒、既存のセッションを開くときは 2.5 秒かかった。

## hiroen で変更と履歴を見る

ctrl+q g を押すと、選んでいるペインのリポジトリの状態を hiroen で表示する。
hiroen は、ウィンドウの上に重ねて浮かせたペインで開く。
上から、変更、コミット履歴、ブランチ、worktree の順に並ぶ。
もう一度 ctrl+q g を押すか、q を押すと閉じる。
コマンドパレットの Toggle Git Overview も同じ動きをする。
git で管理していないディレクトリのペインでは、代わりに DiffDeck が開く（次の節）。

↑ と ↓ で行を選び、→ を押すと、同じペインの中でファイルの差分、コミットの詳細、ブランチや worktree の中身に切り替わる。
← か Esc で元の行に戻り、一覧で Esc を押すと閉じる。
Tab は次の見出しに移り、y は選んでいる行のパス、`パス:行`、SHA、ブランチ名のどれかをコピーする。
worktree の中身は、まだコミットしていない変更が一番上に並び、その下はブランチの中身と同じ形になる。

/ を押して文字を打つと、ファイル、コミット、ブランチ、worktree を名前や題名で絞り込む。
打った文字と見つかった件数は一番上の行に出て、検索の間はその下の線の色が変わる。
空白で区切った語は、すべて含むものだけが残る。
ファイルの行で → を押すと、そのファイルのページが開く。
上から、まだコミットしていない変更、そのファイルを変えたコミット、最後のコミットにある関数の順に並ぶ。
コミットの行で → を押すと、そのファイルの差分だけを表示する。
関数の行で → を押すと、その関数を変えたコミットだけが並び、もう一度 → を押すと、その関数の差分だけを表示する。
Nix のように hiroen が関数を拾えない言語では、関数の見出しは出ない。
← で戻ると絞り込みが残っていて、Esc で解ける。
最初の画面のほかでは、差分を除いて、その画面の行を絞り込む。

H を押すと、選んでいる行のファイルや関数の履歴が、名前を打たずに開く。
変更の一覧やコミットの詳細では、そのファイルのページが開く。
差分の中では、行が関数の中にあればその関数のページ、なければファイルのページが開く。
関数のページでもう一度 H を押すと、そのファイルのページに移る。
← で、H を押した行に戻る。

hiroen（<https://github.com/mei28/hiroen>）は自作の道具で、リポジトリを読むだけである。
コミットや fetch などの操作は持たないので、それらはシェルで行う。
表示は 5 秒以上の間隔で読み直し、読み取りに時間のかかるリポジトリや画面では間隔を延ばす。
読み直しを待たずに更新するときは r を押す。
? を押すと、今効いているキーの一覧を表示する。

行の移動には、標準の ↑、↓、j、k のほかに ctrl+n と ctrl+p も使える。
この 2 つは `.config/hiroen/config.toml` で足している。
キー、色、一覧に並べるコミットの件数、読み直しの間隔は、このファイルで変えられる。
書ける項目と標準の値は hiroen の README に載っている。
変更は、次に hiroen を開いたときから効く。
間違いがあると hiroen は起動せず、ファイル名と行番号と理由を表示する。

本体は `flake.nix` の入力 `hiroen` から取り、`modules/rex-tools.nix` が入れる。
版を上げるときは、次を実行する。

```sh
nix flake update hiroen
just update babalab-mac
```

git は 2.45.1 以上が要る。
`float.lua` はログインシェルを通さずに hiroen を起動するので、使われる git は `float.lua` の `PATHS` にある場所のものになる。

## DiffDeck で複数のリポジトリの変更を確かめる

hiroen は、git で管理していないディレクトリでは理由を出してすぐに終わる。
そのため、複数のリポジトリを置いた親ディレクトリのようなペインで ctrl+q g を押すと、DiffDeck が開く。
DiffDeck は、その下にあるリポジトリの、まだコミットしていない変更を並べて表示する。
DiffDeck も、ウィンドウの上に重ねて浮かせたペインで開く。
もう一度 ctrl+q g を押すか、DiffDeck で q を押すと閉じる。
リポジトリの中のペインでも、コマンドパレットの Toggle DiffDeck なら DiffDeck が開く。
DiffDeck の Esc は、差分を開いているときは一覧に戻り、一覧で押すと DiffDeck を閉じる。
一覧と差分の行き来には gitui と同じキーも使え、一覧のファイルで → を押すと差分を開き、差分で ← を押すと一覧に戻る。
g と G は、一覧では先頭と末尾の行へ、差分では先頭と末尾へ移る。
差分を横にずらすキーは shift+← と shift+→ である。

DiffDeck（<https://github.com/sab1tm/diffdeck>）は渡したディレクトリの下にある git リポジトリを探す。
見つけたリポジトリごとに、まだコミットしていない変更を表示する。
表示するのは HEAD と作業ツリーの差と新しいファイルで、ステージ済みかどうかは区別しない。
ファイルが変わるたびに表示を更新し、ファイルには書き込まない。
上の階層はたどらないので、リポジトリのサブディレクトリを渡すと何も表示しない。

そのため、`diffdeck.lua` は、ペインで動いているプログラムの作業ディレクトリから git リポジトリの最上位を求めて、DiffDeck に渡す。
サブディレクトリにいても、リポジトリ全体の変更が出る。
Claude Code のペインでは Claude Code が作業しているリポジトリが、niwashi の worktree のペインではその worktree が対象になる。
git で管理していないディレクトリのペインでは、そのディレクトリをそのまま渡す。
複数のリポジトリを置いた親ディレクトリで Claude Code を動かしているペインなら、その下のリポジトリがすべて並ぶ。
そのまま渡すのは git が「not a git repository」と答えたときだけで、git がほかの理由で失敗したときはエラーを出す。
ホームのような大きなディレクトリで押すと、DiffDeck はその下のディレクトリとファイルをすべて走査して監視する。

DiffDeck の本体は `modules/rex-tools.nix` が入れる。
このモジュールには Rex のペインで動かすプログラムをまとめてあり、Rex を使うホストだけが読み込む（今は babalab-mac だけ）。
Rex 本体と同じ場所に置かないのは、babalab-mac の Rex が手で入れたアプリで、nix の設定に Rex 本体の置き場所がないからである。
一覧の Esc で閉じる動きは `pkgs/diffdeck-esc-quits.patch` で、gitui と同じキーは `pkgs/diffdeck-gitui-keys.patch` で足した。
元の DiffDeck の Esc は差分を閉じるだけで、差分の ← と → は横にずらすキーだった。
版を上げる手順は、`pkgs/diffdeck.nix` の先頭のコメントにある。
新しい版でどちらかのパッチが当たらないとビルドが止まるので、そのときはそのパッチを作り直す。

dotfiles で開くと、下の行に「Limited file watching · retry every 15s」と出る。
監視できなかったディレクトリがあり、そこだけは 15 秒ごとに読み直すという表示である。
リンク先のないシンボリックリンク（`.claude/debug/latest` など）を含むディレクトリで、監視の登録に失敗していると考えられる。
DiffDeck の監視（macOS の kqueue）はディレクトリの中のファイルを一つずつ開くので、開けないリンクがあるとそのディレクトリの登録が失敗するからである。
この原因は確かめていない。
それ以外の動きは、2026-12-14 に DiffDeck 0.1.3 と Rex.app 1.0.1-preview.2 で確かめた。
開いて閉じる動きは、2026-12-21 に Rex.app 1.0.1（build 2429）でも確かめた。
2026-12-17 に入ったこの版では `rex.block(id)` が呼べなくなったので、`float.lua` は `rex.block.call` と `block.close` を使う。
パッチで足したキーの動きは、パッチを当てた DiffDeck のソースにキー入力を送るテストで確かめた（テストは dotfiles に残していない）。

## Poppo で集中時間とエージェントの稼働を記録する

Poppo（<https://github.com/nwiizo/poppo>）はメニューバーに常駐するポモドーロタイマーである。
集中している時間と一緒に、Rex のペインで Working と報告されたエージェントの数と区間を記録する。
`poppo` コマンドからも同じタイマーを操作でき、記録は `poppo report --markdown` で書き出せる。

Poppo は `nix-darwin/hosts/babalab-mac.nix` が Homebrew の cask（`nwiizo/tap/poppo`）として入れる。
Rex を使うのが babalab-mac だけなので、sbi-mac も読む `config/homebrew.nix` には書いていない。
配布版は Apple の公証を受けていない。
上流の README によると、macOS が初回の起動を止めることがあり、そのときはシステム設定の「プライバシーとセキュリティ」で許可する。
darwin の設定を適用すると、`homebrew.onActivation.upgrade` によって Poppo も新しい版に上がる。
上流の README は更新の前に Poppo を終了するよう求めているので、新しい版が出ているときは適用の前に Poppo を終了しておく。

Poppo は Rex.app に同梱の rex コマンドを、サーバーを起動しない指定（`--autostart=false`）で呼ぶ。
呼び出すのは状態の照会とイベントの購読、ペインを開くときのフォーカスの移動とセッションの切り替え（`session.select`）である。
ペインに文字を入力する呼び出しはない。
初期設定では全セッションが記録の対象で、Rex に登録したホスト（TailUbuntu）にも約 1 分ごとに照会する。
照会して得たペイン名と端末タイトルは `~/Library/Application Support/Poppo/state.json` に保存する。
Poppo の設定も計測履歴と同じこのファイルに入るので、dotfiles では管理していない。
rex の呼び出しは v0.1.1 のソースで確かめ、照会の間隔は上流の README による。

### 休憩の合図を画面に出す

Poppo の合図は休憩の始まりと終わりに鳴るカッコウ音だけで、音量は 0.65 に固定されている（v0.1.1 のソースで確かめた）。
音に気づかないときのために、Hammerspoon の `.hammerspoon/poppo.lua` が同じ時点を画面にも出す。
`poppo.lua` は Poppo の `state.json` を `hs.pathwatcher` で監視し、合図を出すかどうかを `.hammerspoon/poppo_core.lua` で判定する。
合図を出すのは、休憩が始まったときと、休憩が最後まで終わったときである。
手動で止めた休憩には出さない。
どちらも Poppo のカッコウ音が鳴る条件に合わせてある。
Hammerspoon を再読み込みした時点の状態には合図を出さず、枠だけを今の状態に合わせて出す。

`poppo.lua` の先頭の `CONFIG` で、次の 3 種類の合図を 1 つずつ有効・無効にする。
変えたら alt+ctrl+r で Hammerspoon を再読み込みする。

- `overlay`：すべての画面に暗い幕をかけ、大きな文字で知らせる。休憩の始まりは緑、休憩明けは黄色で示す。幕はクリックか Esc で閉じるまで残る。
- `border`：休憩の時間が進んでいるあいだ、すべての画面の縁に緑の枠を出す。一時停止しているあいだ（Poppo のメニューバーに「中断」と出ているとき）は消す。
- `notification`：通知センターに出す。画面に出た通知を閉じるまで残したいときは、システム設定の「通知」で Hammerspoon の通知の表示形式を変える。

`init.lua` は `/Applications/Poppo.app` があるときだけ `poppo.lua` を読み込む。
`.hammerspoon` は sbi-mac にも配られるが、Poppo を入れているのは babalab-mac だけだからである。
`state.json` は Poppo の内部の形式で、公開された仕様ではない。
Poppo の更新で `poppo.lua` が読む項目が変わると、`poppo.lua` はどの項目が合わないかを画面に出してエラーで止まる。
`init.lua` は alt+ctrl+r を登録してから `poppo.lua` を読み込むので、このときも再読み込みはできる。
判定は `poppo_core.lua` を LuaJIT で読み込む使い捨てのテストで確かめた（テストは dotfiles に残していない）。
