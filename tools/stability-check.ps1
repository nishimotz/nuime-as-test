# SPDX-FileCopyrightText: 2026 Shuaruta Inc.
# SPDX-License-Identifier: CC-BY-4.0
#Requires -Version 7.0
<#
.SYNOPSIS
    NUI テストを同じ条件で N 回実行し、テストごとの合格率と失敗理由を出す。

.DESCRIPTION
    1 回緑だっただけでは「安定」と判断できない。同じテストを繰り返し実行し、
    合格率・失敗回数・最後の失敗理由を Markdown / JSON にまとめる。

.EXAMPLE
    # NVDA 接続を 60 秒まで待ち、コア群を 5 回ずつ実行
    .\tools\stability-check.ps1 -Suite core -Repeat 5 -WaitForNvdaSeconds 60
#>
[CmdletBinding()]
param(
    [ValidateSet("core", "waic", "all")]
    [string]$Suite = "core",

    [string[]]$Browsers = @("firefox"),

    [int]$Repeat = 5,

    [string]$McpUrl = "http://127.0.0.1:3002/mcp",

    [string]$Token = $env:NUIME_MCP_AUTH_TOKEN,

    [int]$TimeoutSeconds = 90,

    [int]$WaitForNvdaSeconds = 0,

    [double]$MinPassRate = 1.0,

    [switch]$IncludeNoExpect,

    [switch]$DryRun,

    [string]$OutputDir
)

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputDir)) { $OutputDir = Join-Path $ProjectRoot "logs" }

function Parse-McpJsonRpcPayload {
    param([string]$RawBody)
    $trimmed = $RawBody.Trim()
    if ($trimmed.StartsWith("{")) { return ($trimmed | ConvertFrom-Json) }
    foreach ($line in ($trimmed -split "`r?`n")) {
        if ($line.StartsWith("data:")) {
            $payload = $line.Substring(5).Trim()
            if ($payload.StartsWith("{")) { return ($payload | ConvertFrom-Json) }
        }
    }
    throw "MCP response is not JSON-RPC: $($trimmed.Substring(0, [Math]::Min(200, $trimmed.Length)))"
}

function Invoke-McpPost {
    param([string]$Url, [hashtable]$Headers, [hashtable]$Payload)
    $json = $Payload | ConvertTo-Json -Depth 10 -Compress
    $resp = Invoke-WebRequest -Uri $Url -Method Post -Headers $Headers -ContentType "application/json" -Body $json -UseBasicParsing
    $sessionId = $null
    if ($resp.Headers["Mcp-Session-Id"]) { $sessionId = ($resp.Headers["Mcp-Session-Id"] | Select-Object -First 1) }
    return [pscustomobject]@{ SessionId = $sessionId; Body = (Parse-McpJsonRpcPayload -RawBody $resp.Content) }
}

function Initialize-McpSession {
    param([string]$Url, [string]$AuthToken)
    $headers = @{ "Accept" = "application/json, text/event-stream" }
    if (-not [string]::IsNullOrWhiteSpace($AuthToken)) { $headers["Authorization"] = "Bearer $AuthToken" }
    $init = @{ jsonrpc = "2.0"; id = 1; method = "initialize"; params = @{ protocolVersion = "2025-06-18"; capabilities = @{}; clientInfo = @{ name = "nuime-as-test-stability"; version = "0.1.0" } } }
    $resp = Invoke-McpPost -Url $Url -Headers $headers -Payload $init
    if ($resp.SessionId) { $headers["Mcp-Session-Id"] = $resp.SessionId }
    $notif = @{ jsonrpc = "2.0"; method = "notifications/initialized"; params = @{} }
    try { $null = Invoke-WebRequest -Uri $Url -Method Post -Headers $headers -ContentType "application/json" -Body ($notif | ConvertTo-Json -Compress) -UseBasicParsing } catch { }
    return $headers
}

function Invoke-McpTool {
    param([string]$Url, [hashtable]$Headers, [int]$Id, [string]$Name, [hashtable]$Arguments)
    $payload = @{ jsonrpc = "2.0"; id = $Id; method = "tools/call"; params = @{ name = $Name; arguments = $Arguments } }
    $resp = Invoke-McpPost -Url $Url -Headers $Headers -Payload $payload
    if ($resp.Body.error) { throw "MCP JSON-RPC error ($Name): $($resp.Body.error.message)" }
    $parts = @()
    foreach ($c in $resp.Body.result.content) {
        if ($c.type -eq "text" -and $null -ne $c.text) { $parts += $c.text }
    }
    return ($parts -join "`n")
}

function Get-Catalog {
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
        $meta = @{}
        $expectCount = 0
        foreach ($line in (Get-Content -Path $file.FullName -Encoding UTF8)) {
            if ($line -match '^# META ([\w-]+)=(.+)$') { $meta[$Matches[1]] = $Matches[2].Trim() }
            elseif ($line -match '^\s*(expect|assert)\b') { $expectCount++ }
        }
        if (-not $AllowNoExpect -and $expectCount -eq 0) { continue }
        if ($meta.ContainsKey("status")) { continue }
        $catalog += [pscustomobject]@{
            TestId       = $meta["test-id"] ?? $file.BaseName
            RelativePath = "programs/$($file.Name)"
            ExpectCount  = $expectCount
        }
    }
    return $catalog
}

function New-ResultRow {
    param($Item, $Browser, $Outcome, $RunId, $Detail)
    return [pscustomobject]@{ TestId = $Item.TestId; Browser = $Browser; Outcome = $Outcome; RunId = $RunId; Detail = $Detail }
}

