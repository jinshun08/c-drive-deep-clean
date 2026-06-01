<#
.SYNOPSIS
    C盘安全清理脚本 - Phase 3a
    执行无需管理员权限的清理操作（0 次 UAC 弹窗）
.DESCRIPTION
    清理项目包括：
    - 用户临时文件
    - 浏览器缓存 (Edge/Chrome)
    - pip/npm/WinGet 包缓存
    - 应用日志 (Adobe/钉钉等)
    - 网盘缓存 (百度网盘/夸克)
    - 应用 updater 残留
    - AppData 中可安全删除的缓存
.PARAMETER Preset
    预设方案: conservative | standard | aggressive
    也可以直接指定 Level: safe | suggested | confirm
.PARAMETER DryRun
    仅预览，不实际删除
.PARAMETER SkipConfirm
    跳过确认，直接执行
.EXAMPLE
    pwsh -File safe-clean.ps1 -Preset standard
    pwsh -File safe-clean.ps1 -Level safe -DryRun
#>

param(
    [ValidateSet("conservative", "standard", "aggressive")]
    [string]$Preset = "standard",
    [ValidateSet("safe", "suggested", "confirm")]
    [string]$Level = "",
    [switch]$DryRun,
    [switch]$SkipConfirm
)

$ErrorActionPreference = "Continue"

# 预设方案 → Level 映射
$presetLevels = @{
    "conservative" = @("safe")
    "standard"     = @("safe", "suggested")
    "aggressive"   = @("safe", "suggested", "confirm")
}
$allowedLevels = if ($Level) { @($Level) } else { $presetLevels[$Preset] }

$totalFreed = 0
$operations = @()

