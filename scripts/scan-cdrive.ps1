<#
.SYNOPSIS
    C盘深度扫描脚本 - Phase 1
    扫描 C 盘所有可清理/可迁移项，输出标准 JSON
.DESCRIPTION
    全面扫描 C 盘空间占用，覆盖 9 大类目：
    系统文件、Windows目录、Program Files、ProgramData、
    AppData、用户文件夹、浏览器缓存、开发工具缓存、网盘缓存
.PARAMETER Output
    输出格式: json (默认) | text
.PARAMETER Path
    目标盘符，默认 C:\
.PARAMETER MinFileSizeMB
    扫描大文件的最低阈值 (MB)，默认 50
.EXAMPLE
    pwsh -File scan-cdrive.ps1 -Output json
    pwsh -File scan-cdrive.ps1 -Path D:\ -MinFileSizeMB 100
.OUTPUTS
    JSON: { "disk": {...}, "categories": [...], "findings": [...] }
#>

param(
    [ValidateSet("json", "text")]
    [string]$Output = "json",
    [string]$Path = "C:\",
    [int]$MinFileSizeMB = 50
)

$ErrorActionPreference = "SilentlyContinue"
$results = @{
    scanTime    = (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    computerName = $env:COMPUTERNAME
    userName    = $env:USERNAME
    disk        = @{}
    categories  = @()
    findings    = @()
}

# ============================================================
# 工具函数
# ============================================================
function Get-FolderSize {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return 0 }
    $size = (Get-ChildItem $Path -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    return $size
}

function Get-FolderSizeFast {
    param([string]$Path, [int]$MaxDepth = 2)
    if (-not (Test-Path $Path)) { return 0 }
    $size = (Get-ChildItem $Path -Recurse -File -Depth $MaxDepth -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    return $size
}

function Add-Finding {
    param(
        [string]$Category,
        [string]$Name,
        [string]$Path,
        [long]$SizeBytes,
        [string]$Level,
        [string]$Description,
        [string]$Action
    )
    $finding = @{
        category    = $Category
        name        = $Name
        path        = $Path
        sizeMB      = [math]::Round($SizeBytes / 1MB, 2)
        sizeGB      = [math]::Round($SizeBytes / 1GB, 3)
        level       = $Level        # safe | suggested | confirm | dangerous
        description = $Description
        action      = $Action
        needsAdmin  = $false
    }
    $results.findings += $finding
}

# ============================================================
# 1. 磁盘基本信息
# ============================================================
$drive = Get-PSDrive -Name $Path[0] -ErrorAction SilentlyContinue
if ($drive) {
    $results.disk = @{
        totalGB  = [math]::Round(($drive.Used + $drive.Free) / 1GB, 2)
        usedGB   = [math]::Round($drive.Used / 1GB, 2)
        freeGB   = [math]::Round($drive.Free / 1GB, 2)
        freePct  = [math]::Round($drive.Free / ($drive.Used + $drive.Free) * 100, 1)
    }
}

# ============================================================
# 2. C:\ 根目录大文件 (hiberfil, pagefile, swapfile)
# ============================================================
$rootFiles = Get-ChildItem $Path -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt ($MinFileSizeMB * 1MB) }
foreach ($f in $rootFiles) {
    $level = "safe"
    $desc = ""
    $action = ""
    $needsAdmin = $false
    switch -Wildcard ($f.Name) {
        "hiberfil.sys" {
            $level = "safe"
            $desc = "系统休眠文件。关闭休眠可释放此空间，不影响正常使用"
            $action = "以管理员运行: powercfg /h off"
            $needsAdmin = $true
        }
        "pagefile.sys" {
            $level = "dangerous"
            $desc = "虚拟内存页面文件。不建议删除，可迁移到其他盘"
            $action = "通过系统属性 > 高级 > 性能设置 > 虚拟内存修改位置"
            $needsAdmin = $true
        }
        "swapfile.sys" {
            $level = "dangerous"
            $desc = "系统交换文件，不建议删除"
            $action = "随 pagefile.sys 管理"
            $needsAdmin = $true
        }
        default {
            $level = "confirm"
            $desc = "C盘根目录大文件"
            $action = "请手动确认是否需要删除"
        }
    }
    Add-Finding -Category "根目录大文件" -Name $f.Name -Path $f.FullName -SizeBytes $f.Length -Level $level -Description $desc -Action $action
    if ($needsAdmin) { $results.findings[-1].needsAdmin = $true }
}

# ============================================================
# 3. C:\Windows 大子目录
# ============================================================
$winDirs = @{
    "WinSxS"             = @{Level="suggested"; Desc="Windows 组件存储，可通过 DISM 清理"; Action="DISM /online /cleanup-image /startcomponentcleanup"}
    "Installer"          = @{Level="suggested"; Desc="MSI 安装包缓存和补丁文件"; Action="可清理孤立补丁文件"}
    "SoftwareDistribution" = @{Level="safe"; Desc="Windows Update 下载缓存"; Action="删除 Download 子文件夹"}
    "Temp"               = @{Level="safe"; Desc="Windows 临时文件"; Action="直接删除"}
    "Logs"               = @{Level="safe"; Desc="Windows 日志文件"; Action="可安全清理"}
    "Prefetch"           = @{Level="safe"; Desc="预读取文件缓存"; Action="可安全清理"}
}
foreach ($dir in $winDirs.Keys) {
    $fullPath = Join-Path "$Path\Windows" $dir
    $size = Get-FolderSize -Path $fullPath
    if ($size -gt ($MinFileSizeMB * 1MB)) {
        Add-Finding -Category "Windows目录" -Name "Windows\$dir" -Path $fullPath -SizeBytes $size `
            -Level $winDirs[$dir].Level -Description $winDirs[$dir].Desc -Action $winDirs[$dir].Action
        if ($dir -in @("WinSxS", "Installer", "SoftwareDistribution")) {
            $results.findings[-1].needsAdmin = $true
        }
    }
}

# ============================================================
# 4. Program Files / Program Files (x86)
# ============================================================
$progDirs = @("$Path\Program Files", "$Path\Program Files (x86)")
foreach ($prog in $progDirs) {
    if (-not (Test-Path $prog)) { continue }
    Get-ChildItem $prog -Directory -ErrorAction SilentlyContinue | ForEach-Object {
        $size = Get-FolderSizeFast -Path $_.FullName
        if ($size -gt ($MinFileSizeMB * 1MB)) {
            Add-Finding -Category "已安装软件" -Name $_.Name -Path $_.FullName -SizeBytes $size `
                -Level "confirm" -Description "已安装应用程序" -Action "可通过控制面板卸载或迁移到其他盘"
        }
    }
}