$catalog = Get-Catalog -ProgramsDir (Join-Path $ProjectRoot "programs") -SuiteMode $Suite -AllowNoExpect ([bool]$IncludeNoExpect)
Write-Host "=== WAIC stability check ($Suite, $Repeat runs) ===" -ForegroundColor Cyan
Write-Host "Tests: $($catalog.Count) | Browsers: $($Browsers -join ', ')"
if ($DryRun) { $catalog | Format-Table TestId, ExpectCount, RelativePath -AutoSize; return }

if ($catalog.Count -eq 0) { throw "no tests selected for suite '$Suite'" }

$headers = Initialize-McpSession -Url $McpUrl -AuthToken $Token
$deadline = (Get-Date).AddSeconds($WaitForNvdaSeconds)
while ($true) {
    $connected = (Invoke-McpTool -Url $McpUrl -Headers $headers -Id 2 -Name "is_nvda_connected" -Arguments @{}).Trim()
    if ($connected -eq "true") { break }
    if ((Get-Date) -ge $deadline) {
        throw "NVDA is not connected (is_nvda_connected=$connected). Run 'nuime nvda wait', or pass -WaitForNvdaSeconds."
    }
    Start-Sleep -Seconds 5
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$rows = @()
$reqId = 100
foreach ($browser in $Browsers) {
    foreach ($item in $catalog) {
        for ($i = 1; $i -le $Repeat; $i++) {
            $reqId++
            Write-Host ("  [$browser] {0} run {1}/{2} ... " -f $item.TestId, $i, $Repeat) -NoNewline
            try {
                $outText = Invoke-McpTool -Url $McpUrl -Headers $headers -Id $reqId -Name "run_program" -Arguments @{
                    relative_path = $item.RelativePath; steps_only = $false; browser = $browser; timeout_seconds = $TimeoutSeconds
                }
                $kv = @{}
                foreach ($line in ($outText -split "`r?`n")) { if ($line -match '^([a-zA-Z0-9_]+)=(.*)$') { $kv[$Matches[1]] = $Matches[2] } }
                $runId = $kv["run_id"]
                if ($kv["error"] -or $kv["status"] -ne "ok") {
                    $rows += New-ResultRow $item $browser "ERROR" $runId ($kv["error"] ?? "status=$($kv['status'])")
                    Write-Host "ERROR" -ForegroundColor Red
                    continue
                }
                $expectations = $kv["expectations_ok"]
                $allPassed = $false
                if ($expectations -match '^(\d+)/(\d+)$') { $allPassed = ([int]$Matches[1] -eq [int]$Matches[2]) }
                $outcome = if ($kv["verified"] -eq "true" -or $allPassed) { "PASS" } else { "FAIL" }
                $rows += New-ResultRow $item $browser $outcome $runId ("expectations_ok=$expectations")
                $color = if ($outcome -eq "PASS") { "Green" } else { "Red" }
                Write-Host $outcome -ForegroundColor $color
            }
            catch {
                $rows += New-ResultRow $item $browser "ERROR" $null $_.Exception.Message
                Write-Host "ERROR ($($_.Exception.Message))" -ForegroundColor Red
            }
        }
    }
}

$summary = @()
foreach ($group in ($rows | Group-Object TestId, Browser)) {
    $pass = @($group.Group | Where-Object Outcome -eq "PASS").Count
    $total = $group.Group.Count
    $lastDetail = ($group.Group | Where-Object Outcome -ne "PASS" | Select-Object -Last 1).Detail
    $summary += [pscustomobject]@{
        TestId   = $group.Group[0].TestId
        Browser  = $group.Group[0].Browser
        Pass     = $pass
        Total    = $total
        Rate     = [Math]::Round($pass / $total, 3)
        LastFail = $lastDetail
    }
}

$dir = Join-Path $OutputDir "stability-$timestamp"
New-Item -ItemType Directory -Path $dir -Force | Out-Null
$jsonPath = Join-Path $dir "stability.json"
$mdPath = Join-Path $dir "stability.md"
$summary | ConvertTo-Json -Depth 5 | Set-Content -Path $jsonPath -Encoding UTF8

$md = [System.Text.StringBuilder]::new()
[void]$md.AppendLine("# WAIC stability check ($Suite)")
[void]$md.AppendLine("")
[void]$md.AppendLine("Runs per test: $Repeat | Browsers: $($Browsers -join ', ') | $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
[void]$md.AppendLine("")
[void]$md.AppendLine("| Test | Browser | Pass | Rate | Last failure |")
[void]$md.AppendLine("|---|---|---:|---:|---|")
foreach ($s in $summary) {
    $fail = if ($s.LastFail) { $s.LastFail } else { "-" }
    [void]$md.AppendLine("| $($s.TestId) | $($s.Browser) | $($s.Pass)/$($s.Total) | $($s.Rate) | $fail |")
}
$md.ToString() | Set-Content -Path $mdPath -Encoding UTF8

Write-Host "`n=== Summary ===" -ForegroundColor Cyan
$summary | Format-Table TestId, Browser, Pass, Total, Rate, LastFail -AutoSize
Write-Host "Markdown: $mdPath"
Write-Host "JSON:     $jsonPath"

$unstable = @($summary | Where-Object { $_.Rate -lt $MinPassRate })
if ($unstable.Count -gt 0) {
    Write-Host "UNSTABLE: $($unstable.Count) test/browser combinations below rate $MinPassRate" -ForegroundColor Yellow
    exit 1
}
exit 0
