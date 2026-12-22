# niwashi の概要

`niwashi` は並列の作業の owner を、ユーザーが見える場所で動かすスキルである。
タスクごとに bonsai の worktree を一つ作り、herdr か Rex のタブでエージェントを一人動かす。
何を並列にし、どう確かめ、どの形で PR にするかは呼び出し側が決める。pstack のあるホストでは pstack のプレイブックが、ないホストではユーザーの依頼が決める。
手順そのものは `.claude/skills/niwashi/SKILL.md` にだけ書く。
このファイルには、手順に書いていないこと（何をどこが担うか、ファイルの置き場所、使う環境）をまとめる。

## 担当の分け方

| 担当 | 受け持つこと |
|---|---|
| 呼び出し側 | 何を並列にするか、各ブランチの確かめ方、PR の形。pstack のプレイブック（`CLAUDE.md` の pstack の節）か、pstack のないホストではユーザーの依頼 |
| bonsai | worktree の作成、命名、削除（`docs/bonsai.md`） |
| herdr または Rex | エージェントを動かす場所を開く、起動する、指示を送る、状態と画面を読む、閉じる |
| 親のセッション | 起動前の一覧、指示、見守り、受け取り、タスクごとの PR の作成 |
| タスクのエージェント | 自分のタスクの作業と、自分のタスクブランチへのコミット |
| 利用者 | 起動前の一覧の承認、push と PR の承認、衝突の扱い、片づけ、承認待ちのエージェントへの答え |

issue と PR の扱いは `issue-driven` スキルに従う。

pstack は、Claude Code では owner を `Agent` の worktree で起動する（pstack の `docs/harness/claude-code.md`）。
niwashi は、その起動を bonsai の worktree と herdr・Rex のタブに読み替える役を受け持つ。
結果をすぐ親に返す短い並列（実装の委譲、arena、swarm、interrogate、検証役）は、`Agent` のまま動かす。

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

`poteto` は pstack の poteto-mode でタスクを進める Claude Code の子である。
起動は `claude` と同じで、指示の一行と brief だけが違う。
pstack のあるホストでは、Claude の子の既定を `poteto` にする。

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
- 契約（`.tmp/<slug>-contract.md`）は親の `.tmp` にあり、worktree からは見えない。そのため、親がタスクに要る部分を brief に写す。
- `poteto` の子は最初に pstack の `worker.md` を読む。そこで brief で、worker.md の規則（PR を開く、人に聞かずに決める）と、プレイブックの最後に PR を開く手順を、文字どおり上書きする。worker.md は、指示が文字どおり上書きしたときにしか従うのをやめないからである。
- 見守りはバックグラウンドで行い、知らせるのは承認待ち、全員の完了、30 分の停滞の三つだけにする。承認待ちには、利用者がそのペインで直接答える。
- 起動前の一覧を承認すると、issue と worktree を作ってよいことになる。タスクのエージェントは AGENTS.md のとおり、聞かずにタスクブランチへコミットする。push と PR の作成には、それぞれ承認が要る。push と `gh pr create` を一つのコマンドにして、確認を一回で済ませる。
- PR はタスクごとに一つ開き、trunk に向ける（pstack の Autopilot-stack と同じ形）。統合用のブランチは作らない。PR が小さくなり、ほかの PR を待たずにマージできるからである。ブランチどうしの組み合わせはマージの前に最新の trunk の上で確かめる。
