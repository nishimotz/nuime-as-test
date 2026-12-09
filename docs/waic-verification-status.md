# WAIC テストの検証状況（2026-12-10）

自動生成。`tools/stability-check.ps1` の結果と各ファイルの `# META status=` / `# META verified=` から作る。

## 集計

- A 検証済み（安定・深い）: **18**
- B 安定（浅い）: **68**
- C 不安定: **13**
- D1 not-needed: **10**
- D2 known-gap: **7**
- D3 env-dependent: **5**

## 区分の意味

| 区分 | 意味 |
|---|---|
| A | 手順と期待を実装し、実機で安定（合格率 1.00、`# META verified=` 付き） |
| B | 実行は安定しているが、公式の下位要件（順序・否定・回数・多段手順）を検証していない |
| C | 直近の反復で不安定（合格率 < 1.00）。原因は待ち・フォーカス・expect 設計 |
| D1 | `not-needed`: 公式が音声テスト不要・期待なし |
| D2 | `known-gap`: NVDA が通知しない（不適合の可能性、証拠のみ） |
| D3 | `env-dependent`: 環境・操作依存で自動実行が安定しない |

## 再現

```powershell
pwsh -File .\tools\stability-check.ps1 -Suite waic -Repeat 2 -Browsers firefox -WaitForNvdaSeconds 60
pwsh -File .\tools\gen-waic-status.ps1 -StabilityJson .\logs\stability-<timestamp>\stability.json
```

### A. 検証済み（安定・深い）（18）

- [x] `WAIC-TEST-0001-01`
- [x] `WAIC-TEST-0001-02`
- [x] `WAIC-TEST-0001-03`
- [x] `WAIC-TEST-0007-01`
- [x] `WAIC-TEST-0007-02`
- [x] `WAIC-TEST-0012-01`
- [x] `WAIC-TEST-0012-03`
- [x] `WAIC-TEST-0018-01`
- [x] `WAIC-TEST-0019-03`
- [x] `WAIC-TEST-0022-01`
- [x] `WAIC-TEST-0025-01`
- [x] `WAIC-TEST-0026-03`
- [x] `WAIC-TEST-0030-03`
- [x] `WAIC-TEST-0034-01`
- [x] `WAIC-TEST-0035-01`
- [x] `WAIC-TEST-0052-02`
- [x] `WAIC-TEST-0054-01`
- [x] `WAIC-TEST-0057-01`

### B. 安定（浅い）（68）

