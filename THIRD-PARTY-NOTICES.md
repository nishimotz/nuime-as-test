# 第三者コンテンツの帰属

本リポジトリは [waic/as_test](https://github.com/waic/as_test) のテストケースを対象に、Nuime Desktop で実行する `.nui` プログラムを独自に作成したものです。WAIC の HTML / Markdown を同梱・複製していません（実行時に `waic.github.io` 上のテストコードを URL で参照します）。

## WAIC（ウェブアクセシビリティ基盤委員会）のテストコード

- 出典: [waic/as_test](https://github.com/waic/as_test) / 実行対象: [https://waic.github.io/as_test/](https://waic.github.io/as_test/)
- 作成者: ウェブアクセシビリティ基盤委員会（WAIC）
- ライセンス: **CC BY 4.0** — 参照している `WAIC-CODE-*.html` 119 件のうち 116 件に `<link rel="license" href="https://creativecommons.org/licenses/by/4.0/">` が付されています。

各 `.nui` の `# META url=` が参照先です。`.nui` 側には WAIC の HTML・手順文を複製せず、キー操作列と期待発話の文字列のみを独自に記述しています。

### ライセンス表記のないテストコード

次の 3 件は、参照先の HTML にライセンス表記がありません（2026-12-09 時点で確認）。本リポジトリは URL で参照するだけで HTML を再配布していませんが、権利者からの要請があれば該当 `.nui` を速やかに削除または差し替えます。

| WAIC-CODE | 参照する `.nui` |
|---|---|
| `WAIC-CODE-0088-02` | `programs/waic-test-0088-02-nav-labelledby.nui` |
| `WAIC-CODE-0089-01` | `programs/waic-test-0089-01-dialog-focus.nui` |
| `WAIC-CODE-0121-01` | `programs/waic-test-0121-01-downarrow.nui` |

上流に権利表示が追加された時点で本書を更新します。

### テスト手順書（`WAIC-TEST-*.md`）

`waic/as_test` リポジトリ全体には LICENSE ファイルがありません。そのため本リポジトリは、`WAIC-TEST-*.md` の手順文・期待結果の文面を逐語で複製せず、NVDA で実行可能な操作列として書き直しています。22 本の `# META status=not-needed|known-gap|env-dependent` ファイル（うち 3 本は `scope=code-only`）が公式の判定理由に言及する箇所は、出典のテスト ID を同じファイル内に明記しています。また、`WAIC-TEST-*.md` が存在しないコードページ 4 件は `# META scope=code-only` とし、WAIC のテストケースとしては扱いません。

### AS 検証結果について

WAIC が公開する AS 検証結果は CC BY-SA 4.0 ですが、本リポジトリは検証結果を収録していません（`logs/` は実行時生成で Git 管理外）。本リポジトリの CC BY 4.0 はそれらに及ぶものではありません。

## Nuime

- [Nuime（nuime.net）](https://nuime.net/) は株式会社シュアルタの製品です。**Nuime Desktop 本体は本リポジトリのライセンス対象外**であり、別の条件（プロプライエタリ）に従います。
- 本リポジトリは NUI プログラム・ツール・文書のみを対象とします。
- 「Nuime」「nuime.net」は株式会社シュアルタの製品名です。本リポジトリのライセンスは、これらの名称・ロゴに関する権利を許諾するものではありません。

## 商標・非公式表明

本リポジトリは WAIC の公式プロジェクトではなく、WAIC による承認・推奨を受けたものではありません。「WAIC」および WAIC のロゴは権利者に帰属します。

## 帰属表記の例

本リポジトリの内容を再利用する場合の表記例:

```
Based on nuime-as-test (https://github.com/nishimotz/nuime-as-test)
Copyright (c) 2026 Shuaruta Inc.
Licensed under CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)
Test cases referenced from waic/as_test by WAIC, licensed under CC BY 4.0.
```
