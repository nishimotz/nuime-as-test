# SPDX-FileCopyrightText: 2026 Shuaruta Inc.
# SPDX-License-Identifier: CC-BY-4.0
#Requires -Version 7.0
<#
.SYNOPSIS
    WAIC as_test プログラムを複数ブラウザ（firefox / chrome / edge）で自動実行し、
    AS（アクセシビリティ・サポーテッド）検証レポート（Markdown / JSON）を生成する。

.DESCRIPTION
    nuime-desktop-mcp の HTTP エンドポイント（既定 http://127.0.0.1:3002/mcp）に対し、
    各テストの run_program(relative_path, steps_only=false, browser=...) を順次呼び出す。
    引数なしの ensure_browser_focus を使う .nui では、MCP の browser 引数が
    # META browser= より優先されるため、単一の .nui を 3 ブラウザへ流用できる。

.EXAMPLE
    # 対象テストとメタデータの一覧だけ確認（Desktop/NVDA 不要）
    .\tools\run-as-test-browsers.ps1 -DryRun

.EXAMPLE
    # コア群（expect 付き waic-test-0029-*-aria-describedby-* + waic-test-0053-01-downarrow）を 3 ブラウザで実行
    $env:NUIME_MCP_AUTH_TOKEN = "<token>"
    .\tools\run-as-test-browsers.ps1 -Suite core

.EXAMPLE
    # waic-test-* をすべて実行（対象外ファイルも記録する場合は -IncludeNoExpect を併用。waic-code-* は含まない）
    .\tools\run-as-test-browsers.ps1 -Suite all -IncludeNoExpect
#>
[CmdletBinding()]
param(
    [ValidateSet("core", "waic", "all")]
    [string]$Suite = "core",

    [string[]]$Browsers = @("firefox", "chrome", "edge"),

    [string]$McpUrl = "http://127.0.0.1:3002/mcp",

    [string]$Token = $env:NUIME_MCP_AUTH_TOKEN,

    [int]$TimeoutSeconds = 90,

    [int]$WaitForNvdaSeconds = 0,

    [switch]$IncludeNoExpect,

    [switch]$DryRun,

    [string]$OutputDir
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputDir)) {
    $OutputDir = Join-Path $ProjectRoot "logs"
}

function Get-TestProgramCatalog {
    param([string]$ProgramsDir, [string]$SuiteMode, [bool]$AllowNoExpect)

    $files = Get-ChildItem -Path $ProgramsDir -Filter "*.nui" | Sort-Object Name | Where-Object {
        $n = $_.Name
        switch ($SuiteMode) {
            "core" { $n -match '^waic-test-0029-\d+-aria-describedby-.*\.nui$' -or $n -eq 'waic-test-0053-01-downarrow.nui' }
            "waic" { $n -match '^waic-test-.*\.nui$' }
            "all"  { $n -match '^waic-test-.*\.nui$' }
        }
    }

    $catalog = @()
    foreach ($file in $files) {
        $lines = Get-Content -Path $file.FullName -Encoding UTF8
        $meta = @{}
        $expectCount = 0
        $hasBareEnsureBrowserFocus = $false
        $hardcodedBrowsers = @()

        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed -match '^#\s*META\s+([^=\s]+)\s*=\s*(.+)$') {
                $meta[$Matches[1].Trim()] = $Matches[2].Trim()
            }
            elseif ($trimmed -match '^expect(\s|$)') {
                $expectCount++
            }
            elseif ($trimmed -match '^ensure_browser_focus(?:\s+(.*))?$') {
                $argText = ($Matches[1] ?? "").Trim()
                if ([string]::IsNullOrWhiteSpace($argText) -or $argText -eq '-lenient') {
                    $hasBareEnsureBrowserFocus = $true
                }
                else {
                    $hardcodedBrowsers += $argText
                }
            }
        }

        if (-not $AllowNoExpect -and $expectCount -eq 0) {
            continue
        }

        $catalog += [pscustomobject]@{
            RelativePath              = "programs/$($file.Name)"
            FileName                  = $file.Name
            TestId                    = $meta["test-id"] ?? [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
            Sc                        = $meta["sc"] ?? "-"
            CodeId                    = $meta["code-id"] ?? "-"
            Url                       = $meta["url"] ?? ""
            MetaBrowser               = $meta["browser"] ?? "firefox"
            NuiVersion                = $meta["nui-version"] ?? "1"
            ExpectCount               = $expectCount
            HasBareEnsureBrowserFocus = $hasBareEnsureBrowserFocus
            HardcodedBrowserArgs      = ($hardcodedBrowsers -join "; ")
        }
    }
    return $catalog
}