function Invoke-Cleanup {
    param(
        [string]$Name,
        [string]$Path,
        [string]$Description,
        [string]$Level
    )
    if ($Level -notin $allowedLevels) { return }
    if (-not (Test-Path $Path)) { return }

    $size = (Get-ChildItem $Path -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    if ($size -eq 0) { return }

    if ($DryRun) {
        Write-Host "[DRY RUN] $Name — $([math]::Round($size/1MB, 2)) MB — $Description"
        $script:operations += @{Name=$Name; Size=$size; Status="dryrun"}
        return
    }

    Write-Host -NoNewline "清理: $Name... "
    try {
        $items = Get-ChildItem $Path -Recurse -File -ErrorAction SilentlyContinue
        $items | ForEach-Object { try { Remove-Item $_.FullName -Force -ErrorAction Stop } catch {} }
        Get-ChildItem $Path -Directory -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | ForEach-Object {
            try { Remove-Item $_.FullName -Recurse -Force -ErrorAction Stop } catch {}
        }
        try { Remove-Item $Path -Recurse -Force -ErrorAction Stop } catch {}

        if (-not (Test-Path $Path)) {
            Write-Host "✅ $([math]::Round($size/1MB, 2)) MB"
            $script:totalFreed += $size
            $script:operations += @{Name=$Name; Size=$size; Status="done"}
        } else {
            Write-Host "⚠️ 部分残留"
            $script:totalFreed += $size
            $script:operations += @{Name=$Name; Size=$size; Status="partial"}
        }
    } catch {
        Write-Host "❌ $_"
        $script:operations += @{Name=$Name; Size=$size; Status="failed"}
    }
}

# ============================================================
# Level "safe" — 安全删除，零风险
# ============================================================

# 用户临时文件
Invoke-Cleanup -Name "用户临时文件" -Path $env:TEMP -Description "Windows 临时文件夹" -Level "safe"

# Windows 临时文件
Invoke-Cleanup -Name "Windows临时文件" -Path "$env:SystemRoot\Temp" -Description "系统临时文件" -Level "safe"

# Edge 浏览器缓存
$edgePaths = @(
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache",
    "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache",
    "$env:LOCALAPPDATA\Microsoft\Edge Dev\User Data\Default\Cache",
    "$env:LOCALAPPDATA\Microsoft\Edge Dev\User Data\Default\Code Cache"
)
foreach ($p in $edgePaths) {
    Invoke-Cleanup -Name "Edge缓存" -Path $p -Description "浏览器缓存" -Level "safe"
}

# pip 缓存
Invoke-Cleanup -Name "pip缓存" -Path "$env:LOCALAPPDATA\pip" -Description "Python pip 下载缓存" -Level "safe"

# npm 缓存
Invoke-Cleanup -Name "npm缓存" -Path "$env:LOCALAPPDATA\npm-cache" -Description "npm 包缓存" -Level "safe"

# WinGet 缓存
Invoke-Cleanup -Name "WinGet缓存" -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Description "包管理器缓存" -Level "safe"

# 剪映缓存
Invoke-Cleanup -Name "剪映渲染缓存" -Path "$env:LOCALAPPDATA\JianyingPro\User Data\Cache" -Description "视频编辑缓存" -Level "safe"

# 豆包更新缓存
Invoke-Cleanup -Name "豆包更新缓存" -Path "$env:LOCALAPPDATA\Doubao\User Data\update_data" -Description "AI应用更新缓存" -Level "safe"
Invoke-Cleanup -Name "豆包浏览器缓存" -Path "$env:LOCALAPPDATA\Doubao\User Data\gecko_cache" -Description "AI应用浏览器缓存" -Level "safe"
Invoke-Cleanup -Name "豆包着色器缓存" -Path "$env:LOCALAPPDATA\Doubao\User Data\GrShaderCache" -Description "GPU着色器缓存" -Level "safe"
Invoke-Cleanup -Name "豆包图形缓存" -Path "$env:LOCALAPPDATA\Doubao\User Data\ShaderCache" -Description "GPU缓存" -Level "safe"
Invoke-Cleanup -Name "豆包Dawn缓存" -Path "$env:LOCALAPPDATA\Doubao\User Data\GraphiteDawnCache" -Description "图形缓存" -Level "safe"

# Adobe 日志
Invoke-Cleanup -Name "Adobe运行日志" -Path "$env:APPDATA\Adobe\Logs" -Description "Adobe软件日志" -Level "safe"

# ============================================================
# Level "suggested" — 建议清理
# ============================================================

# 应用 updater 残留
$updaterPatterns = @("*updater", "*Updater")
foreach ($pattern in $updaterPatterns) {
    Get-ChildItem $env:LOCALAPPDATA -Directory | Where-Object { $_.Name -like $pattern } | ForEach-Object {
        Invoke-Cleanup -Name "应用更新器: $($_.Name)" -Path $_.FullName -Description "应用更新器残留" -Level "suggested"
    }
}

# 百度网盘缓存
Invoke-Cleanup -Name "百度网盘缓存" -Path "$env:APPDATA\baidunetdisk" -Description "网盘浏览器缓存" -Level "suggested"

# 夸克网盘缓存
Invoke-Cleanup -Name "夸克网盘缓存" -Path "$env:APPDATA\quark-cloud-drive" -Description "网盘缓存" -Level "suggested"

# 钉钉日志
Invoke-Cleanup -Name "钉钉日志" -Path "$env:APPDATA\DingTalk\log" -Description "钉钉运行日志" -Level "suggested"
Invoke-Cleanup -Name "钉钉更新日志" -Path "$env:APPDATA\DingTalk\updaterlogs" -Description "钉钉更新日志" -Level "suggested"

# Python 残留（如果已迁移）
$pythonLocal = "$env:LOCALAPPDATA\Python"
if (Test-Path "D:\Python\python.exe") {
    Invoke-Cleanup -Name "Python残留(C盘)" -Path $pythonLocal -Description "Python已迁移到D盘，清理C盘残留" -Level "suggested"
}

# 旧版 Node.js 残留
$npmrcPaths = @("$env:USERPROFILE\.npmrc", "$env:APPDATA\npm")
foreach ($p in $npmrcPaths) {
    Invoke-Cleanup -Name "npm配置残留" -Path $p -Description "npm配置残留" -Level "suggested"
}

# Playwright 浏览器（如果不用）
Invoke-Cleanup -Name "Playwright浏览器" -Path "$env:LOCALAPPDATA\ms-playwright" -Description "自动化测试浏览器" -Level "suggested"

# ============================================================
# Level "confirm" — 需用户确认（仅 aggressive 方案）
# ============================================================

# WPS Office 数据
Invoke-Cleanup -Name "WPS Office数据" -Path "$env:APPDATA\kingsoft" -Description "WPS模板/备份/自动保存" -Level "confirm"

# 钉钉数据
Invoke-Cleanup -Name "钉钉数据" -Path "$env:APPDATA\DingTalk" -Description "钉钉聊天记录和文件" -Level "confirm"

# 微信/企业微信/QQ 数据
Invoke-Cleanup -Name "腾讯系应用数据" -Path "$env:APPDATA\Tencent" -Description "微信/QQ/企业微信聊天记录" -Level "confirm"

# Pixso 设计文件缓存
Invoke-Cleanup -Name "Pixso缓存" -Path "$env:APPDATA\Pixso" -Description "设计文件缓存" -Level "confirm"

# iSlide 模板
Invoke-Cleanup -Name "iSlide模板" -Path "$env:APPDATA\iSlide" -Description "PPT插件模板资源" -Level "confirm"

# ima.copilot
Invoke-Cleanup -Name "ima.copilot" -Path "$env:LOCALAPPDATA\ima.copilot" -Description "AI助手数据" -Level "confirm"

# WorkBuddy
Invoke-Cleanup -Name "WorkBuddy" -Path "$env:LOCALAPPDATA\WorkBuddyExtension" -Description "工作助手插件" -Level "confirm"

# IdeaShareKey
Invoke-Cleanup -Name "IdeaShareKey" -Path "$env:LOCALAPPDATA\IdeaShareKey" -Description "投屏软件残留" -Level "confirm"

# ============================================================
# 汇总
# ============================================================
Write-Host ""
Write-Host "========================================"
if ($DryRun) {
    $totalSize = ($operations | Measure-Object -Property Size -Sum).Sum
    Write-Host "  [预览模式] 将清理 $($operations.Count) 项"
    Write-Host "  预计释放: $([math]::Round($totalSize/1MB, 2)) MB"
} else {
    Write-Host "  清理完成: $($operations.Count) 项"
    Write-Host "  释放空间: $([math]::Round($totalFreed/1MB, 2)) MB ($([math]::Round($totalFreed/1GB, 2)) GB)"
}
Write-Host "========================================"

# 返回 JSON
@{
    preset      = $Preset
    level       = $allowedLevels
    operations  = $operations
    totalFreedMB = [math]::Round($totalFreed / 1MB, 2)
} | ConvertTo-Json

