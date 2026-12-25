# humanizer の取り込み記録

imos（今城健太郎）さんの推敲ルール humanizer を、このスキルと tech-writing へ取り込んだ記録である。
上流が更新されたか確かめるときと、ある規則の由来を調べるときに読む。

## 取り込んだ版

| ファイル | URL | sha256 | Last-Modified |
|---|---|---|---|
| 日本語版 | <https://imoz.jp/humanizer.ja.txt> | `3c73f4120d759f48e6cbe56c56dd747e7a8ed3500644c3f8264b54bf6b16ae7b` | 2026-11-21 18:34 GMT |
| 英語版 | <https://imoz.jp/humanizer.en.txt> | `57885b973daf362ae6f2c3655d79089081af8b698a4ed3f4716b040a1fbf5008` | 2026-11-21 18:34 GMT |
| 紹介記事 | <https://imoz.jp/scraps/202610_humanizer.html> | 記録しない | |

最初の取り込みは 2026-11-02（日本語版 `752848e2…`、英語版 `bf330d6d…`）で、2026-12-08 に上の版へ追随した。
上流にライセンスの記載がなく、dotfiles は public なので、文言も例も転載していない。
規則は一つずつ自分の言葉で書き直し、条件と強さを保った。
例はすべて作り直した。
上流の旧版はリポジトリにも手元にも保存していない。

上流と食い違う形で取り込んだ規則がある。
既存の規範との衝突を、読者の得で一件ずつ決めた結果である。
決めた内容は、各規則の書かれた位置に反映してある（体言止めの禁止を残した、読点は本多の二つの原則と自由な読点で扱う、など）。
英語の自称の規則（"the author" と書かず I と my を使う）には、既存の文書を推敲するときは今の自称を変えない、という条件を足した。
2026-11-02 の試しで、この規則が既存の README の "the author" を "I" に書き換えたためである。

2026-12-08 の追随でも、次の点は上流と違う形で取り込んだ。

- 上流では各段の報告のあと、返事を待たずに続ける。手元も待たないが、構成の変更と「要確認」の項目はファイルに入れず、提案として報告に残す（`references/revision.md` の「進め方」）。確認のない構成の変更をファイルに入れない、という 2026-11-02 の決定を保つためである。
- 機械 lint の台帳には、残した指摘と要確認だけを書く（`references/lint.md` の「判断台帳」）。直した指摘は推敲の報告に入る。
- 下の「取り込まない記述」に挙げた二点。

2026-12-25 に木下と本多を humanizer より上に置き、次の点を上流と違う形に変えた。

- 根拠のある推論でも「〜と考えられる」と書かず、「〜と考える」と書く。論文だけは例外とする。
- 一文だけの段落は、問いや結論を担うときでも作らない。許すのは木下の三つの場合に限る。

## 更新を確かめる手順

`just skills-upstream` が、上の 2 ファイルの sha256 が変わったかを示す。取り込むかどうかは、毎回ユーザーが決める。

1. 上の 2 ファイルを取得し、sha256 を求める。
2. 表の値と同じなら終える。
3. 違えば、上流の見出しの一覧を下の対応表と比べ、足された節、消えた節、名前の変わった節を探す。
4. 中身が変わった節は、上流の該当する節と、対応表の反映先の規則を読み比べる。旧版は保存していないので、差分は今の規範との比較で見つける。インターネットアーカイブ（<https://web.archive.org/>）に旧版が残っていれば、それと比べてもよい。
5. 反映したら、sha256、Last-Modified、取得日を、規則の変更と同じ commit で更新する。

## 日本語版の対応表

反映先のパスは `japanese-tech-writing/` から見た位置で書く。

