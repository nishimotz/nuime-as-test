# SPDX-FileCopyrightText: 2026 Shuaruta Inc.
# SPDX-License-Identifier: CC-BY-4.0
#Requires -Version 7.0
<#
.SYNOPSIS
    stability-check.ps1 の結果から docs/waic-verification-status.md を生成する。

.EXAMPLE
    pwsh -File .\tools\gen-waic-status.ps1 -StabilityJson .\logs\stability-20261210-064542\stability.json
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$StabilityJson,
    [string]$OutFile
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutFile)) { $OutFile = Join-Path $ProjectRoot "docs/waic-verification-status.md" }

$stab = @{}
foreach ($r in (Get-Content -Path $StabilityJson -Raw -Encoding UTF8 | ConvertFrom-Json)) {
    $stab[$r.TestId] = $r
}

$rows = @()
foreach ($file in (Get-ChildItem -Path (Join-Path $ProjectRoot "programs") -Filter "waic-test-*.nui" | Sort-Object Name)) {
    $meta = @{}
    foreach ($line in (Get-Content -Path $file.FullName -Encoding UTF8)) {
        if ($line -match '^# META ([\w-]+)=(.+)$') { $meta[$Matches[1]] = $Matches[2].Trim() }
    }
    $tid = $meta["test-id"]
    if (-not $tid) { continue }
    $status = $meta["status"]
    $verified = $meta["verified"]
    $rate = $stab[$tid].Rate
    $total = $stab[$tid].Total
    $tier = if ($status -eq 'not-needed') { 'D1' }
        elseif ($status -eq 'known-gap') { 'D2' }
        elseif ($status -eq 'env-dependent') { 'D3' }
        elseif ($null -ne $rate -and $rate -lt 1.0) { 'C' }
        elseif ($verified) { 'A' }
        else { 'B' }
    $rows += [pscustomobject]@{ TestId = $tid; Tier = $tier; Rate = $rate; Total = $total }
}

$count = { param($t) @($rows | Where-Object Tier -eq $t).Count }
$sb = [System.Text.StringBuilder]::new()
[void]$sb.AppendLine("# WAIC テストの検証状況（$(Get-Date -Format 'yyyy-MM-dd')）")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("自動生成。``tools/stability-check.ps1`` の結果と各ファイルの ``# META status=`` / ``# META verified=`` から作る。")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("## 集計")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("- A 検証済み（安定・深い）: **$(& $count 'A')**")
[void]$sb.AppendLine("- B 安定（浅い）: **$(& $count 'B')**")
[void]$sb.AppendLine("- C 不安定: **$(& $count 'C')**")
[void]$sb.AppendLine("- D1 not-needed: **$(& $count 'D1')**")
[void]$sb.AppendLine("- D2 known-gap: **$(& $count 'D2')**")
[void]$sb.AppendLine("- D3 env-dependent: **$(& $count 'D3')**")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("## 区分の意味")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("| 区分 | 意味 |")
[void]$sb.AppendLine("|---|---|")
[void]$sb.AppendLine("| A | 手順と期待を実装し、実機で安定（合格率 1.00、``# META verified=`` 付き） |")
[void]$sb.AppendLine("| B | 実行は安定しているが、公式の下位要件（順序・否定・回数・多段手順）を検証していない |")
[void]$sb.AppendLine("| C | 直近の反復で不安定（合格率 < 1.00）。原因は待ち・フォーカス・expect 設計 |")
[void]$sb.AppendLine("| D1 | ``not-needed``: 公式が音声テスト不要・期待なし |")
[void]$sb.AppendLine("| D2 | ``known-gap``: NVDA が通知しない（不適合の可能性、証拠のみ） |")
[void]$sb.AppendLine("| D3 | ``env-dependent``: 環境・操作依存で自動実行が安定しない |")
[void]$sb.AppendLine("")
[void]$sb.AppendLine("## 再現")
[void]$sb.AppendLine("")
[void]$sb.AppendLine('```powershell')
[void]$sb.AppendLine('pwsh -File .\tools\stability-check.ps1 -Suite waic -Repeat 2 -Browsers firefox -WaitForNvdaSeconds 60')
[void]$sb.AppendLine('pwsh -File .\tools\gen-waic-status.ps1 -StabilityJson .\logs\stability-<timestamp>\stability.json')
[void]$sb.AppendLine('```')
[void]$sb.AppendLine("")

function Add-TierBlock {
    param([string]$Title, [string]$Tier, [bool]$Checked)
    $items = @($rows | Where-Object Tier -eq $Tier)
    [void]$sb.AppendLine("### $Title（$($items.Count)）")
    [void]$sb.AppendLine("")
    foreach ($item in $items) {
        $mark = if ($Checked) { "x" } else { " " }
        $extra = if ($null -ne $item.Rate -and $item.Rate -lt 1.0) { "（$([int]($item.Rate * $item.Total))/$($item.Total)）" } else { "" }
        [void]$sb.AppendLine("- [$mark] ``$($item.TestId)``$extra")
    }
    [void]$sb.AppendLine("")
}

Add-TierBlock "A. 検証済み（安定・深い）" 'A' $true
Add-TierBlock "B. 安定（浅い）" 'B' $false
Add-TierBlock "C. 不安定（合格率 < 1.00）" 'C' $false
Add-TierBlock "D1. not-needed" 'D1' $true
Add-TierBlock "D2. known-gap" 'D2' $false
Add-TierBlock "D3. env-dependent" 'D3' $false

New-Item -ItemType Directory -Path (Split-Path -Parent $OutFile) -Force | Out-Null
$sb.ToString() | Set-Content -Path $OutFile -Encoding UTF8
Write-Host "wrote $OutFile"
