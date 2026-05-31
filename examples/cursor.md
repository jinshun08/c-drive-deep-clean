# Cursor 调用示例

在 Cursor 中，可以直接在 Terminal 中执行：

```powershell
# 一键清理
.\scripts\c-drive-clean.ps1 -Preset standard

# 仅扫描
.\scripts\scan-cdrive.ps1 -Output json

# 仅安全清理
.\scripts\safe-clean.ps1 -Preset conservative -DryRun  # 预览
.\scripts\safe-clean.ps1 -Preset conservative           # 执行

# 管理员清理（弹1次UAC）
Start-Process cmd -ArgumentList "/c .\scripts\admin-clean.bat" -Verb RunAs
```

或者通过 Cursor 的 Agent 模式（需配置 `.cursorrules`）：
```
帮我清理C盘，使用标准方案
```