- [ ] `WAIC-TEST-0002-01`
- [ ] `WAIC-TEST-0002-02`
- [ ] `WAIC-TEST-0003-02`
- [ ] `WAIC-TEST-0003-04`
- [ ] `WAIC-TEST-0005-01`
- [ ] `WAIC-TEST-0006-01`
- [ ] `WAIC-TEST-0006-02`
- [ ] `WAIC-TEST-0006-03`
- [ ] `WAIC-TEST-0008-01`
- [ ] `WAIC-TEST-0009-01`
- [ ] `WAIC-TEST-0010-01`
- [ ] `WAIC-TEST-0010-02`
- [ ] `WAIC-TEST-0010-03`
- [ ] `WAIC-TEST-0011-01`
- [ ] `WAIC-TEST-0011-02`
- [ ] `WAIC-TEST-0012-04`
- [ ] `WAIC-TEST-0013-01`
- [ ] `WAIC-TEST-0014-01`
- [ ] `WAIC-TEST-0014-02`
- [ ] `WAIC-TEST-0014-03`
- [ ] `WAIC-TEST-0015-03`
- [ ] `WAIC-TEST-0019-01`
- [ ] `WAIC-TEST-0019-02`
- [ ] `WAIC-TEST-0019-04`
- [ ] `WAIC-TEST-0019-05`
- [ ] `WAIC-TEST-0024-01`
- [ ] `WAIC-TEST-0024-02`
- [ ] `WAIC-TEST-0025-02`
- [ ] `WAIC-TEST-0026-01`
- [ ] `WAIC-TEST-0026-02`
- [ ] `WAIC-TEST-0027-01`
- [ ] `WAIC-TEST-0027-02`
- [ ] `WAIC-TEST-0027-03`
- [ ] `WAIC-TEST-0029-01`
- [ ] `WAIC-TEST-0029-02`
- [ ] `WAIC-TEST-0029-03`
- [ ] `WAIC-TEST-0029-04`
- [ ] `WAIC-TEST-0029-05`
- [ ] `WAIC-TEST-0029-06`
- [ ] `WAIC-TEST-0029-07`
- [ ] `WAIC-TEST-0029-08`
- [ ] `WAIC-TEST-0030-01`
- [ ] `WAIC-TEST-0031-01`
- [ ] `WAIC-TEST-0031-02`
- [ ] `WAIC-TEST-0032-01`
- [ ] `WAIC-TEST-0035-04`
- [ ] `WAIC-TEST-0037-01`
- [ ] `WAIC-TEST-0038-01`
- [ ] `WAIC-TEST-0038-02`
- [ ] `WAIC-TEST-0039-01`
- [ ] `WAIC-TEST-0040-01`
- [ ] `WAIC-TEST-0041-01`
- [ ] `WAIC-TEST-0042-01`
- [ ] `WAIC-TEST-0043-01`
- [ ] `WAIC-TEST-0044-01`
- [ ] `WAIC-TEST-0045-01`
- [ ] `WAIC-TEST-0046-01`
- [ ] `WAIC-TEST-0047-02`
- [ ] `WAIC-TEST-0047-03`
- [ ] `WAIC-TEST-0049-01`
- [ ] `WAIC-TEST-0050-01`
- [ ] `WAIC-TEST-0051-01`
- [ ] `WAIC-TEST-0052-01`
- [ ] `WAIC-TEST-0053-01`
- [ ] `WAIC-TEST-0057-02`
- [ ] `WAIC-TEST-0088-02`
- [ ] `WAIC-TEST-0142-01`
- [ ] `WAIC-TEST-0143-01`

### C. 不安定（合格率 < 1.00）（13）

- [ ] `WAIC-TEST-0003-01`（1/2）
- [ ] `WAIC-TEST-0003-03`（1/2）
- [ ] `WAIC-TEST-0012-02`（1/2）
- [ ] `WAIC-TEST-0012-05`（1/2）
- [ ] `WAIC-TEST-0017-01`（1/2）
- [ ] `WAIC-TEST-0018-02`（1/2）
- [ ] `WAIC-TEST-0018-03`（1/2）
- [ ] `WAIC-TEST-0030-05`（1/2）
- [ ] `WAIC-TEST-0047-01`（1/2）
- [ ] `WAIC-TEST-0048-01`（0/2）
- [ ] `WAIC-TEST-0054-02`（1/2）
- [ ] `WAIC-TEST-0089-01`（1/2）
- [ ] `WAIC-TEST-0121-01`（0/2）

### D1. not-needed（10）

- [x] `WAIC-TEST-0036-01`
- [x] `WAIC-TEST-0036-02`
- [x] `WAIC-TEST-0055-01`
- [x] `WAIC-TEST-0055-02`
- [x] `WAIC-TEST-0056-01`
- [x] `WAIC-TEST-0090-01`
- [x] `WAIC-TEST-0091-01`
- [x] `WAIC-TEST-0092-01`
- [x] `WAIC-TEST-0093-01`
- [x] `WAIC-TEST-0119-01`

### D2. known-gap（7）

- [ ] `WAIC-TEST-0004-01`
- [ ] `WAIC-TEST-0015-01`
- [ ] `WAIC-TEST-0015-02`
- [ ] `WAIC-TEST-0015-04`
- [ ] `WAIC-TEST-0015-05`
- [ ] `WAIC-TEST-0015-06`
- [ ] `WAIC-TEST-0043-02`

### D3. env-dependent（5）

- [ ] `WAIC-TEST-0016-01`
- [ ] `WAIC-TEST-0017-02`
- [ ] `WAIC-TEST-0028-01`
- [ ] `WAIC-TEST-0028-02`
- [ ] `WAIC-TEST-0085-01`


