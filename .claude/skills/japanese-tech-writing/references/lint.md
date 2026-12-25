# 機械 lint の手順と指摘の扱い

textlint と suiko で日本語の原稿を検査し、指摘を一つずつ「直す」か「残す（理由）」に仕分ける。指摘は候補であって命令ではない。機械にやらせるのは網羅で、直すかどうかの判断は文脈を読んで決める。

指摘の回数は、見直す箇所を探すために使う。指摘をなくすこと自体を目的にせず、検出器の点数を下げるために不揃いな文や誤りを足さない。推敲の手順全体は `revision.md` にあり、lint はその一部である。

## 必要なツール

`scripts/lint.sh` は PATH 上の実行ファイルを呼ぶだけで、無ければエラーで止まる。導入は nix home-manager の `.config/nix/home-manager/modules/ja-lint.nix`（`profiles/base.nix` から読むので全ホスト共通）で、`just update <host>` で入る。

| ツール | 版 | 由来 | 用途 |
|---|---|---|---|
| `suiko` | 0.5.0 | `.config/nix/pkgs/suiko.nix`（GitHub release のビルド済みバイナリ） | 翻訳調、反復、文長、文書構造、読解負荷、言い換えによる意味の変化 |
| `textlint` | 16.2.1 | `.config/nix/pkgs/textlint-ja/`（`buildNpmPackage`。下の 2 プリセットを同梱し、`--rules-base-directory` を焼き込んだ wrapper） | 2 プリセットの実行系 |
| `textlint-rule-preset-ai-words-ja` | 1.2.1 | 同上 | AI 以後に増えた語 55 語、短い主題の読点 |
| `@textlint-ja/textlint-rule-preset-ai-writing` | 1.7.2 | 同上 | 太字ラベル付き箇条書き、誇張語、強調の型、コロン接続、技術文書の言い回し |
| `pandoc` | nixpkgs | `pkgs.pandoc` | `.tex` を Markdown に変換する |

nix の `textlint` は同梱の 2 プリセット専用で、他のルールは解決しない。版を上げるときは、suiko は `suiko.nix` の `version` と 4 つの hash（release の `.sha256` を `nix hash convert --hash-algo sha256 --to sri` で変換）、textlint は `package.json` を直して `npm install --package-lock-only --ignore-scripts` でロックを作り直し、`nix run nixpkgs#prefetch-npm-deps -- package-lock.json` で `npmDepsHash` を差し替える。`nix build .#suiko` と `nix build .#textlint-ja` で単体確認できる。

nix を使えない環境では手動で入れる。textlint はプリセットを設定ファイルの位置からは解決しないので、3 パッケージを同じ prefix に入れる（`npm i -g textlint@16.2.1 textlint-rule-preset-ai-words-ja@1.2.1 @textlint-ja/textlint-rule-preset-ai-writing@1.7.2`）。suiko は `cargo install suiko --locked`（Rust 1.97 以上）かビルド済みバイナリ。二重に入れない。PATH では `~/.cargo/bin` と `~/.npm-global/bin` が `~/.nix-profile/bin` より先に来るので、手動導入分が残っていると nix 側は使われない。

## いつ実行するか

日本語の散文をファイルに書き出して人に渡すとき。原稿、論文本文、共有する文書、`.tmp/*.md` の設計メモが対象で、チャットの返答と handoff の `.tmp/progress.md` は対象外。kenq でユーザーの原稿を推敲したときは、直した後の版にかける。ユーザーが書いた文に出た指摘も区別せず、同じ基準で判断する。

## 実行

```sh
~/.claude/skills/japanese-tech-writing/scripts/lint.sh <file>...
~/.claude/skills/japanese-tech-writing/scripts/lint.sh --genre essay <file>   # 読み物のときだけ
```

`just ja-lint <file>...` でも同じ。受け付けるのは `.md` `.markdown` `.txt` `.tex`。設定は `.textlintrc.json` と `.suiko.toml` の一つずつで、ジャンル別の許可リストは持たない。`--genre` を省くと `.suiko.toml` の `tech` が使われる。

