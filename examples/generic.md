# 通用 Agent 调用示例

适用于 Cline, Windsurf, Aider, Continue, Copilot 等任何支持 Shell 执行的 Agent。

## 一键全流程

```powershell
pwsh -NoProfile -File "E:\AI机器人\skills\C盘深度清理\scripts\c-drive-clean.ps1" -Preset standard
```

## 仅扫描（适合自己判断的 Agent）

```powershell
# 获取 JSON 报告
$report = pwsh -NoProfile -File "scripts/scan-cdrive.ps1" -Output json | ConvertFrom-Json

# 展示安全可删项
$report.findings | Where-Object { $_.level -eq 'safe' } | Format-Table name, sizeMB, description

# 计算总计
$report.categories | Format-Table label, count, totalMB
```

## 仅安全清理（0次UAC，完全静默）

```powershell
pwsh -NoProfile -File "scripts/safe-clean.ps1" -Preset conservative
```

这不会触发任何 UAC 弹窗，完全自动执行。

## 管理员操作（1次UAC）

```powershell
Start-Process cmd -ArgumentList "/c `"scripts\admin-clean.bat`"" -Verb RunAs -Wait
```

## Agent 的判断逻辑参考

```
1. 执行 scan-cdrive.ps1 → 获得 JSON
2. 检查 disk.freePct:
   - > 30%: 仅建议，不强制
   - 15-30%: 推荐执行 standard
   - < 15%: 推荐执行 aggressive，警告数据风险
3. 向用户展示 categories 摘要
4. 根据用户选择执行 safe-clean + admin-clean
5. 执行 verify-clean 展示结果
```
