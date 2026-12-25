# スキルの上流

上流から取り込んだスキルとプラグインと、取り込んだ時点の版の一覧である。
`just skills-upstream` が下の表を読み、上流が変わったかどうかを一行ずつ表示する。
表示は判断の材料にとどめ、取り込むかどうかは毎回人が決める。
取り込んだら、同じコミットで `pin` と `imported` を更新する。

`kind` ごとの確かめ方は次のとおりである。

| kind | `source` と `path` | `pin` | 変わったとみなす条件 |
|---|---|---|---|
| `github-path` | `owner/repo` とその中のパス | コミットの sha の先頭 | そのパスに触れた最新のコミットが `pin` でない |
| `github-release` | `owner/repo` | タグ | 最新のリリースのタグが違う |
| `gist` | gist の id | リビジョンの先頭 | 最新のリビジョンが違う |
| `url-sha256` | URL | 本文の sha256 | 本文の sha256 が違う |
| `rex-stub` | （使わない） | スタブの版 | `rex skill setup` が書くスタブと `.claude/skills/rex/SKILL.md` が違う。Rex の中で実行する |

## 追っている上流

| skill | kind | source | path | pin | imported |
|---|---|---|---|---|---|
| grill-me | github-path | mattpocock/skills | skills/productivity/grilling | 72188b29 | 2026-12-08 |
| grill-me | github-path | mattpocock/skills | skills/productivity/grill-me | fcf00715 | 2026-12-08 |
| marimo-notebook | github-path | marimo-team/skills | skills/marimo-notebook | 06770e79 | 2026-08-20 |
| herdr | github-release | herdrdev/herdr | - | v0.9.5 | 2026-12-08 |
| japanese-tech-writing | gist | fd287c3133457c4fd8f5601d34aa817d | - | 8f2d5761 | 2026-10-21 |
| japanese-tech-writing | url-sha256 | https://imoz.jp/humanizer.ja.txt | - | 3c73f4120d759f48e6cbe56c56dd747e7a8ed3500644c3f8264b54bf6b16ae7b | 2026-12-08 |
| tech-writing | url-sha256 | https://imoz.jp/humanizer.en.txt | - | 57885b973daf362ae6f2c3655d79089081af8b698a4ed3f4716b040a1fbf5008 | 2026-12-08 |
| japanese-tech-writing | github-path | nwiizo/suiko | skills/suiko/references | d8b3d461 | 2026-12-25 |
| japanese-tech-writing | github-release | nwiizo/suiko | - | v0.5.0 | 2026-12-25 |
| japanese-tech-writing | github-path | nwiizo/suiko-eval | eval | 9da922e7 | 2026-12-08 |
| japanese-tech-writing | github-release | p1ass/textlint-rule-preset-ai-words-ja | - | v1.2.1 | 2026-10-21 |
| rex | rex-stub | Rex | - | 2 | 2026-12-08 |
| pstack | github-path | cursor/plugins | harness/pstack/claude-code | aa9d1dfe | 2026-12-19 |

各行の取り込み先は次のとおりである。

- grill-me：二つの上流（`grilling` と `grill-me`）を一つのスキルにまとめた。ローカルで変えた点は `grill-me/SKILL.md` の Sources にある。
- marimo-notebook：上流のスキルをそのまま置いている。
- herdr：`herdr/SKILL.md` は上流の `skills/herdr/SKILL.md` と同じものである。本体の版は `flake.nix` で固定している。
- japanese-tech-writing と tech-writing：取り込みの記録は `japanese-tech-writing/references/third-party-notices.md` と `upstream-humanizer.md` にある。suiko と ai-words-ja の CLI と辞書は nix（`.config/nix/pkgs/`）で固定している。
- japanese-tech-writing の gist（k16shikano）：2026-12-25 に 7 項目と整形だけを残したが、更新は追い続ける。変わったら、木下・本多と humanizer が扱わない規則が増えたかを見る。
- japanese-tech-writing の suiko：`references/` の `write-rationale.md` は取り込んでいない。コミットメッセージと PR の書き方で、手元では `AGENTS.md` が決めている。
- japanese-tech-writing の ai-words-ja：1.2.2 は GitHub のリリースだけで、npm には 1.2.1 までしかない（2026-12-25）。npm に出たら上げる。
- rex：`rex skill setup` が書くスタブをそのまま置いている。本文は Rex 本体が毎回出すので、追うのはスタブ自体の版だけである（`docs/rex.md`）。
- pstack：skills には置かず、Claude Code のプラグインとして babalab-mac・mei-ubuntu・qia-aws だけで読み込む。版は `.config/nix/home-manager/modules/pstack.nix` の `rev` で固定していて、`pin` はその先頭 8 文字である。更新の手順もこのファイルにある。

## 未導入の候補

上流にあるが、まだ入れていないスキルである。
必要になったときに入れる。

| 上流 | スキル | 内容 |
|---|---|---|
| marimo-team/skills | jupyter-to-marimo | Jupyter のノートブックを marimo に変換する |
| marimo-team/skills | marimo-batch | ノートブックを定期実行できる形に整える |
| marimo-team/skills | anywidget | marimo で使う独自のウィジェットを作る |
| marimo-team/skills | wasm-compatibility | ノートブックが WASM で動くかを確かめる |