`.tex` は pandoc で Markdown に変換した一時ファイルに検査をかける。日本語文末の半角「.」「, 」と全角「．」「，」は「。」「、」に直してから渡す。suiko の文分割が `。！？` しか見ないためで、直さないと段落全体が一文と数えられて文長と反復の指摘が壊れる。元ファイルは変更しない。指摘の行番号は変換後のファイルのものなので、抜粋で元の箇所を探す。

ツールが無いとき、スクリプトは `not found on PATH` で止まる。導入してから続ける。目視の点検で代用しない。

## 出力の読み方

textlint は `path:line:col: message [Warning/ruleId]` の一行形式で出る。ruleId は `ai-words-ja/no-ai-words`、`ai-words-ja/no-short-topic-comma`、`@textlint-ja/ai-writing/<rule>` のいずれか。`.textlintrc.json` では全ルールを severity `warning` にしてあるが、`ai-tech-writing-guideline` はこの指定を無視して `[Error/ruleId]` で出す。Warning と Error は重みの違いではない。textlint は Error の指摘があると exit 1 を返し、ルールが一つも読み込めないときも同じ exit 1 を返す。そこで `lint.sh` は `--output-file` で結果を一時ファイルに書かせる。このとき textlint は指摘があっても exit 0 を返すので、0 以外はすべて実行エラーとして止める。

suiko は件数、カテゴリ別の内訳、`[warn] L12 (category)` に続く該当箇所と説明、最後に読解負荷のブロックを出す。読解負荷（長い一文、読点のない長文、漢字の連続、二重否定、「の」の連鎖、長い連体修飾節）は AI 臭とは別の観点で、既存の規範「文の内側」に従って直す。

0.4 系の suiko は、かつて `--experimental` を付けないと出なかった規則も、オプションなしで出す。`--json` の出力では、指摘ごとに `family`（規則の系統で、文書全体の傾向を示す指摘は `profile`）と `confidence`（high / medium / low）が付く。先に直すとよい上位の指摘は、`--json` では `first_fixes` に、テキストの出力では「まず直す候補」に出る（0.4.2 から）。`antithesis_repetition` は文書全体の件数をまとめた一件になり、箇所ごとの「〜ではなく〜」は `negated_contrast` として出る。

0.4.4 で、確度が low の規則が増えた。
`negation_repetition`（打ち消しで終わる文の多さ）、`dash_insertion` と `dash_list_ending`（ダッシュ）、`copy_comma_noun`（読点と短い名詞で止める文）は、本スキルの規範と同じ向きである。
`bare_verb_chain`（主語も目的語もない動詞の列）と `stock_expression`（「多岐にわたる」「が求められている」）は、誰が何をするのか、何が多岐にわたるのかを書けるかで判断する。
`trailing_colon`（行末のコロン）は textlint の `no-ai-colon-continuation` と重なる。

両ツールが同じ箇所を指すことがある。一件として扱い、同じ修正を二度当てない。重なる組み合わせは、suiko の `bullet_bold_label` / `hype_expression` と textlint の `no-ai-list-formatting` / `no-ai-hype-expressions`、suiko の `translationese` と textlint の `ai-tech-writing-guideline`（「〜することができる」）、suiko の `short_topic_comma` / `short_subject_comma` と textlint の `no-short-topic-comma`。`short_object_comma`（短い目的語の後の読点）と、0.4.3 で文の途中の読点まで調べるようになった読点の規則は、本スキルの読点の規範（`sentence.md` の「読点」）と同じ向きで、その規範に照らして判断する。

定義の箇条書き `**用語**：説明` は本スキルの整形規範が指示する形だが、textlint の `no-ai-list-formatting` はこれを太字ラベルとして指す。「残す/規範上の指示」で記録する。

短い主題・主語・目的語の後の読点を「残す/規範上の指示」とするのは、後ろに長い修飾語が続いて係りが曖昧になる逆順のとき（`sentence.md` の「読点」の原則 2）と、強調のための自由な読点のときである。どちらなのかを台帳に添え、強調なら語順では示せない理由も書く。それ以外は直す。読点の指摘を直すときは、読点を外すだけで済ませず、長すぎる文を分けることも考える。

