# mb-codemod-kit 架构说明

## 1. 项目定位

`mb-codemod-kit` 是 MoonBit 生态的源码迁移基础设施，目标是把 API 改名、模块路径迁移、废弃语法替换等重复性工作规则化、自动化、可审计化。

一句话定位：

> 给 MoonBit 项目提供可预览、可批量应用、可审计的源码改写能力。

## 2. 项目边界

本项目不是：

- 格式化器；
- linter；
- 类型检查器；
- IDE refactor 引擎；
- 完整 AST 重写框架。

MVP 是字符串/token 级的规则化改写工具。AST 级能力作为后续演进方向。

## 3. 核心用户

| 用户 | 使用场景 |
|---|---|
| 库作者 | 发布 breaking change 时提供迁移规则 |
| 框架作者 | 帮用户从旧版本迁移到新版本 |
| 项目维护者 | 批量替换旧 API、旧模块路径 |
| 教学/赛事维护者 | 批量修正过期示例代码 |

## 4. MVP 能力

### 4.1 规则模型

```text
Rule {
  name
  pattern
  replacement
  kind: String | Token
}
```

首版支持：

- 字符串替换；
- 简单 token 序列替换。

### 4.2 Dry Run

只计算修改，不写文件。输出：

```text
file
line
before
after
matched_rule
```

### 4.3 Diff 报告

把修改组织成可读 diff：

```text
src/main.mbt:12
- old_api(x)
+ new_api(x)
```

### 4.4 Apply

确认后批量写回文件。真实文件迁移层 `fs_runtime.mbt` 基于 `@fs` 实现：
`apply_path` 读取单个文件、执行规则并在内容变化时写回，`apply_dir` 批量处理目录内
`.mbt` 文件。重复执行幂等，只有内容真正变化时才写盘。可执行入口在 `cmd/codemod/`，
让 preview/apply 能直接从命令行作用于真实文件。

### 4.5 Rule Pack

一组规则构成一个规则包，用于一次迁移任务：

```text
rename_api_v1_to_v2
migrate_module_path
```

## 5. 总体架构

```text
Rule Pack
   │
   ▼
Rule Loader ──→ Rule Validator
                     │
                     ▼
Source Reader ──→ Matcher ──→ Rewrite Planner
                                  │
                        ┌─────────┴─────────┐
                        ▼                   ▼
                    Dry Run Report       Apply Writer
                        │                   │
                        ▼                   ▼
                    Diff Output       Modified Files
```

## 6. 核心数据流

1. 用户指定源码目录与规则包；
2. `Rule Loader` 加载规则；
3. `Rule Validator` 检查规则合法性；
4. `Source Reader` 读取 `.mbt` 文件；
5. `Matcher` 找出命中位置；
6. `Rewrite Planner` 生成修改计划；
7. `Dry Run Report` 输出 diff；
8. 用户确认后，`Apply Writer` 写回文件。

## 7. 模块分工

| 模块 | 职责 |
|---|---|
| `rule.mbt` | 规则结构与规则包定义 |
| `match.mbt` | 字符串/token 匹配 |
| `rewrite.mbt` | 改写执行与替换 |
| `diff.mbt` | 生成人类可读 diff |
| `engine.mbt` | 执行引擎与逐处审批 |
| `plan.mbt` | 迁移计划 |
| `fs_runtime.mbt` | 真实文件读写（preview/apply 落盘） |
| `cli.mbt` | 命令解析与编排 |
| `cmd/codemod/main.mbt` | 可执行 CLI 入口 |

## 8. 关键设计决策

### 8.1 先做规则化文本改写，不先做 AST

原因：

- 一个晚上可完成 MVP；
- 对赛事演示更稳妥；
- 规则模型可以先跑通；
- AST 级改写会绑定语言版本和 parser 能力。

### 8.2 Dry Run 是默认模式

批量改写风险高，默认不直接写文件。  
用户必须先看到 diff，再决定是否 apply。

### 8.3 Rule 必须有名字

所有修改都能追溯到规则名，便于审计和回滚。

## 9. 扩展点

- 接入 MoonBit parser，升级为 AST 级规则；
- 支持规则包市场；
- 支持 CI 检查模式；
- 支持自动提交 PR；
- 支持从 Git diff 自动生成候选规则。

## 10. 验收标准

- 能加载规则包；
- 能对指定目录 dry-run；
- 能输出 diff；
- 能 apply；
- 至少 2 条内置规则；
- 有端到端示例；
- `moon check` / `moon test` 通过。