function Parse-McpJsonRpcPayload {
    param([string]$RawBody)

    $trimmed = $RawBody.Trim()
    if ($trimmed.StartsWith("{")) {
        return ($trimmed | ConvertFrom-Json)
    }

    # Streamable HTTP (SSE) の data: 行から最後の JSON-RPC 応答を取り出す
    $lastJson = $null
    foreach ($line in ($RawBody -split "`r?`n")) {
        if ($line -match '^data:\s*(\{.*\})\s*$') {
            $lastJson = $Matches[1]
        }
    }
    if ($null -eq $lastJson) {
        throw "Unexpected MCP response format: $RawBody"
    }
    return ($lastJson | ConvertFrom-Json)
}

function Invoke-McpPost {
    param(
        [string]$Url,
        [hashtable]$Headers,
        [hashtable]$Payload
    )

    $json = $Payload | ConvertTo-Json -Depth 10 -Compress
    $resp = Invoke-WebRequest -Uri $Url -Method Post -Headers $Headers -ContentType "application/json" -Body $json -UseBasicParsing
    $parsed = Parse-McpJsonRpcPayload -RawBody $resp.Content
    $sessionId = $null
    if ($resp.Headers["Mcp-Session-Id"]) {
        $sessionId = ($resp.Headers["Mcp-Session-Id"] | Select-Object -First 1)
    }
    return [pscustomobject]@{
        SessionId = $sessionId
        Body      = $parsed
    }
}

function Initialize-McpSession {
    param([string]$Url, [string]$AuthToken)

    $headers = @{
        "Accept" = "application/json, text/event-stream"
    }
    if (-not [string]::IsNullOrWhiteSpace($AuthToken)) {
        $headers["Authorization"] = "Bearer $AuthToken"
    }

    $initPayload = @{
        jsonrpc = "2.0"
        id      = 1
        method  = "initialize"
        params  = @{
            protocolVersion = "2025-06-18"
            capabilities    = @{}
            clientInfo      = @{
                name    = "nuime-as-test-runner"
                version = "0.1.0"
            }
        }
    }

    $initResp = Invoke-McpPost -Url $Url -Headers $headers -Payload $initPayload
    if ($initResp.SessionId) {
        $headers["Mcp-Session-Id"] = $initResp.SessionId
    }

    # notifications/initialized
    $notif = @{
        jsonrpc = "2.0"
        method  = "notifications/initialized"
        params  = @{}
    }
    try {
        $null = Invoke-WebRequest -Uri $Url -Method Post -Headers $headers -ContentType "application/json" -Body ($notif | ConvertTo-Json -Compress) -UseBasicParsing
    }
    catch {
        # stateless モード等で 202/204 以外でも続行できる場合がある
    }

    return $headers
}

function Invoke-McpTool {
    param(
        [string]$Url,
        [hashtable]$Headers,
        [int]$Id,
        [string]$Name,
        [hashtable]$Arguments
    )

    $payload = @{
        jsonrpc = "2.0"
        id      = $Id
        method  = "tools/call"
        params  = @{
            name      = $Name
            arguments = $Arguments
        }
    }

    $resp = Invoke-McpPost -Url $Url -Headers $Headers -Payload $payload
    if ($resp.Body.error) {
        throw "MCP JSON-RPC error ($Name): $($resp.Body.error.message)"
    }
    $textParts = @()
    foreach ($c in $resp.Body.result.content) {
        if ($c.type -eq "text" -and $null -ne $c.text) {
            $textParts += $c.text
        }
    }
    return ($textParts -join "`n")
}