| 上流の見出し | 反映先 |
|---|---|
| 前文 | `SKILL.md` 冒頭（依頼と媒体の指定、読みにくさの原因、検出器の点数）、`references/lint.md` 冒頭 |
| 読者と記事の目的 | `references/composition.md`「読者と到達点」、`SKILL.md`「文書と段落」の最後の項。日英の記事の段落は `references/genres.md`「日英の両方で書く記事」 |
| 文体と主張の強さ（前文） | `SKILL.md`「文体・比喩・強調」（文体、文体の見本、一人称、「本記事では」） |
| 断定と推測の書き分け | `references/claims.md`「断定と推測」、`SKILL.md`「主張の正確さ」（観測・仮説・原因・目的の区別）、`SKILL.md`「事実と意見」（「〜と考えられる」） |
| 留保と適用条件 | `references/claims.md`「留保と適用条件」、`SKILL.md`「主張の正確さ」（先回りの否定の条件） |
| 文・段落の作り方 | 見出しだけ |
| 見出しの書き方 | `SKILL.md`「見出しの付け方」 |
| 文の長さと段落の区切り | `references/sentence.md`「読点」「文の組み立て」（文の長さの目安）、`SKILL.md`「文書と段落」（一文だけの段落）、`SKILL.md`「冗長の排除」（まとめるときの確かめ方、総括文）、`references/composition.md`「説明の順序と分量」 |
| 文末の意味と文型の反復 | `references/sentence.md`「文末と時制」、`SKILL.md`「冗長の排除」（同じ文型の反復） |
| 概要・詳細・まとめの役割分担 | `references/composition.md`「導入・各節・まとめの分担」（まとめの役割と、省いた版との読み比べ）、`references/ai-vocabulary.md`「文書の形の癖」（結び） |
| 問題意識と提案の位置づけ | `references/composition.md`「取り上げる理由と既存の方法」 |
| 段落のつなぎ方 | `SKILL.md`「段落のつなぎ方」（接続詞、挙げた順と説明する順、主題の切り替わりの特定）、`SKILL.md`「文体・比喩・強調」（重要さだけを述べる文）、`references/composition.md`「案内文と行動を述べる文」、`references/ai-syntax.md`（重要性だけを述べる文の行） |
| 説明と根拠 | 見出しだけ |
| 理由・条件を伴う説明 | `references/claims.md`「評価と理由」 |
| 主張と根拠の対応 | `references/claims.md`「主張と根拠の対応」、`SKILL.md`「読者への誠実さ」、`references/revision.md`「出典を確かめられない主張」 |
| 具体例による理解 | `references/composition.md`「例の選び方と引き継ぎ」 |
| 対象・操作・結果の説明 | `references/composition.md`「対象・操作・結果」 |
| 言い換えで保つ意味 | `references/revision.md`「言い換えで保つ意味」（意味の維持と文言の固定の区別、書き手の解釈と立場）、`SKILL.md`「冗長の排除」（短さだけを改善の理由にしない、比較の関係）、`SKILL.md`「文体・比喩・強調」（指示の強さ） |
| 文の構造 | `references/sentence.md`「文の組み立て」の観点の表 |
| 既存の方法・製品との比較 | `references/claims.md`「比較」 |
| 数値の出所と精度 | `references/claims.md`「数値の出所と精度」（設定値の行は英語版から足した） |
| 語彙の選び方 | `references/terms.md`「語の組み合わせ」（定着した用法の確認）、`references/ai-vocabulary.md` 冒頭。比喩は `SKILL.md`「文体・比喩・強調」（解説・報告・メモ・論文本文では原則として使わない） |
| 平易な評価表現 | `references/terms.md`「評価の言葉」 |
| 用語の意味と導入 | `references/terms.md`「用語の導入と定義」（呼び方の確認、略称の役割、揃える前の判断、原語が同じ別概念、量の用語の表）、`SKILL.md`「冗長の排除」（命名の条件） |
| 表記と強調 | `references/sentence.md`「表記」、`SKILL.md`「文体・比喩・強調」（太字とコードの書式）、`SKILL.md`「整形」（箇条書きのラベル）。読点の規則は `references/sentence.md`「読点」の本多の原則で扱う |
| 記事の種類に応じた構成 | `references/genres.md` 冒頭 |
| レビュー・実用記事 | `references/genres.md`「レビュー・実用記事」 |
| 調査型まとめ・比較記事 | `references/genres.md`「比較のまとめ記事」 |
| 技術解説・手順 | `references/genres.md`「技術解説・手順」 |
| 数理・理論記事 | `references/genres.md`「数理・理論記事」 |
| 技術仕様・定義 | `references/genres.md`「技術仕様・定義」 |
| 調査・試算記事 | `references/genres.md`「調査・試算記事」 |
| 本文・補足・図表 | `references/notes-figures.md` 冒頭と「本文と補足の分担」 |
| 本文と補足の役割分担 | `references/notes-figures.md`「本文と補足の分担」 |
| 図表とキャプション | `references/notes-figures.md`「図表とキャプション」 |
| 表とリストの選び方 | `references/notes-figures.md`「表とリストの選び方」 |
| 検索を使った確認 | `references/revision.md`「数えることと検索」、`references/lint.md` 冒頭 |
| 執筆後の確認事項 | `references/revision.md`（対象と範囲、点検の 6 段階、渡す前の確認、終える条件） |
| 執筆・校正の手順 | `references/revision.md`「進め方」「直接直す変更と、提案にとどめる変更」「報告の形」（2026-12-08 に追加）。冒頭の「文書全体を読んでから」は取り込まない（下の表） |
| 編集禁止範囲の扱い | `references/revision.md`「編集してはいけない範囲」と点検の段階 6（2026-12-08 に追加） |
| 英字・日本語訳・カタカナの選び方 | `references/terms.md`「英字・訳語・カタカナの選び方」（2026-12-08 に追加） |
| カタカナ語の長音 | `references/sentence.md`「表記」（2026-12-08 に追加） |
| ルールの更新 | 取り込まない（下の表） |

## 英語版の対応表

