# Claude Code 调用示例

## 基本调用

在 Claude Code 中直接说：
```
/C盘深度清理
```

或自然语言：
```
帮我清理一下C盘，C盘快满了
```

Claude Code 会自动加载 CLAUDE.md 中的 Skill 定义，执行完整流程。

## 指定方案

```
清理C盘，用保守方案
清理C盘，用深度方案
```

## 仅扫描不清理

```
先扫描C盘，看看有什么可以清理的
```

Claude 会执行 `scan-cdrive.ps1 -Output json` 展示报告，等待你的下一步指令。

## 分步执行

```
先执行安全清理
再帮我关闭休眠
最后跑一下管理员清理
```

Claude 会按顺序调用：
1. `safe-clean.ps1 -Preset standard`
2. `admin-clean.bat`
3. `verify-clean.ps1`