function Parse-RunProgramOutput {
    param([string]$Text)

    $kv = @{}
    foreach ($line in ($Text -split "`r?`n")) {
        if ($line -match '^([a-zA-Z0-9_]+)=(.*)$') {
            $kv[$Matches[1]] = $Matches[2]
        }
    }
    return [pscustomobject]@{
        RawText      = $Text
        RunId        = $kv["run_id"]
        Directory    = $kv["directory"]
        Error        = $kv["error"]
        Status       = $kv["status"]
        Succeeded    = $kv["succeeded"]
        Verified     = $kv["verified"]
        Expectations = $kv["expectations_ok"]
        ErrorHint    = $kv["hint"]
    }
}

$catalog = Get-TestProgramCatalog -ProgramsDir (Join-Path $ProjectRoot "programs") -SuiteMode $Suite -AllowNoExpect ([bool]$IncludeNoExpect)

Write-Host "=== WAIC as_test Multi-Browser Catalog ($Suite) ===" -ForegroundColor Cyan
Write-Host "Tests selected: $($catalog.Count) | Browsers: $($Browsers -join ', ')"
$catalog | Format-Table TestId, CodeId, Sc, NuiVersion, ExpectCount, HasBareEnsureBrowserFocus, RelativePath -AutoSize

if ($DryRun) {
    Write-Host "[DryRun] 実行はスキップしました。Desktop + NVDA 接続後に -DryRun なしで実行してください。" -ForegroundColor Yellow
    return
}

$headers = Initialize-McpSession -Url $McpUrl -AuthToken $Token

