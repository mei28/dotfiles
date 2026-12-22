# niwashi の概要

`niwashi` は一つの依頼を互いに重ならない 2〜4 本のタスクに分け、タスクごとの worktree とエージェントで同時に進めるスキルである。
手順そのものは `.claude/skills/niwashi/SKILL.md` にだけ書く。
このファイルには、手順に書いていないこと（何をどこが担うか、ファイルの置き場所、使う環境）をまとめる。

## 担当の分け方

| 担当 | 受け持つこと |
|---|---|
| bonsai | worktree の作成、命名、削除（`docs/bonsai.md`） |
| herdr または Rex | エージェントを動かす場所を開く、起動する、指示を送る、状態と画面を読む、閉じる |
| 親のセッション | 分解、指示、見守り、収穫、統合 worktree での merge とテスト、取り込み先への反映 |
| タスクのエージェント | 自分のタスクの作業と、自分のタスクブランチへのコミット |
| 利用者 | 承認表、統合する前の承認、衝突の扱い、取り込み方、片づけ、承認待ちのエージェントへの答え |

issue と PR の扱いは `issue-driven` スキルに従う。

## 環境の選び方

herdr の中（`HERDR_ENV=1`）なら herdr を、そうでなく Rex の中（`REX_BLOCK` がある）なら Rex を使う。
herdr を Rex の中で動かしているときは、両方の変数がそろうが、herdr を使う。
個々のエージェントの状態を検出しているのは herdr で、Rex に見えているのは herdr の画面全体だけだからである。
どちらでもなければ、niwashi は止まる。

環境ごとのコマンドは参照ファイルに分けてある。
新しい環境を足すときは、参照ファイルと状態スクリプトを一組足す。
ほかの環境と同じ七つの操作（`open`、`start`、`send`、`read`、`keys`、`status`、`close`）のコマンドを、参照ファイルに書く。
状態スクリプトは、下の表にある終了コードの約束を守る。

| 環境 | 参照ファイル | 状態スクリプト | 対象にできるエージェント |
|---|---|---|---|
| herdr | `references/herdr.md` | `scripts/herdr-status.sh` | herdr が検出できる種類（claude、codex、opencode、agy など） |
| Rex | `references/rex.md` | `scripts/rex-status.sh` | OSC 7501 で状態を報告する種類（claude と codex） |

Rex では 1 回の並列作業につき Rex のセッションを一つ作り、worktree ごとにタブを並べる。
herdr では worktree ごとに workspace を一つ開く。
`codex-implement` の監督レーンも、同じ参照ファイルを使う。

## ファイルの置き場所

| パス | 役割 |
|---|---|
| `.claude/skills/niwashi/SKILL.md` | 手順 |
| `.claude/skills/niwashi/references/{herdr,rex}.md` | 環境ごとのコマンド |
| `.claude/skills/niwashi/scripts/{herdr,rex}-status.sh` | エージェントの状態を読む。終了コードで、全員落ち着いた（0）、作業中のまま時間切れ（2）、人の答えが要る（3）、失敗（1）を返す |
| 親のリポジトリーの `.tmp/niwashi/ledger.md` | 台帳。中断から戻るときは、これと環境の一覧と `gh` から状態を組み直す |
| 各 worktree の `.tmp/niwashi/brief.md` | 親がタスクのエージェントに渡す指示 |
| 各 worktree の `.tmp/niwashi/report.md` | タスクのエージェントが終わったときに書く報告 |

niwashi は事前点検で `.tmp` が git に無視されていることを確かめるので、指示と報告はコミットされない。

## 進め方の要点

細部は SKILL.md にある。
以下には手順を読んでも理由がわかりにくい決定だけを残す。

- 指示と報告はファイルで受け渡し、端末には一行の合図だけを送る。改行が TUI に送信として届く問題を避けられるうえ、エージェントを起動し直して会話が消えても、指示を送り直さずに済む。
- 統合用の worktree にはエージェントを常駐させない。merge とテストは親が行い、つなぎ目の修正や衝突の解消が要るときだけ、利用者の承認を得てエージェントを起こす。
- 見守りはバックグラウンドで行い、知らせるのは承認待ち、全員の完了、30 分の停滞の三つだけにする。承認待ちには、利用者がそのペインで直接答える。
- 承認表を承認すると、issue と worktree を作ってよいことになる。タスクのエージェントは AGENTS.md のとおり、聞かずにタスクブランチへコミットする。統合ブランチへの merge、push、PR の作成は、それぞれ別に承認を取る。
- 統合 PR のコミットに構造の変更（`refactor`）と振る舞いの変更（`feat`、`fix`、`perf`）の両方があれば、squash せず merge commit で取り込む。