反映先のパスは `tech-writing/` から見た位置で書く。
推敲の手順は日英で共通にし、`japanese-tech-writing/references/revision.md` に置いた。

| 上流の見出し | 反映先 |
|---|---|
| # Writing and editing English articles | `SKILL.md` 冒頭の 2 段落目 |
| ## Readers and purpose | `references/structure.md`「Readers and purpose」 |
| ## Requirements, defaults, and article choices | `references/structure.md`「Requirements, defaults, and document choices」。AI っぽさを扱う段落は `SKILL.md`「Symptoms」の冒頭 |
| ## Content selection | `references/structure.md`「Content selection」 |
| ## Article patterns | `references/genres.md`「Document patterns」 |
| ## Translating and synchronizing articles（3 つの ### を含む） | `references/genres.md`「Translation and synchronization」と、その下の 3 つの ###。冒頭に、論文では kenq が優先すると書いた |
| ## Voice and point of view | `references/sentences.md`「Voice, person, and self-reference」。文体と縮約形は `SKILL.md`「Sentences」、個人レビューは `references/genres.md`「Personal reviews」、体験を作らない規則は `SKILL.md`「Claims」、判断の理由と開示は `references/claims.md`「Judgments, disclosures, and editing work」 |
| ## Sentences, paragraphs, and connections | 見出しだけ |
| ### Organize around the reader's next question | `references/structure.md`「Organizing around the reader's next question」。ラベルとリストの段落は `SKILL.md`「Lists」と `references/structure.md`「Tables, lists, or paragraphs」 |
| ### Make relationships explicit | `references/sentences.md`「Making relationships explicit」。受動態の条件は `SKILL.md`「Sentences」 |
| ### Revise rhythm through meaning | `references/sentences.md`「Rhythm through meaning」。一文一義の定義は `SKILL.md`「Sentences」 |
| ### Remove padding while preserving meaning | 文の水準は `references/sentences.md`「Removing padding while preserving meaning」、節の水準は `references/structure.md`「Repetition, recaps, and section endings」。締めの要約は `SKILL.md`「Structure」 |
| ### Use headings that explain the section's purpose | `references/structure.md`「Heading patterns」、`SKILL.md`「Structure」（役割見出し） |
| ## Terminology and definitions | `references/sentences.md`「Terminology and definitions」「Word combinations」「Articles, number, and quantifiers」 |
| ## Technical reasoning and strength of claims | `references/claims.md`「Results, examples, and supporting numbers」 |
| ### Explain quantities and calculations | `references/claims.md`「Quantities and calculations」 |
| ### State interpretations at the strength the evidence supports | `references/claims.md`「Interpretations at the strength the evidence supports」「Sources and attribution」。未確認の主張は `SKILL.md` の点検手順 2 と「Revising」 |
| ### Support recommendations | 時点は `references/claims.md`「Recommendations and time points」、価格と選定基準とアフィリエイトは `references/genres.md`「Prices, selection criteria, and affiliate links」 |
| ### Avoid defensive qualifications | `references/claims.md`「Defensive qualifications」 |
| ## Main text, notes, and captions | `references/structure.md`「Main text, notes, and captions」「Alt text」。開閉式の注は `references/genres.md`「Collapsible notes」、図のラベルと UI の翻訳は `references/genres.md`「Interface labels and other translated text」 |
| ### Choosing tables or lists | `references/structure.md`「Tables, lists, or paragraphs」 |
| ## English notation and local context | `references/sentences.md`「English notation and local context」（日付の規則に ISO 8601 の例を足した） |
| ## Writing and review workflow | `SKILL.md`「Revising」と `japanese-tech-writing/references/revision.md`「進め方」（2026-12-08 に追加）。冒頭の "Read the entire guide" は取り込まない（下の表） |
| ## Editing and review | `japanese-tech-writing/references/revision.md`（日英共通の手順と「英語の文書」の節）。`SKILL.md`「Revising」に手順と終える条件、「Symptoms」に数えることの原則、点検手順 6 に応答の文の除去 |
| ## Updating this guide | 取り込まない（下の表） |

## 取り込まない記述

上流の見出しと比べるたびに変更として浮かばないよう、取り込まないと決めた記述と理由を残す。

| 上流の記述 | 取り込まない理由 |
|---|---|
| 「文書全体を読んでから」（日本語版の「執筆・校正の手順」の冒頭）、"Read the entire guide"（英語版の "Writing and review workflow" の冒頭） | このスキルは規則を話題ごとの参照ファイルに分け、書く文書に要るファイルだけを読む作りにしている（2026-11-02 の Q14、Q25）。毎回すべてを読むと、規範が長くなるほど一つ一つの規則が効かなくなる |
| 「ルールの更新」（日本語版）、"Updating this guide"（英語版） | 上流の文書をどう更新するかの方針で、書き手への規則ではない。2026-11-02 の取り込みで対応表から漏れていた。更新の確かめ方は、このファイルの「更新を確かめる手順」にある |
