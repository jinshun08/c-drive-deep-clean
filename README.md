# 🧹 C盘深度清理 / C Drive Deep Clean

> 一键扫描并清理 Windows C 盘 | 仅 1 次 UAC 弹窗 | 释放 5-30 GB | 兼容所有主流 AI Agent

[![Platforms](https://img.shields.io/badge/platform-Claude%20Code%20%7C%20Hermes%20%7C%20%E5%B0%8F%E9%BE%99%E8%99%BE%20%7C%20Cursor%20%7C%20Copilot-blue)](.)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell)](.)
[![Windows](https://img.shields.io/badge/Windows-10%2F11-0078D6?logo=windows)](.)
[![License](https://img.shields.io/badge/license-MIT-green)](LICENSE)

---

## 🎯 核心亮点

| 特性 | 说明 |
|------|------|
| 🔍 **全面扫描** | 9 大类别、50+ 检查点，覆盖 C 盘每个角落 |
| 🛡️ **4 级安全评级** | safe / suggested / confirm / dangerous，精准可控 |
| ⚡ **1 次弹窗** | 所有管理员操作打包执行，仅弹 1 次 UAC |
| 🌐 **全平台兼容** | Claude Code / Hermes / 小龙虾 / Cursor / Copilot / Windsurf 等 |
| 📊 **JSON 输出** | 结构化数据，Agent 可解析、可追踪 |
| 🇨🇳 中文优先 | 专为中文 Windows 环境设计 |

---

## 📦 快速开始

### 安装

```bash
git clone https://github.com/jsj/c-drive-deep-clean.git
cd c-drive-deep-clean
```

### 一键清理（推荐）

```powershell
# 标准方案 — 适合大多数用户
pwsh -File scripts/c-drive-clean.ps1 -Preset standard

# 保守方案 — 仅安全项
pwsh -File scripts/c-drive-clean.ps1 -Preset conservative

# 深度方案 — 释放最大空间
pwsh -File scripts/c-drive-clean.ps1 -Preset aggressive
```

### 预览模式（不删除）

```powershell
pwsh -File scripts/scan-cdrive.ps1 -Output json    # 查看报告
pwsh -File scripts/safe-clean.ps1 -DryRun           # 预览清理项
```

---

## 📋 清理方案

| | 🟢 保守 | 🟡 标准 | 🔴 深度 |
|------|:---:|:---:|:---:|
| 休眠文件 | ✅ | ✅ | ✅ |
| 临时文件 | ✅ | ✅ | ✅ |
| 浏览器缓存 | ✅ | ✅ | ✅ |
| 包管理器缓存 | ✅ | ✅ | ✅ |
| 应用日志 | ✅ | ✅ | ✅ |
| 驱动更新缓存 | | ✅ | ✅ |
| 安全软件日志 | | ✅ | ✅ |
| 网盘缓存 | | ✅ | ✅ |
| DISM 优化 | | ✅ | ✅ |
| 应用数据(钉钉/微信等) | | | ✅ |
| **预计释放** | **5-10 GB** | **15-20 GB** | **20-30 GB** |
| UAC 弹窗 | 1 次 | 1 次 | 1 次 |

---

## 🤖 各平台使用方式

### Claude Code
```
/C盘深度清理
清理C盘，用标准方案
```

### Hermes
导入 `adapters/hermes/tools.json` 作为 MCP 工具，然后调用：
```
c-drive-deep-clean --preset standard
```

### 小龙虾
```
小龙虾，执行C盘深度清理
```

### Cursor
复制 `adapters/cursor/.cursorrules` 内容到项目 `.cursorrules`

### 其他 Agent (Cline, Windsurf, Aider, Copilot 等)

直接执行核心脚本：
```powershell
pwsh -File scripts/c-drive-clean.ps1 -Preset standard
```

---

## 📂 项目结构

```
c-drive-deep-clean/
├── CLAUDE.md                    # Claude Code Skill 定义
├── README.md                    # 本文件
├── scripts/                     # ★ 核心脚本（平台无关）
│   ├── c-drive-clean.ps1        # 一键全流程入口
│   ├── scan-cdrive.ps1          # 深度扫描
│   ├── safe-clean.ps1           # 安全清理 (0次UAC)
│   ├── admin-clean.bat          # 管理员打包 (1次UAC)
│   └── verify-clean.ps1         # 验证报告
├── presets/                     # 预设方案
│   ├── conservative.json
│   ├── standard.json
│   └── aggressive.json
├── adapters/                    # 平台适配（薄封装）
│   ├── claude-code/
│   ├── hermes/
│   ├── xiaolongxia/
│   ├── cursor/
│   └── generic/
└── examples/                    # 调用示例
```

---

## 🔧 自定义

### 添加新的清理项

编辑 `scripts/scan-cdrive.ps1`，在对应类别添加检测：

```powershell
Add-Finding -Category "你的类别" -Name "项目名" -Path "C:\path\to\check" `
    -SizeBytes $size -Level "safe" `
    -Description "项目说明" -Action "清理命令"
```

### 添加新的 Agent 适配

参考 `adapters/generic/README.md`，在 `adapters/` 下创建新目录，包含该平台的调用说明。

---

## ⚠️ 安全声明

1. **深度方案 (aggressive)** 会删除钉钉/微信/WPS 等应用数据，请提前备份
2. 休眠文件删除后，系统将无法使用「快速启动」和「休眠」功能
3. 部分被进程占用的文件可能无法删除（残留极少，可忽略）
4. 建议首次使用选「保守方案」了解清理效果

---

## 📄 License

MIT © jsj

---

## ⭐ Star History

如果这个项目对你有帮助，请给一个 ⭐！

[![Star History Chart](https://api.star-history.com/svg?repos=jsj/c-drive-deep-clean&type=Date)](https://star-history.com/#jsj/c-drive-deep-clean&Date)
