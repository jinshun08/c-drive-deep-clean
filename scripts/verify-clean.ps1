<#
.SYNOPSIS
    C盘清理验证脚本 - Phase 4
    对比清理前后的磁盘状态，生成 Markdown 报告
.PARAMETER BeforePath
    清理前的扫描 JSON 文件路径（可选）
.PARAMETER AfterPath
    清理后的扫描 JSON 文件路径（可选）
    如不提供，自动扫描当前状态
.EXAMPLE
    pwsh -File verify-clean.ps1 -BeforePath before.json
    pwsh -File verify-clean.ps1  (实时对比)
#>

param(
    [string]$BeforePath = "",
    [string]$AfterPath = ""
)

# 获取当前磁盘状态
$drive = Get-PSDrive -Name C -ErrorAction SilentlyContinue
$current = @{
    totalGB  = [math]::Round(($drive.Used + $drive.Free) / 1GB, 2)
    usedGB   = [math]::Round($drive.Used / 1GB, 2)
    freeGB   = [math]::Round($drive.Free / 1GB, 2)
    freePct  = [math]::Round($drive.Free / ($drive.Used + $drive.Free) * 100, 1)
}

# 读取之前的数据
$before = $null
if ($BeforePath -and (Test-Path $BeforePath)) {
    $before = Get-Content $BeforePath | ConvertFrom-Json
    $beforeDisk = $before.disk
} else {
    $beforeDisk = $null
}

# 生成报告
Write-Host ""
Write-Host "╔══════════════════════════════════════════════╗"
Write-Host "║        C盘深度清理 — 验证报告               ║"
Write-Host "╠══════════════════════════════════════════════╣"
Write-Host "║ 当前: 总 $($current.totalGB) GB | 已用 $($current.usedGB) GB | 可用 $($current.freeGB) GB ($($current.freePct)%)"
if ($beforeDisk) {
    $freedGB = [math]::Round(($current.freeGB - [double]$beforeDisk.freeGB), 2)
    Write-Host "║ 释放: $freedGB GB"
}
Write-Host "╚══════════════════════════════════════════════╝"
Write-Host ""

# 检查关键清理项是否已处理
Write-Host "### 清理状态验证"
Write-Host ""
Write-Host "| 项目 | 状态 |"
Write-Host "|------|------|"

$checks = @(
    @{Name="休眠文件"; Path="C:\hiberfil.sys"},
    @{Name="Adobe 日志"; Path="$env:APPDATA\Adobe\Logs"},
    @{Name="pip 缓存"; Path="$env:LOCALAPPDATA\pip"},
    @{Name="npm 缓存"; Path="$env:LOCALAPPDATA\npm-cache"},
    @{Name="Python 残留"; Path="$env:LOCALAPPDATA\Python"},
    @{Name="百度网盘缓存"; Path="$env:APPDATA\baidunetdisk"},
    @{Name="夸克网盘缓存"; Path="$env:APPDATA\quark-cloud-drive"},
    @{Name="剪映缓存"; Path="$env:LOCALAPPDATA\JianyingPro\User Data\Cache"},
    @{Name="豆包更新缓存"; Path="$env:LOCALAPPDATA\Doubao\User Data\update_data"},
    @{Name="驱动更新缓存"; Path="C:\ProgramData\Comms\PCManager\DriverUpgrade\Update"},
    @{Name="荣耀SDK记录"; Path="C:\ProgramData\HonorSDK\Records"},
    @{Name="奇安信安全日志"; Path="C:\ProgramData\QI-ANXIN Security SDK\Log"},
    @{Name="搜狗输入法缓存"; Path="C:\ProgramData\SogouInput"}
)

foreach ($c in $checks) {
    if (Test-Path $c.Path) {
        $remaining = (Get-ChildItem $c.Path -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
        if ($remaining -lt 10MB) {
            Write-Host "| $($c.Name) | ✅ 已清理 (残留 $([math]::Round($remaining/1MB, 0)) MB) |"
        } else {
            Write-Host "| $($c.Name) | ⚠️ 仍有 $([math]::Round($remaining/1MB, 0)) MB |"
        }
    } else {
        Write-Host "| $($c.Name) | ✅ 已清理 |"
    }
}

Write-Host ""
Write-Host "> 扫描时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

# 输出 JSON
@{
    scanTime = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    disk     = $current
    freedGB  = if ($beforeDisk) { [math]::Round(($current.freeGB - [double]$beforeDisk.freeGB), 2) } else { $null }
} | ConvertTo-Json