## 指摘の振り分け

suiko の `confidence` を、直すかどうかの最初の目安にする。

- 指摘が木下か本多の規則とぶつかるときは、二冊を採って「残す/規範上の指示」とする（`../SKILL.md` の「優先順位」）。
- high と medium の指摘は、その `family` の残す条件（`ai-syntax.md` と `ai-vocabulary.md` の各行、`ai-vocabulary.md` の「空句になりやすい言い回し」）に当たらない限り直す。
- low の指摘と、`family` が `profile` の指摘（文書全体の傾向）は、該当する行を読んでから決める。残すなら理由を台帳に書く。

どの段でも、直す割合に目標を置かない。

## 判断台帳

台帳には残した指摘と要確認の指摘だけを一行ずつ、チャットの返答に書く。ファイルにはしない。直した指摘は、推敲の報告にある修正の欄（`revision.md` の「報告の形」）にまとめるので、台帳には載せない。

```
- [残す/字義どおり] no-ai-words「検査」: 製造工程の検査を指す
- [残す/術語] translationese「〜することができる」: API 仕様の可能表現として正確さを優先
- [残す/規範上の指示] no-ai-list-formatting: 定義の箇条書き
- [残す/規範上の指示] no-ai-list-formatting: 担当と期限を拾い読みするためのラベル
```

理由の種類は、固有名詞、術語、字義どおり、文脈上必要、ジャンル上自然、規範上の指示。理由のない「残す」は書かない。

推敲（`revision.md`）で lint が指さない変更は、報告の修正の欄と提案の欄に載せる。構成の変更はファイルに入れず、提案の欄に「案」として残す。事実の訂正と未確認の主張は、ほかの行と分けて最後にまとめる。

```
提案
- [案/構成] 3 節と 4 節を入れ替える: 読者は手順を先に要るため

修正
- [言い換え] L18「最小化を図る」→「最小にする」: 動作を直接書く
- [留保を削った] L30「ただし全店を調べたわけではない」: 範囲を主張に含めたので不要
- [戻した] L41「把握する」→「理解する」: 改善を説明できないので元に戻した

事実の訂正
- L44 リリース年 2023 → 2024: 公式の変更履歴による

未確認
- L52「利用者の 8 割」: 出典を確かめられない。ユーザーの記述なので削らずに残した
```

文脈から決められない指摘は、直さずに「要確認」として残す。著者の語の選択が意図的に見えるとき、言い換えると意味が変わるとき、術語かどうかが本文だけでは決まらないときがこれにあたる。

```
- [要確認] no-ai-words「照合」L12: 認証の照合なら残す。比較の意味なら「比べる」に直す
```

要確認は収束してからまとめて聞く。指摘のたびに手を止めない。

- 5 件以下: AskUserQuestion の multiSelect で一回に聞く。選択肢は指摘ごとに「直す（案）」を示し、選ばれなかったものは残す
- それより多い: `.tmp/ja-lint-ledger.md` に次の形で書き出し、ユーザーが行末の `=> keep` を `=> change` か `=> change: <指示>` に書き換える。書き換えが戻ったら読み取って反映する

```
# ja-lint ledger: 原稿.md（2026-09-19）
- L12 no-ai-words「照合」: 認証の照合なら残す。比較なら「比べる」 => keep
- L40 negated_contrast: 4 箇所中 2 箇所を肯定文にする案。残り 2 箇所は論旨の核 => keep
```

答えを反映したら lint をもう一度回し、新しい指摘が出ないことを確かめる。台帳ファイルは作業が終わったら消す。

## 収束

出口は二つそろったときだけ。全指摘が「直した」「残す」「要確認」のいずれかに仕分け済みで、かつ直した結果を再実行しても新しい指摘が出ない。直したら必ず再実行する。要確認が残っていれば、その回答を反映した後にもう一度回す。

lint の収束は、推敲を終える条件（`revision.md` の「終える条件」）の片方である。もう片方は直すべき具体的な問題が残らず、さらに変えても改善を説明できないことである。