$ctxText = Invoke-McpTool -Url $McpUrl -Headers $headers -Id 2 -Name "get_project_context" -Arguments @{}
if ($ctxText -match '(?m)^project=([^;\r\n]+)') {
    $desktopProject = [System.IO.Path]::GetFullPath($Matches[1].Trim()).TrimEnd('\', '/')
    $localProject = [System.IO.Path]::GetFullPath($ProjectRoot).TrimEnd('\', '/')
    if (-not [string]::Equals($desktopProject, $localProject, [System.StringComparison]::OrdinalIgnoreCase)) {
        throw "Nuime Desktop MCP has a different project open: '$desktopProject' (expected '$localProject'). Open '$localProject' in Nuime Desktop before running this script."
    }
}

$deadline = (Get-Date).AddSeconds($WaitForNvdaSeconds)
while ($true) {
    $nvdaConnected = (Invoke-McpTool -Url $McpUrl -Headers $headers -Id 3 -Name "is_nvda_connected" -Arguments @{}).Trim()
    if ($nvdaConnected -eq "true") { break }
    if ((Get-Date) -ge $deadline) {
        throw "NVDA is not connected (is_nvda_connected=$nvdaConnected). Run 'nuime nvda wait', or pass -WaitForNvdaSeconds."
    }
    Start-Sleep -Seconds 5
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$results = @()
$reqId = 10

foreach ($browser in $Browsers) {
    Write-Host "`n--- Running browser: $browser ---" -ForegroundColor Green
    foreach ($item in $catalog) {
        $reqId++
        Write-Host "  [$browser] $($item.TestId) ($($item.RelativePath)) ... " -NoNewline

        $outText = Invoke-McpTool -Url $McpUrl -Headers $headers -Id $reqId -Name "run_program" -Arguments @{
            relative_path   = $item.RelativePath
            steps_only      = $false
            browser         = $browser
            timeout_seconds = $TimeoutSeconds
        }
        $parsed = Parse-RunProgramOutput -Text $outText

        $summary = $null
        $summaryPath = $null
        if (-not [string]::IsNullOrWhiteSpace($parsed.Directory)) {
            $summaryPath = Join-Path $parsed.Directory "summary.json"
        }
        elseif ($parsed.RunId) {
            $summaryPath = Join-Path $ProjectRoot "logs\$($parsed.RunId)\summary.json"
        }
        if ($summaryPath -and (Test-Path $summaryPath)) {
            $summary = Get-Content -Path $summaryPath -Raw -Encoding UTF8 | ConvertFrom-Json
        }

        # run_program の実出力は succeeded / verified / expectations_ok=N/M。
        # 旧実装は存在しない expectations_passed/failed を読み、完了した実行を常に PASS としていた。
        $expectationsAllPassed = $false
        if ($parsed.Expectations -match '^(\d+)/(\d+)$') {
            $expectationsAllPassed = ([int]$Matches[1] -eq [int]$Matches[2])
        }

        $outcome = if ($item.ExpectCount -eq 0) {
            if ($summary -and $summary.succeeded) { "NO_EXPECT" } else { "ERROR" }
        }
        elseif ($parsed.Error -or $parsed.Status -ne "ok") {
            "ERROR"
        }
        elseif ($parsed.Verified -eq "true" -or $expectationsAllPassed) {
            "PASS"
        }
        else {
            "FAIL"
        }

        $color = switch ($outcome) {
            "PASS"      { "Green" }
            "NO_EXPECT" { "Yellow" }
            default     { "Red" }
        }
        Write-Host "$outcome (run_id=$($parsed.RunId ?? '-'))" -ForegroundColor $color

        $results += [pscustomobject]@{
            TestId        = $item.TestId
            CodeId        = $item.CodeId
            Sc            = $item.Sc
            Url           = $item.Url
            RelativePath  = $item.RelativePath
            Browser       = $browser
            Outcome       = $outcome
            RunId         = $parsed.RunId
            ExpectCount   = $item.ExpectCount
            Error         = $parsed.Error
            ErrorMessage  = $summary.errorMessage ?? $parsed.ErrorHint
            Note          = $summary.note
        }
    }
}

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
}

$jsonPath = Join-Path $OutputDir "as-report-$timestamp.json"
$mdPath = Join-Path $OutputDir "as-report-$timestamp.md"

$results | ConvertTo-Json -Depth 6 | Set-Content -Path $jsonPath -Encoding UTF8

# Markdown マトリクス生成
$md = New-Object System.Text.StringBuilder
[void]$md.AppendLine("# WAIC as_test アクセシビリティ・サポーテッド (AS) 検証レポート")
[void]$md.AppendLine("")
[void]$md.AppendLine("- 生成日時: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')")
[void]$md.AppendLine("- スイート: ``$Suite`` (対象 $($catalog.Count) 件)")
[void]$md.AppendLine("- ブラウザ: $($Browsers -join ', ')")
[void]$md.AppendLine("- スクリーンリーダー: NVDA (Nuime Desktop リレー経由)")
[void]$md.AppendLine("")
[void]$md.AppendLine("## AS 結果マトリクス")
[void]$md.AppendLine("")
$headerCols = @("Test ID", "Code", "SC", "URL") + $Browsers
[void]$md.AppendLine("| " + ($headerCols -join " | ") + " |")
[void]$md.AppendLine("| " + (($headerCols | ForEach-Object { "---" }) -join " | ") + " |")

foreach ($item in $catalog) {
    $cells = @($item.TestId, $item.CodeId, $item.Sc, $item.Url)
    foreach ($b in $Browsers) {
        $r = $results | Where-Object { $_.RelativePath -eq $item.RelativePath -and $_.Browser -eq $b } | Select-Object -First 1
        if ($null -eq $r) {
            $cells += "-"
        }
        elseif ($r.RunId) {
            $cells += "$($r.Outcome) (``$($r.RunId)``)"
        }
        else {
            $cells += "$($r.Outcome)"
        }
    }
    [void]$md.AppendLine("| " + ($cells -join " | ") + " |")
}

$failures = $results | Where-Object { $_.Outcome -in @("FAIL", "ERROR") }
if ($failures.Count -gt 0) {
    [void]$md.AppendLine("")
    [void]$md.AppendLine("## 失敗・エラー詳細")
    [void]$md.AppendLine("")
    foreach ($f in $failures) {
        [void]$md.AppendLine("- **$($f.TestId)** [``$($f.Browser)``] ($($f.Outcome), run_id=``$($f.RunId)``): $($f.ErrorMessage ?? $f.Error ?? '詳細不明')")
    }
}

$md.ToString() | Set-Content -Path $mdPath -Encoding UTF8

Write-Host "`n=== AS レポート出力完了 ===" -ForegroundColor Cyan
Write-Host "Markdown: $mdPath"
Write-Host "JSON:     $jsonPath"

if ($null -ne $failures -and $failures.Count -gt 0) {
    Write-Host "FAILED: $($failures.Count) 件（FAIL/ERROR）" -ForegroundColor Red
    exit 1
}
exit 0
