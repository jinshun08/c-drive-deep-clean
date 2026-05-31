# 小龙虾 调用示例

## 方式一：直接对话

```
小龙虾，执行C盘深度清理，标准方案
小龙虾，先扫描C盘让我看看
小龙虾，清理C盘临时文件和缓存
```

## 方式二：CLI 命令

小龙虾可以通过 Shell 工具直接执行脚本：

```yaml
tool: shell
command: pwsh -File scripts/c-drive-clean.ps1 -Preset standard
timeout: 600
```

## 方式三：分步执行

```
小龙虾，执行以下步骤：
1. pwsh -File scripts/scan-cdrive.ps1 -Output json
2. 分析结果，告诉我能清理多少
3. 等我确认后，pwsh -File scripts/safe-clean.ps1 -Preset standard
4. 然后提权执行 admin-clean.bat
5. 最后验证结果
```