同じ指摘が二周続けて再発したら、その一文の言い換えを重ねない。段落の構造から書き直すか、理由を付けて残す。

## 一律に直さない

既にある文書を直すとき、同じ種類の修正を全箇所に当てると、その均質さが新しい AI 臭になる。直すことで読者の得が具体的に言える箇所だけを直す。直す割合や箇所の数に目標を置かない。口語のままの引用、矢印や略記、節ごとの不揃いは人が書いた痕跡であり、読解を妨げていない限り整えない。元文書が未決のまま置いている論点に、著者の見解を書き足さない。

## 信号の信頼度

指摘の重みは、suiko が指摘ごとに付ける `confidence` と `family` で判断する（上の「指摘の振り分け」）。

suiko の既定の規則はそのまま使う。自分で規則を書き足すことはしない（2026-10-21 の決定）。規則を外すのは、実際の文章で誤って当たるのを確かめたときだけで、外すときは `.suiko.toml` に理由を書く。いま外しているのは次の四つである。

- `nominal_ending`：体言止めがゼロだと疑う反転検出器で、地の文の体言止めを禁じる本スキルの規範と衝突する。
- `repeated_sentence_lead`：2026-07 の比較で人間の文書の 61% に当たった。
- `low_lexical_diversity_ttr`：文書の長さに左右される。
- `low_lexical_diversity_mtld`：2026-07 の比較で、どの閾値でも AI の文書を見分けなかった。

記録として、2026-07 時点の suiko と natural-japanese のコーパス比較（人間 103 文書、AI 81 文書）の結果を残す。上流はこの数値を、いまの版では再現できない過去の記録として扱っているので、判断の根拠にはしない。当時は `low_burstiness`（文長のメリハリがない）が AI 86% に対して人間 8〜16% で最も強く、人間の技術文書でも約 3 割に当たった。連体修飾の入れ子の個数は人間の文書の 85% に当たり、見分ける力がなかった。感嘆符と文頭の「また、」は AI 以後に減った側で、足しても引いても変わらない。

## 根拠

語彙の増加倍率は、Qiita の記事 7 万本を生成 AI 以前（2019〜2022 年）と 2026 年で比べた分析による。出現率の変化の例: 効く 2.0%→22.3%、〜した瞬間 0.9%→13.7%、実測 0.1%→7.2%、既定 0.5%→7.1%、入口 0.4%→6.8%、事故 0.3%→6.8%、疑う 0.5%→6.3%、土台 0.3%→5.5%、別物 0.4%→5.5%、切り分ける 0.5%→5.2%、混ざる 0.4%→4.9%、静かに壊れる 0.1%→4.9%、照合 0.3%→4.5%、潰す 0.3%→4.2%、見落とす 0.3%→4.1%、道具 0.3%→4.1%、落とし穴 0.3%→4.0%、定番 0.5%→3.6%、黙って捨てられる 0.1%→3.4%、要点 0.5%→3.2%、踏み込む 0.3%→2.7%、核心 0.07%→2.4%、定石 0.1%→1.8%。文書の形では、太字が 1,000 字あたり 1.26→3.83、箇条書きの割合 8.9%→16.4%、文中ダッシュ 0.043→0.426、「まとめ」見出し 12%→52%、です・ます 50%→66%、一文あたりの読点 0.63→0.95、漢字率 19%→24%。

これらは「AI 以後に増えた」であって「AI が書いた証拠」ではない。分析自体が、AI の影響と人間の模倣を区別できていないと注記している。

## 個人辞書に語を足す

嫌な語に気づいたら `ai-words.user.json` に項目を足し、`ai-vocabulary.md` の「Claude 自身の癖」に行を足す。辞書の形式はプリセットと同じで、`tokens` に kuromoji の品詞と基本形を並べる。一語が複数の形態素に割れるときは `surface_form` の列で書く。分割は次で確かめられる。

```sh
node -e 'require("kuromojin").tokenize("腑分けする").then(t=>console.log(t.map(x=>[x.surface_form,x.pos,x.basic_form])))'
```

