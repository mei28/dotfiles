# bonsai 運用ガイド

bonsai は git worktree を作り、名前を付け、片づける自作のツールである（`github:mei28/bonsai`）。
AGENTS.md の Git Workflow は、worktree を使うときは bonsai を通すと決めている。
並列作業の `niwashi` スキルも、worktree の作成と削除をすべて bonsai に任せる。
内容は bonsai 0.1.5 で確かめた。

## 構成

- 本体は flake input の `bonsai` で、`profiles/development.nix` が入れる。
- リポジトリーごとの設定は `.bonsai.toml` に書く。`worktree_dir = ".bonsai"` で、worktree の置き場所を `.bonsai/<branch>` にする。
- `.bonsai` と `.tmp` は `modules/git.nix` の `ignores` に入っている。worktree をリポジトリーの中に置いても、git の追跡対象にはならない。
- shell 統合は `.bashrc` の `eval "$(bonsai shell-init bash)"` で読み込む。bash 以外の shell を使うときは、`bonsai shell-init zsh` などを同じ要領で読み込む。

## コマンド

| コマンド | 役割 |
|---|---|
| `bonsai init` | リポジトリーに `.bonsai.toml` を作り、`.gitignore` に `.bonsai/` を足す |
| `bonsai add -c <branch> --base <base>` | ブランチを作って worktree を足す |
| `bonsai list` | worktree の一覧。`--porcelain`、`--status`、`--names-only` がある |
| `bonsai cd <worktree>` | worktree へ移動する。`@` は main、`-` は直前の worktree |
| `bonsai status [worktree]` | worktree ごとの git status |
| `bonsai remove <worktree>` | worktree を消す。`--with-branch` でブランチも消す |
| `bonsai prune` | マージ済み（`--merged`）や放置された（`--stale N`）worktree をまとめて消す |
| `bonsai rename <old> <new>` | ブランチ名の変更とディレクトリーの移動を同時に行う |

典型的な流れは次のとおりである。

```bash
bonsai add -c feat-x --base main   # .bonsai/feat-x に worktree ができる
bonsai cd feat-x                   # 対話 shell ではそこへ移る
# 作業してコミット
bonsai cd @                        # main worktree へ戻る
bonsai remove feat-x               # 片づける
```

## 初期化されているかの確かめ方

初期化済みかどうかは、`.bonsai.toml` があるかで判断する。
未初期化のリポジトリーでも `bonsai list` は通常どおり一覧を表示し、`bonsai add` になって初めて失敗するからである。
`bonsai init` はリポジトリーを変えるので、確認してから実行する。
`bonsai init --dry-run` でも 0.1.5 では実際に書き込むので、下見には使えない。

## `bonsai cd` の出力をスクリプトで受け取る

shell 統合を入れると、`bonsai` はバイナリーではなく関数になる。
この関数は第一引数が `cd` のときだけ、バイナリーが出力したパスを `builtin cd` に渡す。
子プロセスは親の shell のカレントディレクトリーを変えられないので、この迂回が要る。

その結果、スクリプトの中で `bonsai cd` の出力を受け取ろうとすると空になる。
関数はパスを出力せず、移動してしまうからである。

```bash
$ WT=$(bonsai cd docs-herdr);         echo "[$WT]"
[]
$ WT=$(command bonsai cd docs-herdr); echo "[$WT]"
[/Users/mei/dotfiles/.bonsai/docs-herdr]
```

パスを値として使うときは `command bonsai cd` と書く。
ヘルプを読むときも同じで、`bonsai cd --help` はヘルプの文字列そのものへ `cd` しようとして `File name too long` で失敗する。
`command bonsai cd --help` と書けば読める。
関数が挙動を変えるのは `cd` サブコマンドだけで、それ以外は `command bonsai "$@"` にそのまま渡る。

## トラブルシュート

- `bonsai cd` の結果が空になる、`bonsai cd --help` が `File name too long` で失敗する：上の節のとおり、`command bonsai cd` を使う。
- `bonsai remove` が未コミットの変更で止まる：中身を確かめてから `--force` を付ける。ブランチも消すなら `--with-branch` を付ける。
- herdr や Rex のタブを閉じても worktree が残る：worktree の持ち主は bonsai なので、`bonsai remove <branch>` で消す。