# ============================================================
# 5. ProgramData 大目录
# ============================================================
$progDataChecks = @{
    "Comms\PCManager"                   = @{Level="suggested"; Desc="荣耀/华为电脑管家数据（含驱动更新缓存）"; Action="清理 DriverUpgrade\Update 子目录"}
    "HonorSDK\Records"                  = @{Level="suggested"; Desc="荣耀 SDK 安装和清理记录"; Action="可安全删除"}
    "QI-ANXIN Security SDK\Log"         = @{Level="safe"; Desc="奇安信安全软件日志"; Action="可安全删除"}
    "QI-ANXIN Tianqing\Log"             = @{Level="safe"; Desc="奇安信天擎日志"; Action="可安全删除"}
    "SogouInput"                        = @{Level="safe"; Desc="搜狗输入法缓存和组件"; Action="可安全删除，输入法会自动重建"}
    "Intel Package Cache*"              = @{Level="safe"; Desc="Intel 驱动安装包缓存"; Action="可安全删除"}
    "SGAIAssistant"                     = @{Level="safe"; Desc="搜狗AI助手数据"; Action="可安全删除"}
    "Package Cache"                     = @{Level="safe"; Desc="MSI 安装包缓存"; Action="可安全删除"}
}
$progDataPath = "$Path\ProgramData"
foreach ($key in $progDataChecks.Keys) {
    # Handle wildcards
    if ($key -like "*\**") {
        $fullPath = Join-Path $progDataPath $key
    } elseif ($key -like "**") {
        $pattern = $key
        Get-ChildItem $progDataPath -Directory | Where-Object { $_.Name -like $pattern } | ForEach-Object {
            $size = Get-FolderSize -Path $_.FullName
            if ($size -gt ($MinFileSizeMB * 1MB)) {
                Add-Finding -Category "ProgramData缓存" -Name $_.Name -Path $_.FullName -SizeBytes $size `
                    -Level $progDataChecks[$key].Level -Description $progDataChecks[$key].Desc -Action $progDataChecks[$key].Action
                $results.findings[-1].needsAdmin = $true
            }
        }
        continue
    }
    $fullPath = Join-Path $progDataPath $key
    $size = Get-FolderSize -Path $fullPath
    if ($size -gt ($MinFileSizeMB * 1MB)) {
        Add-Finding -Category "ProgramData缓存" -Name $key -Path $fullPath -SizeBytes $size `
            -Level $progDataChecks[$key].Level -Description $progDataChecks[$key].Desc -Action $progDataChecks[$key].Action
        $results.findings[-1].needsAdmin = $true
    }
}

# ============================================================
# 6. AppData\Local 大目录
# ============================================================
$localAppData = "$env:LOCALAPPDATA"
$localChecks = @{
    "Microsoft\Edge*\User Data\*\Cache"      = @{Level="safe"; Desc="Edge 浏览器缓存"; Action="可安全删除"}
    "Microsoft\Edge*\User Data\*\Code Cache"  = @{Level="safe"; Desc="Edge 代码缓存"; Action="可安全删除"}
    "pip"                                     = @{Level="safe"; Desc="Python pip 下载缓存"; Action="可安全删除或迁移"}
    "npm-cache"                               = @{Level="safe"; Desc="npm 包缓存"; Action="可安全删除或迁移"}
    "JianyingPro\User Data\Cache"             = @{Level="safe"; Desc="剪映渲染缓存"; Action="可安全删除"}
    "Doubao\User Data\update_data"            = @{Level="safe"; Desc="豆包更新缓存"; Action="可安全删除"}
    "Doubao\User Data\gecko_cache"            = @{Level="safe"; Desc="豆包浏览器缓存"; Action="可安全删除"}
    "*updater"                                = @{Level="safe"; Desc="应用更新器残留"; Action="可安全删除"}
}
foreach ($key in $localChecks.Keys) {
    if ($key -like "**") {
        Get-ChildItem $localAppData -Directory | Where-Object { $_.Name -like $key } | ForEach-Object {
            $size = Get-FolderSize -Path $_.FullName
            if ($size -gt ($MinFileSizeMB * 1MB)) {
                Add-Finding -Category "AppData缓存" -Name $_.Name -Path $_.FullName -SizeBytes $size `
                    -Level $localChecks[$key].Level -Description $localChecks[$key].Desc -Action $localChecks[$key].Action
            }
        }
        continue
    }
    $fullPath = Join-Path $localAppData $key
    $size = Get-FolderSize -Path $fullPath
    if ($size -gt ($MinFileSizeMB * 1MB)) {
        Add-Finding -Category "AppData缓存" -Name $key -Path $fullPath -SizeBytes $size `
            -Level $localChecks[$key].Level -Description $localChecks[$key].Desc -Action $localChecks[$key].Action
    }
}

# ============================================================
# 7. AppData\Roaming 大目录
# ============================================================
$roamingAppData = "$env:APPDATA"
$roamingChecks = @{
    "Adobe\Logs"              = @{Level="safe"; Desc="Adobe 软件运行日志"; Action="可安全删除"}
    "baidunetdisk"            = @{Level="safe"; Desc="百度网盘浏览器缓存"; Action="可安全删除，应用会自动重建"}
    "quark-cloud-drive"       = @{Level="safe"; Desc="夸克网盘缓存"; Action="可安全删除，应用会自动重建"}
    "kingsoft"                = @{Level="confirm"; Desc="WPS Office 数据（模板/备份/自动保存）"; Action="确认后删除"}
    "DingTalk"                = @{Level="confirm"; Desc="钉钉聊天记录和文件缓存"; Action="确认后删除"}
    "Tencent"                 = @{Level="confirm"; Desc="微信/QQ/企业微信聊天数据"; Action="确认后删除"}
    "Pixso"                   = @{Level="confirm"; Desc="Pixso 设计文件缓存"; Action="确认后删除"}
    "iSlide"                  = @{Level="confirm"; Desc="iSlide PPT 插件模板资源"; Action="确认后删除"}
    "Pixso Local Font"        = @{Level="suggested"; Desc="Pixso 本地字体服务"; Action="可迁移到其他盘"}
}
foreach ($key in $roamingChecks.Keys) {
    $fullPath = Join-Path $roamingAppData $key
    $size = Get-FolderSize -Path $fullPath
    if ($size -gt ($MinFileSizeMB * 1MB)) {
        Add-Finding -Category "AppData数据" -Name $key -Path $fullPath -SizeBytes $size `
            -Level $roamingChecks[$key].Level -Description $roamingChecks[$key].Desc -Action $roamingChecks[$key].Action
    }
}

# ============================================================
# 8. 用户文件夹 (Desktop, Documents, Downloads 等)
# ============================================================
$userFolders = @("Desktop", "Documents", "Downloads", "Pictures", "Videos", "Music", "OneDrive")
foreach ($folder in $userFolders) {
    $fullPath = Join-Path $env:USERPROFILE $folder
    $size = Get-FolderSize -Path $fullPath
    if ($size -gt ($MinFileSizeMB * 1MB)) {
        $migratePath = "D:\$folder"
        Add-Finding -Category "用户文件夹" -Name $folder -Path $fullPath -SizeBytes $size `
            -Level "suggested" -Description "用户个人文件夹，可迁移到其他盘" `
            -Action "右键文件夹 > 属性 > 位置 > 移动到 $migratePath"
    }
}

# ============================================================
# 9. 临时文件和回收站
# ============================================================
$tempSize = Get-FolderSize -Path $env:TEMP
if ($tempSize -gt ($MinFileSizeMB * 1MB)) {
    Add-Finding -Category "临时文件" -Name "用户临时文件" -Path $env:TEMP -SizeBytes $tempSize `
        -Level "safe" -Description "Windows 临时文件夹" -Action "可安全删除全部内容"
}

$recycleSize = 0
$shell = New-Object -ComObject Shell.Application
$recycleBin = $shell.NameSpace(0x0a)
foreach ($item in $recycleBin.Items()) { $recycleSize += $item.Size }
if ($recycleSize -gt ($MinFileSizeMB * 1MB)) {
    Add-Finding -Category "临时文件" -Name "回收站" -Path "回收站" -SizeBytes $recycleSize `
        -Level "safe" -Description "回收站中的文件" -Action "清空回收站"
    $results.findings[-1].needsAdmin = $true
}

# ============================================================
# 汇总统计
# ============================================================
$results.categories = @(
    @{name="safe"; label="🟢 安全删除"; totalMB=0; count=0},
    @{name="suggested"; label="🟡 建议清理"; totalMB=0; count=0},
    @{name="confirm"; label="🔴 需确认"; totalMB=0; count=0},
    @{name="dangerous"; label="⚫ 危险操作"; totalMB=0; count=0}
)
foreach ($f in $results.findings) {
    foreach ($c in $results.categories) {
        if ($f.level -eq $c.name) {
            $c.totalMB += $f.sizeMB
            $c.count++
        }
    }
}
$results.categories | ForEach-Object { $_.totalMB = [math]::Round($_.totalMB, 2) }

# ============================================================
# 输出
# ============================================================
if ($Output -eq "json") {
    $results | ConvertTo-Json -Depth 4
} else {
    Write-Host "╔══════════════════════════════════════════╗"
    Write-Host "║      C盘深度扫描报告                     ║"
    Write-Host "╠══════════════════════════════════════════╣"
    Write-Host "║ 磁盘: $($results.disk.totalGB) GB | 已用: $($results.disk.usedGB) GB | 可用: $($results.disk.freeGB) GB ($($results.disk.freePct)%)"
    Write-Host "╠══════════════════════════════════════════╣"
    foreach ($c in $results.categories) {
        if ($c.count -gt 0) {
            Write-Host "║ $($c.label): $($c.count) 项, $($c.totalMB) MB"
        }
    }
    Write-Host "╚══════════════════════════════════════════╝"
    Write-Host ""
    foreach ($f in $results.findings | Sort-Object sizeMB -Descending) {
        Write-Host "[$($f.level.ToUpper())] $($f.name) — $($f.sizeMB) MB"
        Write-Host "  路径: $($f.path)"
        Write-Host "  说明: $($f.description)"
        Write-Host "  操作: $($f.action)"
        Write-Host ""
    }
}

