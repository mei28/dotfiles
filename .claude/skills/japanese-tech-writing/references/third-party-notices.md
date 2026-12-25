# Third-party notices

The files in this directory adapt material from the following MIT-licensed projects.
The permission notice below applies to each of them.

- nwiizo/suiko (Copyright (c) 2026 nwiizo), https://github.com/nwiizo/suiko
  Adapted in `ai-syntax.md` (translationese patterns), `ai-vocabulary.md` (technical
  jargon metaphors), and `lint.md` (ledger, divergence guard, non-uniform revision,
  corpus calibration figures) from `skills/suiko/references/translationese.md`,
  `forbidden-patterns.md`, `revision-guide.md`, and `readability-antipatterns.md`.
- nwiizo/suiko-eval (Copyright (c) 2026 nwiizo), https://github.com/nwiizo/suiko-eval
  `eval/technical-wording.md` and `eval/calibration.md`, which moved here from nwiizo/suiko.
  Adapted in `ai-vocabulary.md` (technical jargon metaphors) and `lint.md` (calibration
  figures, kept as history).
- coji/natural-japanese (Copyright (c) 2026 coji), https://github.com/coji/natural-japanese
  The predecessor of suiko; the same reference files originate here.
- p1ass/textlint-rule-preset-ai-words-ja (Copyright (c) 2026 p1ass),
  https://github.com/p1ass/textlint-rule-preset-ai-words-ja
  The 55-word dictionary reproduced in `ai-vocabulary.md`, and the format of
  `../ai-words.user.json`.

The "論証の補足" and "整形" sections of `SKILL.md` keep rules from k16shikano's gist "日本語技術文書の文章規範"
(https://gist.github.com/k16shikano/fd287c3133457c4fd8f5601d34aa817d), revision 8f2d5761,
which is released under the Unlicense. No notice is required; the revision is recorded in the
出典 (sources) section of `SKILL.md`.

The revision procedure in `revision.md`, the rules in `claims.md`, `composition.md`, `terms.md`,
`notes-figures.md`, and `genres.md`, and parts of `SKILL.md` and `sentence.md` are based on
Kentaro Imajo (imos)'s editing rules "humanizer" (https://imoz.jp/humanizer.ja.txt and
https://imoz.jp/humanizer.en.txt, fetched 2026-11-02 and again 2026-12-08). Those files state
no license, so no sentence or example is reproduced: each rule was rewritten in this skill's own
words with new examples. `upstream-humanizer.md` maps each upstream section to the place that
absorbed it, and lists the sections deliberately left out with the reason.
The English rules in `../../tech-writing/` follow the same approach.

The increase ratios quoted in `lint.md` come from the article
"生成AI以前と以後でエンジニアの文章はどう変わったのか: Qiitaの7万記事を数えてみた話"
(https://nyosegawa.com/posts/qiita-writing-before-after-ai/), cited as a source.

```
MIT License

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
