# nuime-as-test

[WAIC（ウェブアクセシビリティ基盤委員会）のアクセシビリティ・サポーテッド（AS）テスト](https://waic.github.io/as_test/) を **Nuime Desktop** と **NVDA** で自動実行・検証するための公開 NUI プロジェクトです。

## Nuime とは

**[Nuime（ぬいめ）](https://nuime.net/)** は、スクリーンリーダー **NVDA**（NVDA Remote）の発話とキーボード操作を入力として、Windows 上の操作をテキストシナリオで記述・再実行するランタイム（RPA / Attended RDA）です。アクセシビリティ検証はその用途のひとつにすぎず、本リポジトリはその用途に絞ったサンプルです。

- **NUI スクリプト（`.nui`）**: ブラウザフォーカス・モード切替・キー入力（`key`）・テキスト入力（`type`）・発話待ち（`wait_speech`）・発話検証（`expect`）などを平易なテキストで記述でき、単体テストからマルチブラウザ巡回（`foreach` + `run_program`）まで同じ手順で再実行できます。
- **Nuime Desktop & CLI**: GUI（Nuime Desktop）およびコマンドライン（`nuime run`）から実行でき、発話履歴・ステップログ・Markdown レポート（`logs/`）を自動保存します。
- **MCP 連携（`nuime-desktop-mcp`）**: 外部の AI エージェントやスクリプトからプロジェクトの NUI プログラムや NVDA 操作を呼び出せます。

詳しいインストール方法やドキュメントは [nuime.net](https://nuime.net/) をご覧ください。

## 収録内容

- `programs/waic-test-*.nui`（**121 ファイル**）
  - 実行可能テスト: **99 ファイル**（`WAIC-CODE-*.html` を対象に `expect` で発話検証）
  - 自動化対象外: **22 ファイル**（内訳: `not-needed` 10 / `known-gap` 7 / `env-dependent` 5。理由を `# REASON:` に記録）
- `programs/waic-code-*.nui`（**4 ファイル**）
  - `WAIC-TEST-*.md` の仕様が存在しないコードページ用（`# META scope=code-only`）。WAIC のテストケースとしては数えません。
- `programs/waic-suite-smoke.nui`
  - 0029（`aria-describedby` 系 8 件）＋ `0053-01`（アイコンフォント）を連続実行する L2 スモークスイート
  - 失敗が 1 件でもあれば、最後にスイート自体を失敗終了させます（`-on-error continue` で全件を実行したうえで判定）
- `programs/waic-suite-browsers.nui`
  - Firefox / Chrome / Edge を横断実行する L2 マルチブラウザスモークスイート
- `tools/run-as-test-browsers.ps1`
  - `nuime-desktop-mcp` 経由で複数ブラウザ・複数テストを一括実行し、Markdown / JSON レポートを生成するスクリプト
- `nuiproject.yaml`
  - Nuime Desktop プロジェクト設定（既定プログラム: `programs/waic-suite-smoke.nui`、MCP HTTP ポート: `3002`）

## 自動検証の範囲（重要）

WAIC の「テスト手順（音声閲覧環境）」と「期待される結果（音声閲覧環境）」は同じ形をしていません。本リポジトリの 121 テストは次の 3 種類に分かれます。

| 種類 | 件数（目安） | 本リポジトリでの扱い |
|---|---|---|
| 期待が具体的な文字列で書かれている | 57 | `expect` / `assert` で自動判定できる |
| 「何らかの手段が提供されている」「判別できるように通知される」型 | 43 | 自動判定はできない。発話の**証拠提示**のみ |
| 期待が「なし」または手順が「テスト不要」 | 21（うち手順がテスト不要 7） | `status=not-needed`（一部は視覚手順のみ） |

現在のテストごとの区分は [docs/waic-verification-status.md](docs/waic-verification-status.md) に自動生成しています。

- **A 検証済み**: 手順と期待を実装し、実機で安定（`# META verified=` 付き、合格率 1.00）
- **B 安定（浅い）**: 実行は安定しているが、順序・否定・回数・多段手順が未検証
- **C 不安定**: 直近の反復で合格率 < 1.00（待ち・フォーカス・expect 設計の問題）
- **D1/D2/D3**: `not-needed` / `known-gap` / `env-dependent`

テスト本体（WAIC の手順・期待）と支援技術の食い違い、および記述の見直し候補は [docs/as-test-review-notes.md](docs/as-test-review-notes.md) にまとめています。

「実行可能 106 ファイル」は「106 テストの適合を自動で判定できる」という意味ではありません。`expect` が通ったことは、公式の期待を満たすための証拠の 1 つです。

### 安定性の確認

1 回緑だっただけでは安定とは判断できません。同じテストを繰り返し実行して合格率を見ます。

```powershell
# NVDA の再接続を最大 60 秒待ち、コア群を 5 回ずつ実行
pwsh -File .\tools\stability-check.ps1 -Suite core -Repeat 5 -WaitForNvdaSeconds 60
```

`logs/stability-<timestamp>/` に Markdown と JSON を出力し、テスト×ブラウザごとの合格率・失敗回数・最後の失敗理由を記録します。`-MinPassRate` を下回ると終了コード 1 を返します。

`run-as-test-browsers.ps1` も `-WaitForNvdaSeconds` を受け付け、NVDA 未接続のまま黙って 0 件実行することを防ぎます。

## メタデータ

各 `.nui` の先頭に、機械可読なメタデータを置いています。

| 行 | 意味 |
|---|---|
| `# META test-id=WAIC-TEST-xxxx-yy` | WAIC のテストケース ID（主キー） |
| `# META code-id=WAIC-CODE-xxxx-yy` | 公式手順が指定する対象コードページ |
| `# META url=...` | `code-id` の公開 URL（実行時に対象） |
| `# META sc=...` | テストケースの対象達成基準（`WAIC-TEST-*.md` の記載文字列をそのまま。読点や「（参考）」も含む） |
| `# META status=not-needed` | 公式が音声テスト不要・期待なし。テストする対象がない |
| `# META status=known-gap` | NVDA が通知しない（不適合の可能性）。証拠のみで合否は人間が判断 |
| `# META status=env-dependent` | 環境・操作に依存し、自動実行では安定しない。理由を `# REASON:` に記載 |
| `# META scope=code-only` | 上流にテスト仕様が無いコードページ用（WAIC テストではない） |
| `# META verified=YYYY-MM-DD` | 実機で安定を確認した日付（A 区分の根拠） |

`tools/run-as-test-browsers.ps1` は `Sc` / `TestId` をこのメタデータから読み取ります。

## 前提条件

- Windows 10 / 11
- [Nuime Desktop](https://nuime.net/)（`nuime` CLI 含む。`key` / `type` コマンド対応版として 2026-12-24 時点のアルファ版 26.122.412.148 以降）
- NVDA（スクリーンリーダー）および対象ブラウザ（Firefox / Google Chrome / Microsoft Edge）

## 使い方

### 1. Nuime Desktop でプロジェクトを開く

1. Nuime Desktop を起動し、このリポジトリのフォルダ（`nuime-as-test`）をプロジェクトとして開きます。
2. NVDA を起動し、Nuime Desktop のリレーに接続します。
3. プログラム一覧から `programs/waic-suite-smoke.nui` などを選んで実行します。

### 2. `nuime` CLI から実行する

```powershell
# スモークスイートを Firefox で実行
nuime run programs/waic-suite-smoke.nui --browser firefox

# 個別テストを Chrome で実行
nuime run programs/waic-test-0029-01-aria-describedby-button-label.nui --browser chrome
```

### 3. マルチブラウザ一括実行スクリプト

```powershell
# 対象テストとメタデータの一覧確認（Desktop / NVDA 不要）
pwsh -File .\tools\run-as-test-browsers.ps1 -Suite waic -DryRun

# コア群（0029 系 + 0053-01）を 3 ブラウザで実行
$env:NUIME_MCP_AUTH_TOKEN = "<token>"
pwsh -File .\tools\run-as-test-browsers.ps1 -Suite core
```

## ライセンス

本リポジトリの内容（`programs/`、`tools/`、`README.md` などの文書）は、上流の [waic/as_test](https://github.com/waic/as_test) と同じ **CC BY 4.0** で提供します。追加の条件は課していません。

```
SPDX-FileCopyrightText: 2026 Shuaruta Inc.
SPDX-License-Identifier: CC-BY-4.0
```

- ライセンス全文: [LICENSE](LICENSE)（[Creative Commons 表示 4.0 国際](https://creativecommons.org/licenses/by/4.0/deed.ja)）
- 第三者コンテンツの帰属と扱い: [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)

`tools/run-as-test-browsers.ps1` についても同じく CC BY 4.0 です。派生物に別のライセンスを適用することは妨げません（CC BY 4.0 は追加制限を課さないため、MIT などへの組み込みも可能です）。

### 上流（waic/as_test）への取り込み

将来 waic/as_test に本リポジトリの成果を取り込む場合に備え、次の方針で運用します。

- 本リポジトリ固有の条件や追加ライセンスは設けません（上流の条件だけで完結させます）。
- 帰属は [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) に集約し、各ファイルは SPDX ヘッダで機械的に判別できます。
- テストケース ID（`WAIC-TEST-<id>`）を主キーとし、ファイル名と `# META test-id` に含めています。対象ページは公式の `WAIC-TEST-*.md` が指定する `WAIC-CODE-*.html` に従い、`# META code-id` に記録します（同じコードページを複数のテストが共有する場合があります）。

### 非公式であること

本リポジトリは WAIC の公式プロジェクトではなく、WAIC による承認・推奨を受けたものではありません。WAIC の名称・ロゴは権利者に帰属し、本リポジトリのライセンスはそれらに対する権利を許諾するものではありません。

## 関連リンク

- [WAIC AS テスト（as_test）](https://waic.github.io/as_test/)
- [Nuime](https://nuime.net/)
