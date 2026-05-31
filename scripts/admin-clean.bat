@echo off
REM ============================================================
REM  C盘深度清理 - 管理员操作一键打包
REM  Phase 3b — 所有需要管理员权限的操作合并于此
REM  全程仅弹 1 次 UAC 确认窗口
REM ============================================================
REM  执行方式: 右键 → 以管理员身份运行
REM  或: Start-Process cmd -ArgumentList "/c admin-clean.bat" -Verb RunAs
REM ============================================================
setlocal enabledelayedexpansion
title C盘深度清理 - 管理员操作

echo.
echo ╔══════════════════════════════════════════╗
echo ║   C盘深度清理 - 管理员操作             ║
echo ║   全程仅此 1 次管理员提权              ║
echo ╚══════════════════════════════════════════╝
echo.
echo 即将执行以下操作:
echo   1. 关闭系统休眠 (释放 hiberfil.sys)
echo   2. 清理荣耀/华为电脑管家驱动缓存
echo   3. 清理荣耀SDK安装记录
echo   4. 清理奇安信安全日志
echo   5. 清理搜狗输入法缓存
echo   6. 清理 Intel 驱动包缓存
echo   7. 清理搜狗AI助手数据
echo   8. 清理 MSI 安装包缓存
echo   9. 执行 DISM WinSxS 组件清理
echo  10. 清理 Windows Update 缓存
echo.
echo 按任意键开始，或直接关闭窗口取消...
pause >nul
echo.

set "totalFreed=0"

REM ============================================================
REM 1. 关闭系统休眠 (hiberfil.sys)
REM ============================================================
echo [1/10] 关闭系统休眠...
if exist "C:\hiberfil.sys" (
    for %%A in ("C:\hiberfil.sys") do set "hsize=%%~zA"
    powercfg /h off >nul 2>&1
    if not exist "C:\hiberfil.sys" (
        set /a "mb=!hsize! / 1048576"
        echo   [OK] 休眠已关闭，释放 !mb! MB
    ) else (
        echo   [FAIL] 无法关闭休眠
    )
) else (
    echo   [SKIP] 休眠已是关闭状态
)

REM ============================================================
REM 2. 清理荣耀/华为电脑管家驱动更新缓存
REM ============================================================
echo [2/10] 清理驱动更新缓存...
set "p=C:\ProgramData\Comms\PCManager\DriverUpgrade\Update"
if exist "!p!" (
    rmdir /s /q "!p!" 2>nul
    if not exist "!p!" (echo   [OK] 驱动更新缓存已清理) else (echo   [FAIL])
) else (echo   [SKIP] 不存在)

REM ============================================================
REM 3. 清理荣耀SDK记录
REM ============================================================
echo [3/10] 清理荣耀SDK记录...
set "p=C:\ProgramData\HonorSDK\Records"
if exist "!p!" (
    rmdir /s /q "!p!" 2>nul
    if not exist "!p!" (echo   [OK] 荣耀SDK记录已清理) else (echo   [FAIL])
) else (echo   [SKIP] 不存在)

REM ============================================================
REM 4. 清理奇安信安全日志
REM ============================================================
echo [4/10] 清理奇安信安全日志...
set "p1=C:\ProgramData\QI-ANXIN Security SDK\Log"
set "p2=C:\ProgramData\QI-ANXIN Tianqing\Log"
if exist "!p1!" (
    rmdir /s /q "!p1!" 2>nul
    echo   [OK] 奇安信安全日志已清理
) else (echo   [SKIP] 安全日志不存在)
if exist "!p2!" (
    rmdir /s /q "!p2!" 2>nul
    echo   [OK] 奇安信天擎日志已清理
) else (echo   [SKIP] 天擎日志不存在)

REM ============================================================
REM 5. 清理搜狗输入法缓存
REM ============================================================
echo [5/10] 清理搜狗输入法缓存...
set "p=C:\ProgramData\SogouInput"
if exist "!p!" (
    rmdir /s /q "!p!" 2>nul
    if not exist "!p!" (echo   [OK] 搜狗输入法缓存已清理) else (echo   [WARN] 部分文件可能被占用)
) else (echo   [SKIP] 不存在)

REM ============================================================
REM 6. 清理 Intel 驱动包缓存
REM ============================================================
echo [6/10] 清理 Intel 驱动包缓存...
for /d %%d in ("C:\ProgramData\Intel Package Cache*") do (
    rmdir /s /q "%%d" 2>nul
    echo   [OK] %%d 已清理
)

REM ============================================================
REM 7. 清理搜狗AI助手
REM ============================================================
echo [7/10] 清理搜狗AI助手数据...
set "p=C:\ProgramData\SGAIAssistant"
if exist "!p!" (
    rmdir /s /q "!p!" 2>nul
    if not exist "!p!" (echo   [OK] 搜狗AI助手已清理) else (echo   [FAIL])
) else (echo   [SKIP] 不存在)

REM ============================================================
REM 8. 清理 MSI 安装包缓存
REM ============================================================
echo [8/10] 清理 MSI 包缓存...
set "p=C:\ProgramData\Package Cache"
if exist "!p!" (
    rmdir /s /q "!p!" 2>nul
    if not exist "!p!" (echo   [OK] MSI包缓存已清理) else (echo   [WARN] 部分文件被占用)
) else (echo   [SKIP] 不存在)

REM ============================================================
REM 9. DISM WinSxS 组件清理
REM ============================================================
echo [9/10] 执行 DISM 组件清理 (可能需要几分钟)...
dism /online /cleanup-image /startcomponentcleanup >nul 2>&1
if %errorlevel% equ 0 (
    echo   [OK] DISM 组件清理完成
) else (
    echo   [WARN] DISM 返回码: %errorlevel%
)

REM ============================================================
REM 10. 清理 Windows Update 缓存
REM ============================================================
echo [10/10] 清理 Windows Update 缓存...
net stop wuauserv >nul 2>&1
set "p=C:\Windows\SoftwareDistribution\Download"
if exist "!p!" (
    rmdir /s /q "!p!" 2>nul
    echo   [OK] Windows Update 缓存已清理
) else (echo   [SKIP] 不存在)
net start wuauserv >nul 2>&1

REM ============================================================
REM 完成
REM ============================================================
echo.
echo ╔══════════════════════════════════════════╗
echo ║   ✅ 管理员清理操作全部完成!            ║
echo ╚══════════════════════════════════════════╝
echo.
echo 提示: 关闭此窗口或按任意键退出...
pause >nul
exit /b 0
