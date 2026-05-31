# Hermes 调用示例

## 安装

在 Hermes 的 MCP 配置中添加工具：
```json
{
  "mcpServers": {
    "c-drive-clean": {
      "command": "pwsh",
      "args": ["-NoProfile", "-File", "scripts/c-drive-clean.ps1"],
      "tools": "adapters/hermes/tools.json"
    }
  }
}
```

## 调用示例

### 标准清理
```
Hermes，帮我对C盘做一次标准深度清理
```

### 仅扫描
```
Hermes，扫描一下C盘，看看空间分布
```

### 指定方案
```
Hermes，C盘空间不足，用激进方案清理
```
