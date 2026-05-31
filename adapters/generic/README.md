# 通用 Agent 调用指南

## 概述

C盘深度清理 Skill 的核心是一组独立 PowerShell 脚本，**不依赖任何特定 Agent 平台**。只要你的 Agent 能执行 Shell 命令，就能使用。

## 快速开始

### 1. 克隆仓库
```bash
git clone https://github.com/jsj/c-drive-deep-clean.git
cd c-drive-deep-clean
```

### 2. 一键执行
```powershell
# 标准清理（推荐）
pwsh -File scripts/c-drive-clean.ps1 -Preset standard

# 保守清理
pwsh -File scripts/c-drive-clean.ps1 -Preset conservative

# 深度清理
pwsh -File scripts/c-drive-clean.ps1 -Preset aggressive
```

### 3. 或分步执行
```powershell
# Phase 1: 扫描
pwsh -File scripts/scan-cdrive.ps1 -Output json > before.json

# Phase 2: 分析 (Agent 解析 JSON 后自行判断)

# Phase 3a: 安全清理 (0次UAC)
pwsh -File scripts/safe-clean.ps1 -Preset standard

# Phase 3b: 管理员清理 (1次UAC)
Start-Process cmd -ArgumentList "/c scripts/admin-clean.bat" -Verb RunAs -Wait

# Phase 4: 验证
pwsh -File scripts/verify-clean.ps1 -BeforePath before.json
```

## JSON 接口规范

### scan-cdrive.ps1 输出格式
```json
{
  "scanTime": "2026-05-31 12:00:00",
  "computerName": "DESKTOP-XXX",
  "disk": { "totalGB": 120, "usedGB": 94.85, "freeGB": 25.15, "freePct": 21 },
  "categories": [
    { "name": "safe", "label": "安全删除", "totalMB": 14000, "count": 15 },
    { "name": "suggested", "label": "建议清理", "totalMB": 5000, "count": 8 },
    { "name": "confirm", "label": "需确认", "totalMB": 15000, "count": 6 }
  ],
  "findings": [
    {
      "category": "根目录大文件",
      "name": "hiberfil.sys",
      "path": "C:\\hiberfil.sys",
      "sizeMB": 6443,
      "level": "safe",
      "description": "系统休眠文件",
      "action": "powercfg /h off",
      "needsAdmin": true
    }
  ]
}
```

### safe-clean.ps1 输出格式
```json
{
  "preset": "standard",
  "level": ["safe", "suggested"],
  "operations": [
    { "Name": "pip缓存", "Size": 246960128, "Status": "done" }
  ],
  "totalFreedMB": 2204.54
}
```

## 安全级别定义

| Level | 标签 | 含义 |
|-------|------|------|
| `safe` | 🟢 安全删除 | 临时文件/缓存/日志，删除不影响功能 |
| `suggested` | 🟡 建议清理 | 系统优化/可迁移数据 |
| `confirm` | 🔴 需确认 | 应用数据，可能含用户工作文件 |
| `dangerous` | ⚫ 危险 | 系统文件，默认不触碰 |

## Agent 集成检查清单

- [ ] Agent 能执行 Shell / PowerShell 命令
- [ ] Agent 能处理 JSON 输出
- [ ] Agent 能执行 `Start-Process -Verb RunAs`（管理员提权）
- [ ] Agent 了解安全级别定义，不会误删 confirm 级别的数据

## 各平台快速集成

| 平台 | 集成方式 |
|------|---------|
| Claude Code | 复制 `adapters/claude-code/CLAUDE.md` 到 `.claude/skills/` |
| Hermes | 导入 `adapters/hermes/tools.json` 为 MCP 工具 |
| 小龙虾 | 导入 `adapters/xiaolongxia/skill.yaml` |
| Cursor | 复制 `adapters/cursor/.cursorrules` 内容到项目规则 |
| 其他 Agent | 直接执行 `scripts/c-drive-clean.ps1` |