## 前回との比較（任意）

```sh
suiko lint --config ~/.claude/skills/japanese-tech-writing/.suiko.toml --json <file> > "$TMPDIR/before.json"
suiko lint --config ~/.claude/skills/japanese-tech-writing/.suiko.toml --json --baseline "$TMPDIR/before.json" <file>
```

指摘が resolved / new / persisting に分かれる。suiko の版を上げたら、古い版で作ったベースラインは使えないので作り直す。作業ファイルはスクラッチパッドか一時ディレクトリに置き、終わったら消す。

言い換えで意味が変わっていないかは、`suiko diff <変更前> <変更後>` でも確かめられる（0.4.2 から）。数値、否定、モダリティ、因果、固有名詞が変わった箇所を指す（`revision.md` の点検の段階 5）。

## 出典と更新の確認先

取り込んだ元と、その時点の版。上流が更新されたら、右の欄のファイルに反映する。

| 元 | URL | 取り込んだもの（2026-09-19 に取り込み、2026-12-25 に追随） | 更新時に見直す先 |
|---|---|---|---|
| nwiizo/suiko | https://github.com/nwiizo/suiko （crates.io: https://crates.io/crates/suiko ） | CLI 0.5.0（nix、GitHub release）。`skills/suiko/references/` の translationese.md、forbidden-patterns.md（いまの題は「定型表現を読み直すときの判断」）、revision-guide.md、readability-antipatterns.md。CHANGELOG は https://github.com/nwiizo/suiko/blob/main/CHANGELOG.md | 新しい検出カテゴリは `ai-syntax.md` の表と `.suiko.toml` の `disabled_rules`。版は `.config/nix/pkgs/suiko.nix`。重みの扱いは本ファイルの「指摘の振り分け」 |
| nwiizo/suiko-eval | https://github.com/nwiizo/suiko-eval | `eval/technical-wording.md` と `eval/calibration.md`（もとは nwiizo/suiko にあった） | 本ファイルの「信号の信頼度」の記録と、`ai-vocabulary.md` の技術比喩の行 |
| coji/natural-japanese | https://github.com/coji/natural-japanese | suiko の元。references は同一。判断台帳とスイープ改稿の罠は `skills/natural-japanese/references/revision-guide.md` | 本ファイルの「判断台帳」「一律に直さない」 |
| p1ass/textlint-rule-preset-ai-words-ja | https://github.com/p1ass/textlint-rule-preset-ai-words-ja （npm: https://www.npmjs.com/package/textlint-rule-preset-ai-words-ja ） | 1.2.1。辞書 55 語（README の「検出する単語」表、`src/dictionary.ts`）、`no-short-topic-comma` | 語の追加・削除は `ai-vocabulary.md` の表。`.textlintrc.json` のオプション。版は `.config/nix/pkgs/textlint-ja/package.json` |
| textlint-ja/textlint-rule-preset-ai-writing | https://github.com/textlint-ja/textlint-rule-preset-ai-writing （npm: https://www.npmjs.com/package/@textlint-ja/textlint-rule-preset-ai-writing ） | 1.7.2。5 ルール（no-ai-list-formatting、no-ai-hype-expressions、no-ai-emphasis-patterns、no-ai-colon-continuation、ai-tech-writing-guideline） | ルールの追加は `.textlintrc.json`（severity を warning で明記する）。版は `.config/nix/pkgs/textlint-ja/package.json` |
| textlint | https://github.com/textlint/textlint | 16.2.1。`--config`、`--format unix`、`--rules-base-directory` の挙動 | 本ファイルの「必要なツール」の版 |
| Qiita 7 万記事の前後比較（nyosegawa） | https://nyosegawa.com/posts/qiita-writing-before-after-ai/ | 語彙の増加倍率、文書の形の変化（本ファイルの「根拠」） | 数値は「根拠」節、語の一覧は `ai-vocabulary.md` |

`SKILL.md` の規範の元になった k16shikano の gist は、取り込んだ版とあわせて `SKILL.md` の「出典」に載せている。MIT の表示は `third-party-notices.md` にある。
