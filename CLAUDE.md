---
name: c-drive-deep-clean
description: C盘深度清理 - 一键扫描并清理Windows C盘，全程仅1次UAC弹窗，释放5-30GB空间
version: 1.0.0
author: jsj
tags: [windows, cleanup, disk, chinese, admin, one-click, multi-platform]
platforms: [claude-code, hermes, xiaolongxia, cursor, copilot, windsurf, cline, aider]
---

# C盘深度清理 / C Drive Deep Clean

深度扫描 Windows C 盘，智能识别可清理项，一键释放 5-30 GB 空间。**整个流程仅弹 1 次 UAC 窗口**。

---

## 触发条件

当用户表达以下意图时激活此 Skill：
- "清理C盘" / "C盘满了" / "释放空间" / "磁盘清理"
- "clean C drive" / "disk cleanup" / "free up space"
- 用户调用 `/c-drive-clean` 或 `/C盘清理`

## 工作流程（4 阶段）

### Phase 1: 深度扫描
执行 `scripts/scan-cdrive.ps1 -Output json`，扫描以下全部区域：
- C:\ 根目录大文件 (hiberfil, pagefile, swapfile)
- C:\Windows 大子目录 (WinSxS, Installer, SoftwareDistribution 等)
- C:\Program Files / (x86) 已安装软件
- C:\ProgramData 系统缓存和日志
- %LOCALAPPDATA% / %APPDATA% 所有大目录
- 用户文件夹 (Desktop, Documents, Downloads 等)
- 临时文件、回收站

解析返回的 JSON，按安全级别分类呈现给用户。

### Phase 2: 智能推荐
根据扫描结果推荐三个方案：

| 方案 | 级别 | 预计释放 | 风险 |
|------|:---:|:---:|:---:|
| 🟢 保守 | safe | 5-10 GB | 零风险 |
| 🟡 标准 | safe + suggested | 15-20 GB | 极低 |
| 🔴 深度 | safe + suggested + confirm | 20-30 GB | 需确认 |

等待用户选择方案。对于 aggressive 方案，必须额外警告会删除应用数据。

### Phase 3: 执行清理

**重要：UAC 弹窗从多次 → 1 次**

```
步骤 A: 先执行 safe-clean.ps1（0 次弹窗，静默）
  → 清理 AppData 缓存/日志/updater/网盘
  → 清理 pip/npm 缓存
  → 清理浏览器缓存

步骤 B: 告知用户即将弹出 1 次 UAC 窗口

步骤 C: 所有管理员操作打包执行（1 次弹窗）
  → admin-clean.bat
  → 包含：关闭休眠/ProgramData清理/DISM/Update缓存
```

执行命令：
```powershell
# 步骤 A: 安全清理
pwsh -NoProfile -File "scripts/safe-clean.ps1" -Preset <preset>

# 步骤 B: 提醒用户

# 步骤 C: 管理员清理（1 次 UAC）
Start-Process cmd -ArgumentList "/c `"scripts/admin-clean.bat`"" -Verb RunAs -Wait
```

### Phase 4: 验证
执行 `scripts/verify-clean.ps1`，输出清理前后对比和残留检查。

## 安全级别定义

| 级别 | 标记 | 含义 | 示例 |
|:---:|------|------|------|
| 1 | 🟢 safe | 安全删除，不影响任何功能 | 临时文件、缓存、日志 |
| 2 | 🟡 suggested | 建议操作，有轻微影响 | WinSxS清理、用户文件夹迁移 |
| 3 | 🔴 confirm | 需确认，可能影响数据 | 钉钉/微信聊天记录、WPS备份 |
| 4 | ⚫ dangerous | 危险，默认不触碰 | pagefile.sys、系统驱动 |

## 清理范围详情

### 🟢 Level 1 — 安全删除
- 系统休眠文件 (hiberfil.sys) — `powercfg /h off`
- 用户临时文件 (%TEMP%)
- Windows 临时文件
- Edge 浏览器缓存 (Cache + Code Cache)
- pip/npm/WinGet 包管理器缓存
- 剪映渲染缓存
- 豆包更新/浏览器缓存
- Adobe 运行日志
- 搜狗输入法缓存
- Intel 驱动包缓存
- 奇安信安全日志

### 🟡 Level 2 — 建议清理
- WinSxS 组件存储 — DISM 清理
- Windows Update 缓存
- 驱动更新下载缓存
- 网盘缓存 (百度网盘/夸克)
- 应用更新器 (updater) 残留
- 用户文件夹迁移 (Desktop/Documents → D盘)
- MSI 安装包缓存
- 荣耀SDK安装记录

### 🔴 Level 3 — 需确认
- WPS Office 数据（模板/备份/自动保存）
- 钉钉聊天记录和文件
- 微信/企业微信聊天数据
- Pixso 设计文件缓存
- iSlide PPT 插件模板
- ima.copilot AI助手数据
- Playwright 浏览器
- WorkBuddy 等办公插件

## 依赖要求
- Windows 10/11
- PowerShell 5.1+
- 管理员权限（仅 Phase 3b，1次UAC弹窗）

## 平台适配

此 Skill 提供多平台适配器：
- `adapters/claude-code/` — Claude Code Skill 定义
- `adapters/hermes/tools.json` — Hermes MCP 工具
- `adapters/xiaolongxia/skill.yaml` — 小龙虾 Skill
- `adapters/cursor/.cursorrules` — Cursor 规则
- `adapters/generic/README.md` — 通用 CLI 文档（任何 Agent）

核心原则：**脚本即接口** — 任何 Agent 只要能执行 Shell 命令，就能调用。
