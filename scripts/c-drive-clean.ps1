<#
.SYNOPSIS
    C盘深度清理 — 一键全流程入口
.DESCRIPTION
    串联 Phase 1-4，支持三种预设方案。
    整个流程仅弹 1 次 UAC 确认。
.PARAMETER Preset
    conservative (保守, ~5-10 GB) | standard (标准, ~15-20 GB) | aggressive (深度, ~20-30 GB)
.PARAMETER NonInteractive
    非交互模式，直接执行不询问
.PARAMETER SkipAdmin
    跳过管理员操作（仅执行 safe-clean）
.EXAMPLE
    pwsh -File c-drive-clean.ps1 -Preset standard
    pwsh -File c-drive-clean.ps1 -Preset aggressive -NonInteractive
#>

param(
    [ValidateSet("conservative", "standard", "aggressive")]
    [string]$Preset = "standard",
    [switch]$NonInteractive,
    [switch]$SkipAdmin
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$scanScript = Join-Path $scriptDir "scan-cdrive.ps1"
$safeScript  = Join-Path $scriptDir "safe-clean.ps1"
$adminScript = Join-Path $scriptDir "admin-clean.bat"
$verifyScript = Join-Path $scriptDir "verify-clean.ps1"

# ============================================================
# Phase 1: 深度扫描
# ============================================================
Write-Host "╔══════════════════════════════════════════╗"
Write-Host "║  Phase 1/4: 深度扫描 C盘               ║"
Write-Host "╚══════════════════════════════════════════╝"
Write-Host ""
$beforeJson = Join-Path $env:TEMP "c-clean-before.json"
$scanOutput = & pwsh -NoProfile -File $scanScript -Output json 2>&1
$scanOutput | Out-File -FilePath $beforeJson -Encoding UTF8 -Force

try {
    $scanData = $scanOutput | ConvertFrom-Json
} catch {
    Write-Host "扫描失败，无法解析 JSON。"
    Write-Host $scanOutput
    exit 1
}

# 显示概览
$scanData.categories | ForEach-Object {
    if ($_.count -gt 0) {
        Write-Host "$($_.label): $($_.count) 项, $($_.totalMB) MB"
    }
}
Write-Host ""

# ============================================================
# Phase 2: 确认方案
# ============================================================
Write-Host "╔══════════════════════════════════════════╗"
Write-Host "║  Phase 2/4: 确认清理方案               ║"
Write-Host "╚══════════════════════════════════════════╝"
Write-Host ""

$presetInfo = @{
    conservative = @{desc="保守方案"; items="仅安全删除项 (Level 1)"; risk="零风险"}
    standard     = @{desc="标准方案"; items="安全删除 + 建议清理 (Level 1+2)"; risk="极低风险"}
    aggressive   = @{desc="深度方案"; items="全部可清理项 (Level 1+2+3)"; risk="需确认"}
}

$info = $presetInfo[$Preset]
Write-Host "当前选择: $($info.desc)"
Write-Host "清理范围: $($info.items)"
Write-Host "风险等级: $($info.risk)"
Write-Host ""

if (-not $NonInteractive) {
    Write-Host "按 Enter 继续，Ctrl+C 取消..."
    Read-Host
}

# ============================================================
# Phase 3a: 安全清理 (无需管理员)
# ============================================================
Write-Host ""
Write-Host "╔══════════════════════════════════════════╗"
Write-Host "║  Phase 3a/4: 安全清理 (0次弹窗)        ║"
Write-Host "╚══════════════════════════════════════════╝"
Write-Host ""

& pwsh -NoProfile -File $safeScript -Preset $Preset

# ============================================================
# Phase 3b: 管理员清理 (仅 1 次弹窗)
# ============================================================
if (-not $SkipAdmin) {
    Write-Host ""
    Write-Host "╔══════════════════════════════════════════╗"
    Write-Host "║  Phase 3b/4: 管理员清理                ║"
    Write-Host "║  ⚠️ 即将弹出 1 次 UAC 确认窗口       ║"
    Write-Host "║  请点击「是」以继续                  ║"
    Write-Host "╚══════════════════════════════════════════╝"
    Write-Host ""

    if (-not $NonInteractive) {
        Write-Host "按 Enter 执行管理员操作..."
        Read-Host
    }

    Start-Process cmd -ArgumentList "/c `"$adminScript`"" -Verb RunAs -Wait
}

# ============================================================
# Phase 4: 验证
# ============================================================
Write-Host ""
Write-Host "╔══════════════════════════════════════════╗"
Write-Host "║  Phase 4/4: 验证清理结果              ║"
Write-Host "╚══════════════════════════════════════════╝"
Write-Host ""

& pwsh -NoProfile -File $verifyScript -BeforePath $beforeJson

Write-Host ""
Write-Host "🎉 C盘深度清理全部完成!"

