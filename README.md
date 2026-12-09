# nuime-as-test

[WAIC（ウェブアクセシビリティ基盤委員会）のアクセシビリティ・サポーテッド（AS）テスト](https://waic.github.io/as_test/) を **Nuime Desktop** と **NVDA** で自動実行・検証するための公開 NUI プロジェクトです。

## Nuime とは

**[Nuime（ぬいめ）](https://nuime.net/)** は、スクリーンリーダー **NVDA**（NVDA Remote）の発話とキーボード操作を入力として、Windows 上の操作をテキストシナリオで記述・再実行するランタイム（RPA / Attended RDA）です。アクセシビリティ検証はその用途のひとつにすぎず、本リポジトリはその用途に絞ったサンプルです。

- **NUI スクリプト（`.nui`）**: ブラウザフォーカス・モード切替・キー送信（`send_key`）・発話待ち（`wait_speech`）・発話検証（`expect`）などを平易なテキストで記述でき、単体テストからマルチブラウザ巡回（`foreach` + `run_program`）まで同じ手順で再実行できます。
- **Nuime Desktop & CLI**: GUI（Nuime Desktop）およびコマンドライン（`nuime run`）から実行でき、発話履歴・ステップログ・Markdown レポート（`logs/`）を自動保存します。
- **MCP 連携（`nuime-desktop-mcp`）**: 外部の AI エージェントやスクリプトからプロジェクトの NUI プログラムや NVDA 操作を呼び出せます。

詳しいインストール方法やドキュメントは [nuime.net](https://nuime.net/) をご覧ください。

## 収録内容

- `programs/waic-test-*.nui`（**126 ファイル**）
  - 実行可能テスト: **111 ファイル**（`WAIC-CODE-*.html` を対象に `expect` で発話検証）
  - 自動化対象外: **15 ファイル**（`# META status=not-automatable` として理由を記録）
- `programs/waic-suite-smoke.nui`
  - 0029（`aria-describedby` 系 8 件）＋ `0053-01`（アイコンフォント）を連続実行する L2 スモークスイート
- `programs/waic-suite-browsers.nui`
  - Firefox / Chrome / Edge を横断実行する L2 マルチブラウザスモークスイート
- `tools/run-as-test-browsers.ps1`
  - `nuime-desktop-mcp` 経由で複数ブラウザ・複数テストを一括実行し、Markdown / JSON レポートを生成するスクリプト
- `nuiproject.yaml`
  - Nuime Desktop プロジェクト設定（既定プログラム: `programs/waic-suite-smoke.nui`、MCP HTTP ポート: `3002`）

## 前提条件

- Windows 10 / 11
- [Nuime Desktop](https://nuime.net/)（`nuime` CLI 含む）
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
- `.nui` は上流の `WAIC-TEST-<id>.md` / `WAIC-CODE-<id>.html` と 1 対 1 に対応させ、ファイル名に同じテスト ID を含めています。

### 非公式であること

本リポジトリは WAIC の公式プロジェクトではなく、WAIC による承認・推奨を受けたものではありません。WAIC の名称・ロゴは権利者に帰属し、本リポジトリのライセンスはそれらに対する権利を許諾するものではありません。

## 関連リンク

- [WAIC AS テスト（as_test）](https://waic.github.io/as_test/)
- [Nuime](https://nuime.net/)
