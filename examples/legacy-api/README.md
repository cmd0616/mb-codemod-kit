# 示例：旧 API 批量迁移

本示例演示如何使用 `mb-codemod-kit` 把一个项目中的旧 API 调用迁移到新 API。

## 场景

项目从 `@mylib.v1` 升级到 `@mylib`，同时把 `old_api`、`legacy_parse`
两个函数改名为 `new_api`、`parse_source`。涉事文件分布在 `src` 与 `tests`
两个目录，构建产物 `_build` 需要跳过。

## 文件说明

- `codemod.toml`：示例配置，选择 `api-rename` 规则包与路径范围。
- `before.mbt`：迁移前的源码片段。
- `after.mbt`：使用内置规则包处理后的预期结果。

## 预期变化

| 规则 | 变化 |
| --- | --- |
| `old_api_to_new_api` | `old_api` → `new_api` |
| `legacy_parse_to_parse_source` | `legacy_parse` → `parse_source` |
| `module_path` 规则包 | `@mylib.v1.` → `@mylib.` |

## 使用方式

在宿主应用中：

1. 读取 `codemod.toml` 并调用 `parse_config`。
2. 读取待迁移文件，构造 `SourceFile` 数组。
3. 调用 `execute_config_preview` 生成批量报告。
4. 审阅 `after.mbt` 与报告中的编辑记录。
5. 确认无冲突且幂等后，再由宿主应用写回文件。

本目录只包含纯文本示例，不依赖文件系统 IO，便于直接对照测试。
